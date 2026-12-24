// Drive the demo in a private headless Chromium and measure it.
// node check.mjs SITE [QUERY]
// It starts its own server. Pictures go to CHECK_SHOTS or shots beside SITE. CHECK_CHROMIUM=1 opens
// Chromium in the demo and checks its sandbox. For another window size, give the places to
// click: the Go menu's Chromium entry, then the welcome page's text box (x,y,x,y).
import { spawn } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { browser as program } from "./browser.mjs";
import { terminalPrograms, windowPrograms } from "./check-programs.mjs";

const site = path.resolve(process.argv[2]);
const shots = path.resolve(process.env.CHECK_SHOTS ?? path.join(site, "../shots"));
// CHECK_MBIT=N serves at N megabits a second.
// CHECK_SAVE=FILE keeps the compiled drawing code of this run for image-pack.sh.
const port = 20000 + process.pid % 20000;
const server = spawn(path.join(import.meta.dirname, "../../build/serve"), [site, String(port), process.env.CHECK_MBIT ?? "0"], { stdio: "ignore" });
const query = process.argv[3] ?? "";
mkdirSync(shots, { recursive: true });
const profile = mkdtempSync(path.join(tmpdir(), "zest-check-"));
const browser = spawn(program, ["--headless=new", "--remote-debugging-port=0", `--user-data-dir=${profile}`,
  "--no-first-run", "--window-size=1280,800", ...(process.env.CHECK_FLAGS ?? "").split(" ").filter(Boolean), "about:blank"], { stdio: ["ignore", "ignore", "pipe"] });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let status = 1;
