// The Tamlinux demo page: boots unkernel and shows the kernel's console. When
// somebody types tam-desktop there, it shows the desktop's one Wayland window
// over the whole tab, until they leave the desktop.
import { checkSupport, createKernel, webCpuBlocker } from "./unkernel/web.mjs";
import { FitAddon } from "./addon-fit/addon-fit.mjs";
import { Terminal } from "./xterm/xterm.mjs";

const WAYLAND_PORT = 1023; // where the guest's relay (wlandr) connects
const query = new URLSearchParams(location.search);
const $ = (id) => document.getElementById(id);
const times = {}; // milliseconds since the page started, for measurements
const mark = (name) => { times[name] ??= Math.round(performance.now()); };
const say = (text) => { $("message").textContent = text; $("cover").hidden = false; };
const log = [];
const demo = (window.demo = { times, log, commits: 0, desktop: "off" }); // off, starting or on
let over = false;
let framesSinceWindow = -1; // counted once the desktop's first window opens

function fail(text) {
  if (over) return;
  over = true;
  say(text);
  $("restart").hidden = false;
}
$("restart").onclick = () => location.reload();
// If the last starting frame never comes, a click shows the desktop anyway.
$("cover").addEventListener("pointerdown", () => { if (framesSinceWindow >= 0) desktopReady(); });

// The compositor reads the guest's window buffers in place where it can.
function buffers(vm) {
  return {
    async open(handle) {
      if (handle.kind !== "kwshm") throw new Error(`unexpected buffer kind ${handle.kind}`);
      return vm.shm.openId(handle.id);
    },
    close(file) { void file.close(); },
    view(file, offset, length) {
      if (!file.inPlace) return null;
      try {
        return file.views(offset, length);
      } catch (error) {
        if (error.code === "EAGAIN") return null;
        throw error;
      }
    },
    async readv(file, reads) {
      await Promise.all(reads.map(async (r) => { r.dst.set(await file.read(r.offset, r.dst.length)); }));
    },
    async read(file, offset, dst) { dst.set(await file.read(offset, dst.length)); },
  };
}

// Where the web host does not send the isolation headers, let isolate.js add
// them, and load the page again through it. Only once, so it cannot loop.
async function isolate() {
  if (crossOriginIsolated || !navigator.serviceWorker || sessionStorage.getItem("isolated")) return false;
  sessionStorage.setItem("isolated", "1");
  await navigator.serviceWorker.register(new URL("./isolate.js", import.meta.url));
  await navigator.serviceWorker.ready;
  location.reload();
  return true;
}

// The kernel's console, from the first boot message on.
function openConsole() {
  const term = (demo.term = new Terminal({
    cursorBlink: false, // a blinking cursor would keep the computer busy
    fontFamily: '"DejaVu Sans Mono", Menlo, Consolas, monospace',
    fontSize: 15,
    scrollback: 5000,
    theme: { background: "#14181c", foreground: "#e6e9ec" },
  }));
  const fit = new FitAddon();
  term.loadAddon(fit);
  term.open($("console"));
  term.parser.registerOscHandler(5379, (what) => { if (what === "prompt") mark("prompt"); return true; }); // from console.sh
  fit.fit();
  new ResizeObserver(() => { if (demo.desktop !== "on") fit.fit(); }).observe($("console"));
  return term;
}

function desktopReady() {
  if (over || demo.desktop !== "starting") return;
  demo.desktop = "on";
  mark("ready");
  $("cover").hidden = true;
}

// The answer is shell settings, which tam-desktop reads.
async function startDesktop(vm) {
  if (demo.desktop !== "off") throw new Error("The desktop is already running.");
  demo.desktop = "starting";
  framesSinceWindow = -1;
  mark("asked");
  say("Starting the desktop");
  $("desktop").hidden = false;
  demo.term.blur();
  try {
    demo.wl ??= await openWland(vm);
  } catch (error) {
    stopDesktop();
    throw error;
  }
  // The visitor's clock as a fixed offset: the image has no time zone data.
  const offset = new Date().getTimezoneOffset();
  const hours = String(Math.floor(Math.abs(offset) / 60)), minutes = String(Math.abs(offset) % 60).padStart(2, "0");
  const driver = query.get("driver") ?? (query.get("gl") === "1" ? "virpipe" : "");
  if (!/^\w*$/.test(driver)) throw new Error("?driver= is not a driver's name.");
  return `TZ='<local>${offset < 0 ? "-" : ""}${hours}:${minutes}'${driver && ` GALLIUM_DRIVER=${driver}`}\n`;
}

