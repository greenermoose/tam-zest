-- Exercise the real console transitions without a server, browser or guest.
-- Node supplies the checker with stand-ins for the browser operations.
local bridge = [=[
import { restartDesktop } from "./src/web/check-programs.mjs";
const mode = process.argv[2];
const actions = [];
await restartDesktop({
  msg: () => "",
  run: () => { actions.push("guest"); return ""; },
  until: (test) => test(),
  js: (expr) => {
    if (expr.includes("=== 'off'")) return mode !== "desktop";
    if (expr.includes("=== 'on'")) return mode !== "restart";
    if (expr.includes("demo.commits")) { actions.push("frames"); return 1; }
    return "Tamlinux help";
  },
  screen: () => mode === "prompt" ? "" : "\nback-0",
  typeConsole: (s) => actions.push("type " + s.trim()),
  shot: (s) => actions.push("shot " + s),
  need: (ok, text) => { if (!ok) actions.push("failed " + text); return ok; },
}, mode === "desktop" || mode === "program");
console.log(actions.join("\n"));
]=]

local function check(mode, expected, absent)
  local p = assert(io.popen("node --input-type=module - " .. mode .. " <<'NODE'\n" .. bridge .. "NODE"))
  local output = p:read("a")
  assert(p:close(), output)
  for _, marker in ipairs(expected) do
    assert(output:find(marker, 1, true), mode .. " missing " .. marker .. "\n" .. output)
  end
  for _, marker in ipairs(absent) do
    assert(not output:find(marker, 1, true), mode .. " unexpected " .. marker .. "\n" .. output)
  end
end

check("desktop", {"failed leaving the desktop", "guest"}, {"type ", "shot ", "frames"})
check("prompt", {"type echo back", "failed the prompt"}, {"type tam-desktop", "frames"})
check("program", {"type clear; tam --help", "failed tam-help did not return"},
  {"tam show tam-edit", "type tam-desktop", "frames"})
check("restart", {"type tam-desktop", "failed the desktop did not start"}, {"frames"})
check("success", {"shot 6-back", "type tam-desktop", "frames"}, {"failed "})
print("Web check prerequisites passed")
