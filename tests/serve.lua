-- Test the web server alone: lua tests/serve.lua SERVER
-- SERVER is src/web/serve.c compiled with the compiler's memory checks.
local server = assert(arg[1], "use: lua tests/serve.lua SERVER")
local function run(command)
  local p = assert(io.popen(command .. " 2>&1"))
  local text = p:read("a")
  p:close()
  return text
end
local dir = run("mktemp -d"):gsub("\n", "")
assert(dir:match("^/[%w/._-]+$"), dir)
local failed = 0
local function check(ok, what, got)
  if not ok then
    failed = failed + 1
    print("FAILED: " .. what .. (got and "\n  " .. got:sub(1, 400) or ""))
  end
end
local function write(name, text)
  local f = assert(io.open(dir .. "/" .. name, "wb"))
  f:write(text)
  f:close()
end

-- A site, a file outside it, and a file larger than the socket buffers.
run("mkdir -p " .. dir .. "/site/sub")
write("site/index.html", "<p>demo</p>\n")
write("site/sub/a.wasm", "0123456789")
write("site/.hidden", "secret")
write("site/empty.txt", "")
write("secret", "secret")
local line = string.rep("tamlinux", 127) .. "1234567\n"
write("site/big", string.rep(line, 20000))

-- The kernel picks a free port, so ask the server until one is accepted.
local port, pid
for try = 1, 20 do
  port = 20000 + (tonumber(run("echo $$")) + try * 7) % 20000
  pid = run(("%s %s/site %d > %s/log 2>&1 & echo $!"):format(server, dir, port, dir)):gsub("\n", "")
  local up = run(("curl -s --retry 40 --retry-connrefused --retry-delay 0 --retry-max-time 5 http://localhost:%d/"):format(port))
  if up:find("demo", 1, true) then break end
  port = nil
end
assert(port, "the server did not start")
local base = "http://localhost:" .. port
local function get(path, options)
  return run(("curl -s -i --path-as-is --max-time 10 %s '%s%s'"):format(options or "", base, path))
end
-- Send bytes exactly as written. curl's telnet copies its input to the connection.
local function raw(text, seconds)
  write("request", text)
  return run(("curl -s --max-time %s telnet://127.0.0.1:%d < %s/request"):format(seconds or 2, port, dir))
end
local function has(text, ...)
  for _, part in ipairs({ ... }) do
    if not text:lower():find(part:lower(), 1, true) then return false end
  end
  return true
end

local r = get("/")
check(has(r, "HTTP/1.1 200 OK", "content-type: text/html", "content-length: 12", "<p>demo</p>",
  "cross-origin-opener-policy: same-origin", "cross-origin-embedder-policy: require-corp"), "the front page", r)
local etag = r:match('ETag: ("[^"]+")')
r = get("/", "-H 'If-None-Match: " .. etag .. "'")
check(has(r, "304 Not Modified") and not has(r, "demo"), "an unchanged file", r)
r = get("/sub/a.wasm?x=1")
check(has(r, "application/wasm", "0123456789"), "a file with a query", r)
r = get("/", "--head")
check(has(r, "200 OK", "content-length: 12") and not has(r, "demo"), "HEAD", r)
check(has(get("/empty.txt"), "200 OK", "content-length: 0"), "an empty file")

-- Ranges.
local function range(value, status, body, content_range)
  r = get("/sub/a.wasm", "-H 'Range: " .. value .. "'")
  local got = r:match("\r\n\r\n(.*)$")
  check(has(r, status) and got == body and (not content_range or has(r, "content-range: " .. content_range)), "Range: " .. value, r)
end
range("bytes=2-4", "206 ", "234", "bytes 2-4/10")
range("bytes=7-", "206 ", "789", "bytes 7-9/10")
range("bytes=0-999", "206 ", "0123456789", "bytes 0-9/10")
range("bytes=9-9", "206 ", "9", "bytes 9-9/10")
range("bytes=10-", "416 ", "", "bytes */10")
for _, odd in ipairs({ "bytes=4-2", "bytes=-3", "bytes=1-2,4-5", "bytes=", "bytes=1", "bytes=x-y", "lines=1-2",
  "bytes=99999999999999999999-", "bytes=0-99999999999999999999" }) do
  range(odd, "200 ", "0123456789")
