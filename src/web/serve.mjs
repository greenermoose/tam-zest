// Serve the demo on this computer only: node serve.mjs SITE [PORT] [MBIT]
// PLAIN=1 leaves out the isolation headers, as many web hosts do.
// MBIT limits the speed, shared by all requests, with a 20 ms wait before each answer.
// The page needs the isolation headers for shared memory, and the disk image
// is read in pieces with Range requests.
import { createReadStream, statSync } from "node:fs";
import { createServer } from "node:http";
import path from "node:path";
import { Readable } from "node:stream";

const site = path.resolve(process.argv[2]);
const port = Number(process.argv[3] ?? 8097);
const types = { ".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".mjs": "text/javascript", ".wasm": "application/wasm" };

function locate(url) {
  const name = decodeURIComponent(new URL(url, "http://localhost").pathname);
  const file = path.join(site, name === "/" ? "index.html" : name);
  return file.startsWith(site + path.sep) ? file : null;
}

const rate = Number(process.argv[4] ?? 0) * 1e6 / 8; // bytes per second, 0 for no limit
let free = 0; // when the shared line is next free, in milliseconds
async function* paced(chunks) {
  await new Promise((r) => setTimeout(r, 20));
  for await (const chunk of chunks) {
    free = Math.max(free, performance.now()) + chunk.length / rate * 1000;
    const wait = free - performance.now();
    if (wait > 1) await new Promise((r) => setTimeout(r, wait));
    yield chunk;
  }
}

let requests = 0, sent = 0; // bytes of files served, for check.mjs

createServer((req, res) => {
  if (req.url === "/sent") return res.end(`${sent} ${requests}`);
  requests++;
  let file, stat;
  try {
    file = locate(req.url);
    stat = file && statSync(file);
  } catch {}
  if (!stat?.isFile()) return res.writeHead(404).end("Not found\n");
  const etag = `"${stat.size.toString(16)}-${Math.floor(stat.mtimeMs).toString(16)}"`;
  const headers = {
    ...(process.env.PLAIN ? {} : {
      "cross-origin-opener-policy": "same-origin",
      "cross-origin-embedder-policy": "require-corp",
      "cross-origin-resource-policy": "same-origin",
    }),
    "content-type": types[path.extname(file)] ?? "application/octet-stream",
    "cache-control": "no-cache",
    "accept-ranges": "bytes",
    etag,
  };
  if (req.headers["if-none-match"] === etag) return res.writeHead(304, headers).end();
  let start = 0, end = stat.size - 1, status = 200;
  const range = /^bytes=(\d+)-(\d*)$/.exec(req.headers.range ?? "");
  if (range) {
    start = Number(range[1]);
    if (range[2]) end = Math.min(Number(range[2]), end);
    if (start > end) return res.writeHead(416, { ...headers, "content-range": `bytes */${stat.size}` }).end();
    status = 206;
    headers["content-range"] = `bytes ${start}-${end}/${stat.size}`;
  }
  headers["content-length"] = end - start + 1;
  res.writeHead(status, headers);
  if (req.method === "HEAD") return res.end();
  sent += end - start + 1;
  const body = createReadStream(file, { start, end });
  (rate ? Readable.from(paced(body)) : body).on("error", () => res.destroy()).pipe(res);
}).on("error", (error) => {
  console.error(error.code === "EADDRINUSE" ? `Port ${port} is in use. Add another number to the command, such as PORT=${port + 1}.` : error.message);
  process.exit(1);
}).listen(port, "127.0.0.1", () => console.log(`Open http://localhost:${port}/ in a browser.`));