// If something hangs, say so and end. A full run takes a few minutes.
setTimeout(() => { problems.push("the check was still running after ten minutes"); browser.kill(); }, 600000);
const problems = [];
const need = (ok, text) => { if (!ok) problems.push(text); };
try {
  const endpoint = await new Promise((resolve, reject) => {
    let text = "";
    browser.stderr.on("data", (b) => { text += b; const m = /ws:\/\/\S+/.exec(text); if (m) resolve(m[0]); });
    browser.on("exit", () => reject(new Error(`Chromium ended: ${text}`)));
    setTimeout(() => reject(new Error("Chromium did not start")), 15000);
  });
  const ws = new WebSocket(endpoint);
  await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
  let id = 0;
  const waiting = new Map();
  ws.onclose = () => { for (const w of waiting.values()) w.reject(new Error("the browser is gone")); };
  ws.onmessage = ({ data }) => {
    const m = JSON.parse(data);
    if (m.method === "Runtime.exceptionThrown") console.log("page error:", m.params.exceptionDetails.exception?.description ?? m.params.exceptionDetails.text);
    if (!m.id) return;
    const w = waiting.get(m.id);
    waiting.delete(m.id);
    m.error ? w.reject(new Error(m.error.message)) : w.resolve(m.result);
  };
  let session;
  const send = (method, params = {}) => new Promise((resolve, reject) => {
    if (ws.readyState !== WebSocket.OPEN) throw new Error("the browser is gone");
    waiting.set(++id, { resolve, reject });
    ws.send(JSON.stringify({ id, method, params, sessionId: session }));
  });
  const { targetInfos } = await send("Target.getTargets");
  session = (await send("Target.attachToTarget", { targetId: targetInfos.find((t) => t.type === "page").targetId, flatten: true })).sessionId;
  await send("Runtime.enable");
  await send("Page.enable");
  await send("Emulation.setFocusEmulationEnabled", { enabled: true });
  const sent = async () => {
    const [bytes, requests] = (await (await fetch(`http://localhost:${port}/sent`)).text()).split(" ");
    return `${(bytes / 1e6).toFixed(1)} MB sent in ${requests} requests`;
  };
  const js = async (expression) => (await send("Runtime.evaluate", { expression, awaitPromise: true, returnByValue: true })).result.value;
  const shot = async (name) => writeFileSync(path.join(shots, `${name}.png`), Buffer.from((await send("Page.captureScreenshot")).data, "base64"));
  const click = async (x, y) => {
    for (const type of ["mouseMoved", "mousePressed", "mouseReleased"]) await send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
  };
  const keys = { "\n": ["Enter", "Enter", 13], " ": ["Space", " ", 32], "/": ["Slash", "/", 191], "-": ["Minus", "-", 189] };
  const type = async (text) => {
    for (const ch of text) {
      const [code, key, vk] = keys[ch] ?? (/\d/.test(ch) ? [`Digit${ch}`, ch, ch.charCodeAt(0)] : [`Key${ch.toUpperCase()}`, ch, ch.toUpperCase().charCodeAt(0)]);
      await send("Input.dispatchKeyEvent", { type: "rawKeyDown", code, key, windowsVirtualKeyCode: vk });
      await send("Input.dispatchKeyEvent", { type: "keyUp", code, key, windowsVirtualKeyCode: vk });
      await sleep(15);
    }
  };
  // The console's text, and typing into it. The terminal needs the characters too.
  const screen = () => js(`(() => { const b = demo.term.buffer.active; let s = ""; for (let i = 0; i < b.length; i++) { const l = b.getLine(i); s += (l.isWrapped ? "" : "\\n") + l.translateToString(true); } return s; })()`);
  const typeConsole = async (text) => {
    for (const ch of text) {
      const [code, key, vk] = keys[ch] ?? (/[a-z]/i.test(ch) ? [`Key${ch.toUpperCase()}`, ch, ch.toUpperCase().charCodeAt(0)] : ["", ch, 0]);
      await send("Input.dispatchKeyEvent", { type: "keyDown", code, key, windowsVirtualKeyCode: vk, text: ch === "\n" ? "\r" : ch });
      await send("Input.dispatchKeyEvent", { type: "keyUp", code, key, windowsVirtualKeyCode: vk });
    }
  };
  const until = async (test, ms) => { for (const t = Date.now(); Date.now() - t < ms; await sleep(50)) if (await test()) return true; return false; };
  // Time from an input to the next frame, and to the last frame of the burst it causes.
  const settle = async (act) => {
    const from = await js("window.c0 = demo.commits, window.t0 = performance.now()");
    void from;
    await act();
    return js(`new Promise((done) => { let n = c0, first = 0, last = 0; const t = setInterval(() => { const now = performance.now();
      if (demo.commits !== n) { n = demo.commits; first ||= now; last = now; }
      if ((first && now - last > 700) || now - t0 > (window.limit ?? 8000)) { clearInterval(t); done({ first: Math.round(first - t0), last: Math.round(last - t0), frames: n - c0 }); } }, 4); })`);
  };
  // Run a shell command in the guest. exec() reads both outputs; a program whose output nobody reads can stall.
  const run = (command) => js(`demo.vm.exec("sh", ["-c", ${JSON.stringify(command)}]).then((r) => r.stdout)`);
  // The desktop's own environment, for commands that need it.
  const environment = `export $(tr "\\0" "\\n" < /proc/$(pgrep -x tam-dock | head -n 1)/environ | grep -E "^(TAM_PANE_SOCKET|XDG_RUNTIME_DIR|WAYLAND_DISPLAY)=")`;
  // Ask the demo's compositor: tam-pane msg WHAT.
  const msg = (what) => run(`${environment}; /opt/tam-zest/tam-pane msg ${what}`);
  const helpers = { js, run, msg, shot, screen, typeConsole, until, need, environment };
  // The full check also tries every other program.
  const programs = process.env.CHECK_CHROMIUM && !process.env.CHECK_SAVE;
  await send("Page.navigate", { url: `http://localhost:${port}/${query}` });
  const slow = !!process.env.CHECK_MBIT;
  // Type before the prompt is there. Nothing may be lost.
  need(await until(() => js("!!window.demo?.term"), 30000), "the console did not open");
  await js("demo.term.focus()");
  await typeConsole("echo early-$SHELL\n");
  const prompt = await until(async () => (await js("!!window.demo?.times.prompt")) || !(await js("document.getElementById('restart')?.hidden ?? true")), slow ? 30000 : 15000)
    && await until(async () => /close the tab\.\s+\S/.test(await screen()), 5000);
  await shot("0-console");
  need(prompt, "the console prompt did not appear");
  need(/Linux version|Booting Linux/.test(await screen()), "the console does not show the kernel's messages");
  if (slow) need((await js("demo.times.prompt")) < 10000, "the prompt took more than 10 seconds");
  console.log("prompt:", JSON.stringify(await js("demo.times")), "|", await sent());
  need(await until(async () => (await screen()).includes("\nearly-/usr/local/bin/tam-clam"), 5000), "typing before the prompt was lost");
  await typeConsole("echo console-$SHELL\n");
  need(await until(async () => (await screen()).includes("\nconsole-/usr/local/bin/tam-clam"), 5000), "a typed command did not run in tam-clam");
  await typeConsole("tam-desktop\n");
  let shown = false;
  for (let i = 0; i < (slow ? 120 : 44) && !shown; i++) {
    await sleep(500);
    shown = await js("!!window.demo?.times.ready");
    if (await js("!document.getElementById('restart')?.hidden")) break;
  }
  await sleep(300);
  await shot("1-start");
  console.log("message:", await js("document.getElementById('message').textContent"), "| cover hidden:", await js("document.getElementById('cover').hidden"));
  console.log("times (ms):", JSON.stringify(await js("demo.times")), "|", await sent());
  console.log("windows:", JSON.stringify(await js("demo.wl?.windows().map((w) => ({ title: w.title, maximized: w.maximized }))")));
  console.log("cpus:", await js("demo.vm?.stats().cpus"), await js("String(demo.cpuBlocker ?? '')"), "| GL:", JSON.stringify(await js("demo.vm?.gl?.status")));
  need(shown, "the desktop did not appear");
  if (process.env.CHECK_MBIT) {
    need((await js("demo.times.ready")) < 60000, "the desktop took more than 60 seconds");
    need(parseFloat(await sent()) < 150, "the desktop needed more than 150 MB");
  }
  if (shown) {
    const key = await settle(() => type("l"));
    console.log("one key:", JSON.stringify(key));
    need(key.frames > 0, "a key drew nothing");
    console.log("rest of 'ls /' and Enter:", JSON.stringify(await settle(() => type("s /\n"))));
    await shot("2-typed");
    // The tag buttons in the top bar, at the usual window size.
    for (const [tag, x] of [[2, 1030], [1, 998]]) {
      await settle(() => click(x, 14));
      if (tag === 2) await shot("3-tag2");
      const tags = await msg("tags");
      need(new RegExp(`\\bview=${tag}\\b`).test(tags), `tag ${tag} was not selected: ${tags.trim()}`);
    }
    for (const step of (process.env.CHECK_CLICKS ?? "").split(";").filter(Boolean)) {
      const [name, x, y, text] = step.split(",");
      console.log(`click ${name}:`, JSON.stringify(await settle(() => click(Number(x), Number(y)))));
      if (text) console.log(`  type:`, JSON.stringify(await settle(() => type(`${text}\n`))));
      await shot(`3-${name}`);
    }
    if (process.env.CHECK_CHROMIUM) {
      const places = process.env.CHECK_CHROMIUM;
      const go = (places === "1" ? "209,140,300,460" : places).split(",").map(Number);
      await settle(() => click(32, 14));
      const t0 = Date.now(), title = async (t) => (await msg("windows")).includes(`title=${t}`);
      await click(go[0], go[1]);
      for (const t of ["Welcome to Tamlinux", "Typed 5"]) {
        while (!(await title(t)) && Date.now() - t0 < 30000) await sleep(100);
        need(await title(t), `Chromium never showed "${t}"`);
        console.log(`chromium "${t}":`, (await title(t)) ? `${Date.now() - t0} ms` : "never", "|", await sent());
        // tam-pane logs when the window's own picture is first shown.
        need(await until(async () => Number(await run("grep -c 'content visible.*app=chromium' /tmp/tam-desktop.log")) > 0, 30000), "Chromium's window was never drawn");
        // Go on when the picture has not changed for half a second.
        await until(async () => { const seen = await js("demo.commits"); await sleep(500); return seen === await js("demo.commits"); }, 10000);
        console.log(`  drawn: ${Date.now() - t0} ms`);
        await sleep(300);
        await shot(`5-${t.split(" ")[0].toLowerCase()}`);
        if (t !== "Typed 5") { await click(go[2], go[3]); await type("hello"); }
      }
      const processes = await run(`for p in $(pgrep chromium); do echo "$(tr "\\0" " " < /proc/$p/cmdline | grep -oE -- "--type=[a-z-]*|no-sandbox" | tr "\\n" " ") $(grep -E "^(Seccomp|NoNewPrivs|NSpid|VmRSS):" /proc/$p/status | tr -s "[:space:]" " ")"; done; free -m; ls -l /usr/lib/chromium/chrome-sandbox`);
      console.log("chromium processes:\n" + processes);
      const renderers = processes.split("\n").filter((l) => l.includes("--type=renderer"));
      need(renderers.length > 0 && renderers.every((l) => /Seccomp: 2/.test(l) && /NSpid: \d+ \d+/.test(l)) && !processes.includes("no-sandbox"), "Chromium is not sandboxed");
    }
    if (process.env.CHECK_CHROMIUM && !process.env.CHECK_SAVE) {
      // Read every file while memory is in use. A file that cannot be unpacked would crash its program.
      const t = Date.now();
      const read = await run(`cd /; sudo find usr opt etc -xdev -type f -print0 | sudo xargs -0 -P4 -n 100 cat 2>/tmp/unread | wc -c; head -n 3 /tmp/unread; dmesg | grep -iE "erofs.*(fail|error)" | head -n 3`);
      console.log(`read every file: ${Date.now() - t} ms`, read);
      need(/^\d+$/.test(read.trim()) && Number(read) > 5e8, "some files in the image cannot be read");
    }
    if (process.env.CHECK_SAVE) {
      // unkernel 0.3.0 sometimes stalls while a program writes more than its buffers
      // hold (1 time in 12 on an M1). Pieces of 48 kB always fit.
      const size = Number(await run("tar -C /opt/tam-zest/shaders -cf /tmp/drawing.tar . && wc -c < /tmp/drawing.tar"));
      const parts = [];
      for (let at = 0; at < size; at += 36000) parts.push(Buffer.from(await run(`tail -c +${at + 1} /tmp/drawing.tar | head -c 36000 | base64 -w0`), "base64"));
      const tar = Buffer.concat(parts);
      if (tar.length !== size || size < 100000) throw new Error("the compiled drawing code could not be saved");
      writeFileSync(process.env.CHECK_SAVE, tar);
      console.log("saved compiled drawing code:", tar.length, "bytes");
    }
    await js("window.limit = 1500");
    await settle(() => send("Input.dispatchMouseEvent", { type: "mouseMoved", x: 700, y: 400 }));
    await shot("4-pointer");
    // The pointer image the page shows: its size and how many of its pixels are visible.
    for (const [name, x, y] of [["terminal", 400, 300], ["bar", 600, 14], ["Go", 32, 14]]) {
      await settle(() => send("Input.dispatchMouseEvent", { type: "mouseMoved", x, y }));
      console.log(`pointer over ${name}:`, await js(`(async () => {
        const css = getComputedStyle(document.elementFromPoint(${x}, ${y})).cursor;
        const url = /url\\("([^"]+)"/.exec(css)?.[1];
        if (!url) return css;
        const image = new Image(); image.src = url; await image.decode();
        const canvas = new OffscreenCanvas(image.width, image.height), g = canvas.getContext("2d");
        g.drawImage(image, 0, 0);
        const d = g.getImageData(0, 0, image.width, image.height).data;
        let seen = 0; for (let i = 3; i < d.length; i += 4) if (d[i] > 128) seen++;
        return image.width + "x" + image.height + ", " + seen + " visible pixels";
      })()`));
    }
    // Leave the desktop, use the prompt again, and start the desktop a second time.
    await msg("dispatch quit");
    need(await until(() => js("demo.desktop === 'off' && document.getElementById('cover').hidden"), 15000), "leaving the desktop did not return to the console");
    await typeConsole("echo back-$?\n");
    need(await until(async () => (await screen()).includes("\nback-0"), 5000), "the prompt did not come back after the desktop");
    await shot("6-back");
    if (programs) await terminalPrograms(helpers);
    await typeConsole("tam-desktop\n");
    need(await until(() => js("demo.desktop === 'on'"), 20000), "the desktop did not start a second time");
    const f = await js("new Promise((r) => { const c = demo.commits, t = performance.now(); setTimeout(() => r((demo.commits - c) / (performance.now() - t) * 1000), 1500); })");
    console.log("idle frames per second:", f.toFixed(1));
    if (programs) await windowPrograms(helpers);
  }
  console.log("--- last log lines");
  console.log((await run("tail -n 15 /tmp/tam-desktop.log"))?.slice(-1500));
  console.log((await js("demo.log.filter((l) => !/^c1→/.test(l)).slice(-30).join('\\n')"))?.slice(-3500));
  console.log(problems.length ? `FAILED: ${problems.join("; ")}` : "PASSED");
  if (!problems.length) status = 0;
} catch (error) {
  console.log(`FAILED: ${[...problems, error.message].join("; ")}`);
} finally {
  server.kill();
  browser.kill();
  await new Promise((r) => { browser.exitCode !== null || browser.signalCode !== null ? r() : browser.on("exit", r); });
  rmSync(profile, { recursive: true, force: true });
}
process.exit(status);