end
r = get("/sub/a.wasm", "-H 'Range: bytes=1-2' -H 'If-Range: \"other\"'")
check(has(r, "200 OK", "0123456789"), "If-Range for another version", r)
check(has(get("/empty.txt", "-H 'Range: bytes=0-'"), "416 "), "a range of an empty file")

-- Paths that must not work.
for _, path in ipairs({ "/../secret", "/sub/../../secret", "/%2e%2e/secret", "/..%2fsecret", "/.hidden", "/sub", "/sub/",
  "/none", "//", "/..\\secret", "/c:/x", "/sub/a.wasm%00", "/" .. string.rep("a", 5000) }) do
  r = get(path)
  check(has(r, "404 Not Found") and not has(r, "secret"), "path " .. path:sub(1, 40), r)
end

-- Hosts and methods.
for host, status in pairs({ ["localhost:9000"] = "200 ", ["127.0.0.1"] = "200 ", ["example.com"] = "403 ",
  ["localhost.example.com"] = "403 ", ["example.com:" .. port] = "403 " }) do
  check(has(get("/", "-H 'Host: " .. host .. "'"), "HTTP/1.1 " .. status), "host " .. host)
end
check(has(get("/", "-X DELETE"), "405 "), "DELETE")
check(has(get("/", "-d x=1"), "405 "), "POST")

-- Raw requests, run at the same time where they must time out.
local H = " HTTP/1.1\r\nHost: localhost\r\n"
check(has(raw("GET /" .. H .. "Connection: close\r\n\r\n"), "200 OK", "demo"), "a plain raw request")
r = raw("GET /sub/a.wasm" .. H .. "\r\nHEAD /" .. H .. "\r\nGET /" .. H .. "Connection: close\r\n\r\n")
check(has(r, "0123456789", "demo") and select(2, r:gsub("200 OK", "")) == 3, "three requests in one piece", r)
for what, bad in pairs({ ["no host"] = "GET / HTTP/1.1\r\n\r\n|403 ", ["no version"] = "GET /\r\nHost: localhost\r\n\r\n|400 ",
  ["words"] = "hello there\r\n\r\n|405 ", ["a body"] = "GET /" .. H .. "Content-Length: 3\r\n\r\nabc|400 ",
  ["only line ends"] = "\r\n\r\n|405 ", ["a zero byte"] = "GET /\0" .. H .. "\r\n|400 ",
  ["too long"] = "GET /" .. H .. "X: " .. string.rep("a", 20000) .. "\r\n\r\n|431 " }) do
  local text, status = bad:match("^(.*)|(%d+ )$")
  r = raw(text)
  check(has(r, "HTTP/1.1 " .. status), "bad request: " .. what, r)
end

-- Many connections: whole files are right, and half-finished requests do not block others.
write("half", "GET / HTTP/1.1\r\nHost: loc")
run(("for i in $(seq 100); do curl -s --max-time 4 telnet://127.0.0.1:%d < %s/half > /dev/null 2>&1 & done; sleep 1"):format(port, dir))
check(has(get("/"), "200 OK", "demo"), "a request while 100 others are unfinished")
local sum = run("cksum < " .. dir .. "/site/big")
r = run(("cd %s && seq 40 | xargs -P 40 -I N sh -c 'curl -s --max-time 30 %s/big | cksum' | sort | uniq -c"):format(dir, base))
check(r:match("^%s*40 ") and has(r, (sum:gsub("\n", ""))), "40 large files at once", r)
run(("curl -s --max-time 1 --limit-rate 1000 %s/big > /dev/null"):format(base))
check(has(get("/"), "200 OK"), "a request after a download was cut off")

-- A second server on the same port, then the end.
r = run(("%s %s/site %d"):format(server, dir, port))
check(has(r, "is in use"), "a port in use", r)
check(run("kill " .. pid .. " && echo stopped"):find("stopped"), "the server ended early")
local log = assert(io.open(dir .. "/log")):read("a")
check(not log:find("runtime error") and not log:find("Sanitizer"), "memory checks", log)
run("rm -rf '" .. dir .. "'")
if failed > 0 then os.exit(1) end
print("serve passed")
