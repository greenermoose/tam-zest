// The Tamlinux demo page: boots unkernel, starts the desktop in the guest and
// shows its one Wayland window over the whole tab.
import { checkSupport, createKernel, webCpuBlocker } from "./unkernel/web.mjs";
import { createStreamLink, createWland } from "./wland/client.mjs";

const WAYLAND_PORT = 1023; // where the guest's relay (wlandr) connects
const query = new URLSearchParams(location.search);
const $ = (id) => document.getElementById(id);
const times = {}; // milliseconds since the page started, for measurements
const mark = (name) => { times[name] ??= Math.round(performance.now()); };
const say = (text) => { $("message").textContent = text; };
const log = [];
const demo = (window.demo = { times, log, commits: 0 });
let over = false;
let framesSinceTerminal = 0;

function fail(text) {
  if (over) return;
  over = true;
  say(text);
  $("cover").hidden = false;
  $("restart").hidden = false;
}
$("restart").onclick = () => location.reload();
// If the last starting frame never comes, a click shows the desktop anyway.
$("cover").addEventListener("pointerdown", () => { if (times.terminal && !over) $("cover").hidden = true; });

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
  const vm = (demo.vm = await createKernel({
    worker: true,
    cpus,
    memoryMiB: Number(query.get("mem") ?? 1024),
    distro: new URL("./tamlinux.erofs", import.meta.url).href,
    shm: true,
    gl: query.get("gl") === "1", // off: tam-pane needs dmabuf import, which guest GL lacks
    commands: {
      "demo-window": (call) => {
        log.push(`window at ${Math.round(performance.now())} ms: ${call.args.join(" | ")}`);
        if (call.args[0] === "window.open") mark("terminal");
      },
    },
    log: (line) => { log.push(line); },
  }));
  mark("kernel");
  vm.exited.then((end) => fail(`Linux stopped (${end.reason ?? end.kind}). Your work in the demo is gone.`));

  const wl = (demo.wl = await createWland({
    container: $("desktop"),
    wasm: new URL("./wland/wland.wasm", import.meta.url).href,
    link: createStreamLink(accepted(vm.vsock.listen(WAYLAND_PORT))),
    buffers: buffers(vm),
    scale: query.has("scale") ? Number(query.get("scale")) : undefined,
    shortcuts: false,
    onWindowsChange() {
      for (const w of wl?.windows() ?? []) if (!w.maximized) w.setMaximized(true);
    },
    onEvent(event) {
      if (event.type === "commit") {
        demo.commits++;
        mark("firstFrame");
        // The first frame after the terminal opens has only its outline. The second shows the whole desktop.
        if (times.terminal && !times.ready && !over && ++framesSinceTerminal === 2) {
          mark("ready");
          $("cover").hidden = true;
        }
      } else if (event.type === "log" || event.type === "error") {
        log.push(event.line ?? event.detail);
        if (log.length > 2000) log.splice(0, 1000);
      }
    },
  }));

  say("Starting the desktop");
  // The visitor's clock as a fixed offset: the image has no time zone data.
  const offset = new Date().getTimezoneOffset();
  const hours = String(Math.floor(Math.abs(offset) / 60)), minutes = String(Math.abs(offset) % 60).padStart(2, "0");
  const env = {
    TZ: `<local>${offset < 0 ? "-" : ""}${hours}:${minutes}`,
    // Drawing code that Mesa compiled in an earlier run (see README.md).
    MESA_SHADER_CACHE_DIR: "/opt/tam-zest/shaders",
  };
  if (query.get("gl") === "1") env.GALLIUM_DRIVER = "virpipe";
  if (query.has("driver")) env.GALLIUM_DRIVER = query.get("driver");
  const desktop = await vm.spawn("wland", ["/opt/tam-zest/tam-zest"], { env, pty: false });
  mark("spawned");
  for (const stream of [desktop.stdout, desktop.stderr]) void collect(stream);
  const end = await desktop.ended;
  fail(end.code === 0 ? "You left Tamlinux. Thank you for trying it." : "The desktop stopped unexpectedly.");
}

async function* accepted(listener) {
  for (;;) {
    const connection = await listener.accept();
    if (!connection) return;
    yield connection;
  }
}

async function collect(stream) {
  const decoder = new TextDecoder();
  for await (const bytes of stream) log.push(decoder.decode(bytes, { stream: true }));
}

start().catch((error) => {
  log.push(String(error?.stack ?? error));
  fail(`The demo could not start. ${error?.message ?? error}`);
});