function stopDesktop() {
  demo.desktop = "off";
  $("desktop").hidden = true;
  if (!over) $("cover").hidden = true;
  demo.term.focus();
}

// wland is loaded only here, so the console does not wait for it.
async function openWland(vm) {
  const { createStreamLink, createWland } = await import("./wland/client.mjs");
  const wl = await createWland({
    container: $("desktop"),
    wasm: new URL("./wland/wland.wasm", import.meta.url).href,
    link: createStreamLink(accepted(vm.vsock.listen(WAYLAND_PORT))),
    buffers: buffers(vm),
    scale: query.has("scale") ? Number(query.get("scale")) : undefined,
    shortcuts: false,
    onWindowsChange() {
      for (const w of demo.wl?.windows() ?? []) if (!w.maximized) w.setMaximized(true);
    },
    onEvent(event) {
      if (event.type === "commit") {
        demo.commits++;
        // The first frame after the terminal opens has only its outline. The second shows the whole desktop.
        if (framesSinceWindow >= 0 && ++framesSinceWindow === 2) desktopReady();
      } else if (event.type === "log" || event.type === "error") {
        log.push(event.line ?? event.detail);
        if (log.length > 2000) log.splice(0, 1000);
      }
    },
  });
  return wl;
}

async function start() {
  if (await isolate()) return;
  const support = await checkSupport();
  if (!support.ok) {
    log.push(...support.problems);
    fail("This browser cannot run the demo. It needs Chrome or Edge 137, Firefox 153, Safari 27, or a later version.");
    $("restart").hidden = true;
    return;
  }
  const blocked = webCpuBlocker({ worker: true });
  const cpus = blocked ? 1 : Number(query.get("cpus") ?? Math.min(4, Math.max(1, navigator.hardwareConcurrency >> 1)));
  demo.cpuBlocker = blocked;
  say("Downloading and starting Linux");
  const term = openConsole();
  // Keep what is typed until the guest has demo-page, which tam-desktop runs.
  const typed = [];
  let type = (data) => { typed.push(data); };
  term.onData((text) => type(text));
  term.onBinary((text) => type(Uint8Array.from(text, (c) => c.charCodeAt(0))));
  const vm = (demo.vm = await createKernel({
    worker: true,
    cpus,
    consoleSize: { cols: term.cols, rows: term.rows },
    memoryMiB: Number(query.get("mem") ?? 1024),
    distro: new URL("./tamlinux.erofs", import.meta.url).href,
    shm: true,
    gl: query.get("gl") === "1", // off: tam-pane needs dmabuf import, which guest GL lacks
    onOutput(bytes) { // from the kernel's first message
      if (!times.console) { mark("console"); $("cover").hidden = true; term.focus(); }
      term.write(bytes);
    },
    log: (line) => { log.push(line); },
  }));
  mark("kernel");
  term.onResize(({ cols, rows }) => vm.resize(cols, rows));
  await vm.addCommand("demo-page", (call) => {
    const [what, ...rest] = call.args;
    if (what === "start") return startDesktop(vm);
    if (what === "stop") return stopDesktop();
    log.push(`${what} at ${Math.round(performance.now())} ms: ${rest.join(" | ")}`);
    if (what === "window.open" && framesSinceWindow < 0) framesSinceWindow = 0;
  });
  type = (data) => vm.write(data);
  typed.splice(0).forEach(type);
  const end = await vm.exited;
  fail(end.code === 0 ? "Linux has shut down. Thank you for trying Tamlinux." : `Linux stopped (${end.reason ?? end.kind}). Your work in the demo is gone.`);
}

async function* accepted(listener) {
  for (;;) {
    const connection = await listener.accept();
    if (!connection) return;
    yield connection;
  }
}

start().catch((error) => {
  log.push(String(error?.stack ?? error));
  fail(`The demo could not start. ${error?.message ?? error}`);
});
