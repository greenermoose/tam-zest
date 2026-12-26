// The programs beside the desktop's own (see src/demo.mk). check.mjs gives its
// helpers. Every program must print its version and then show itself.
// These checks use the VM directly, even if the console has stopped responding.
async function guestPrograms({ run, need }) {
  // tam's helpers (tam-man and the like) open pages through tam; they are not
  // version-printing programs, so the loop skips them and tam itself is next.
  // The tam-stem commands (BD04) are mostly scripts with no --version; each
  // is tried by name below instead.
  const stemNames = "*/tam-browser-command|*/tam-cmd-present|*/tam-cmd-terminal-cwd|*/tam-default-editor|*/tam-font-current|*/tam-font-list|*/tam-hook|*/tam-launch-or-focus|*/tam-open|*/tam-prompt|*/tam-settings-preserve|*/tam-show-done|*/tam-show-logo|*/tam-system-stats|*/tam-toggle|*/tam-toggle-enabled|*/tam-toggle-idle";
  const versions = await run(`for p in /usr/bin/tam-*; do case $p in */tam-man|*/tam-info|*/tam-tldr|*/tam-archwiki|${stemNames}) continue;; esac; if o=$(timeout 5 $p --version 2>&1); then echo "ok $o" | head -n 1; else echo "FAIL $p $o"; fi; done`);
  console.log(versions);
  need(versions.split("\n").filter((l) => l.startsWith("ok ")).length === 12 && !versions.includes("FAIL"), "not every program printed its version");
  const tamVersion = await run(`tam --version 2>&1 | head -n 1`);
  console.log(`tam version: ${tamVersion.trim()}`);
  need(/^tam (command )?\d/.test(tamVersion.trim()), "tam did not print its version");
  const helpers = await run(`for p in tam-man tam-info tam-tldr tam-archwiki; do command -v $p || echo "MISSING $p"; done`);
  need(!helpers.includes("MISSING"), `tam helpers missing: ${helpers.trim()}`);
  const installer = await run(`test -e /usr/bin/tam-upgrade && echo PRESENT; test -e /usr/lib/tamlinux/grow && echo PRESENT; echo done`);
  need(!installer.includes("PRESENT"), "installer files are in the image");
  // tam-stem commands kept for the demo (BD04, see P05). Each runs the way
  // someone at the prompt runs it first; any FAIL line fails the check.
  const stem = await run(`
    tam-cmd-present tam-edit && echo present-ok || echo present-FAIL
    tam-cmd-present no-such-tam-thing-zzz || echo absent-ok
    tam-show-logo | grep -q linux && echo logo-ok || echo logo-FAIL
    tam-default-editor tam-edit && [ "$(tam-default-editor)" = tam-edit ] && echo editor-ok || echo editor-FAIL
    f=$(tam-font-current); [ -n "$f" ] && echo "font-ok $f" || echo font-FAIL
    tam-font-list | grep -q . && echo fonts-ok || echo fonts-FAIL
    mkdir -p ~/.config/tamlinux/hooks && printf '#!/bin/sh\\necho hooked-$1\\n' > ~/.config/tamlinux/hooks/bd04 && chmod +x ~/.config/tamlinux/hooks/bd04
    tam-hook bd04 xyz | grep -q hooked-xyz && echo hook-ok || echo hook-FAIL
    tam-toggle bd04flag on && tam-toggle-enabled bd04flag && echo toggle-on-ok || echo toggle-on-FAIL
    tam-toggle bd04flag off; tam-toggle-enabled bd04flag || echo toggle-off-ok
    tam-toggle-idle allow-idle >/dev/null && tam-toggle-idle status | grep -q '"enabled":false' && echo idle-off-ok || echo idle-off-FAIL
    tam-toggle-idle stay-awake >/dev/null && tam-toggle-idle status | grep -q '"enabled":true' && echo idle-on-ok || echo idle-on-FAIL
    tam-toggle-idle allow-idle >/dev/null
    printf 'y\\n' > /tmp/bd04-in; : > /tmp/bd04-out; export TAM_PROMPT_TTY=/tmp/bd04-in TAM_PROMPT_OUT=/tmp/bd04-out; tam-prompt confirm Continue; echo prompt-y:$?
    printf '\\n' > /tmp/bd04-in; tam-prompt confirm Continue; echo prompt-n:$?
    printf 'hello\\n' > /tmp/bd04-in; tam-prompt input --prompt 'Name: '
    s=$(tam-system-stats --bar-widget); echo "$s" | grep -q '^cpu' && echo "$s" | grep -q '^load' && echo stats-ok || echo stats-FAIL
    tam-system-stats | grep -q '^memory' && echo stats-bare-ok || echo stats-bare-FAIL
    tam-browser-command chromium.desktop | grep -qi chromium && echo browser-ok || echo browser-FAIL
    echo "open-version: $(tam-open --version 2>&1 | head -n 1)"
    echo keepme > /tmp/bd04-keep.txt; d=$(tam-settings-preserve bd04 --file /tmp/bd04-keep.txt 2>/tmp/bd04-preserve.err); echo "preserve-out: $d"; test -d "$d" && echo preserve-ok || { echo preserve-FAIL; cat /tmp/bd04-preserve.err; }
    echo stem-done`);
  console.log(`stem commands:\n${stem}`);
  need(!stem.includes("FAIL") && stem.includes("stem-done"), `a tam-stem command failed:\n${stem}`);
  need(stem.includes("prompt-y:0") && stem.includes("prompt-n:1"), "tam-prompt confirm gave the wrong answer");
  need(/^hello$/m.test(stem), "tam-prompt input did not print hello");
  need(/open-version: \d+\.\d+\.\d+/.test(stem), "tam-open did not print its version");
}

async function terminalPrograms({ js, run, shot, screen, typeConsole, until, need }) {
  await run(`mkdir -p /tmp/s && cd /tmp/s && printf 'A line of text.\\n' > a.txt && printf 'name,size\\nlamp,3\\ndesk,7\\n' > s.csv &&
    printf 'local ffi, bit = require("ffi"), require("bit")\\nffi.cdef("int getpid(void);")\\nprint("moon " .. ffi.arch .. " " .. bit.band(6, 3) .. " " .. tostring(ffi.C.getpid() > 0))\\n' > m.lua && chmod -R a+rwX .`);
  // Name, command, text it must show, and the keys that leave it.
  const starts = [
    ["moon", "env -u LUA_CPATH -u LUA_CPATH_5_5 tam-moon m.lua", /moon arm64 2 true/, ""],
    ["edit", "tam-edit a.txt", /A line of text\.[\s\S]*Ctrl\+Q Quit/, "\x11"],
    ["grid", "tam-grid s.csv", /lamp\s*│3/, "q"],
    ["view", "tam-view a.txt", /A line of text\.\s+End of file/, "q"],
    ["knox", "tam-knox", /No Git repositories found/, "q"],
    ["clif", "tam-clif", /Welcome to tam-clif/, "\x11"],
    ["dump", "tam-dump /usr/bin/tam-dump", /7f 45 4c 46|ELF/, "q"],
    ["file", "tam-file", /a\.txt/, "\x11"],
    ["ring", "tam-ring", /--version +print the version/, ""],
    ["ring-access", "tam-ring access nobody", /tam-ring: (?!.*not found)/, ""],
    ["ring-polkit", "timeout 5 tam-ring-polkit", /tam-ring-polkit: /, ""],
    ["open", "tam-open a.txt", /A line of text\.[\s\S]*Ctrl\+Q Quit/, "\x11"],
    ["show-done", "tam-show-done", /Done! Press any key/, "x"],
  ];
  // What the console shows now, without its history.
  const visible = () => js(`(() => { const t = demo.term, b = t.buffer.active; let s = ""; for (let i = 0; i < t.rows; i++) { const l = b.getLine(b.viewportY + i); if (l) s += (l.isWrapped ? "" : "\\n") + l.translateToString(true); } return s; })()`);
  await typeConsole("cd /tmp/s\n");
  // tam and its offline help (BD02). Piped, tam prints pages instead of
  // opening its pager. `tam show tam-clam` finds no page in the pinned
  // corpus, so this uses tam-edit, which resolves.
  const helpStarts = [
    ["tam-help", "tam --help", /Tamlinux help|Usage: tam/],
    ["tam-show", "tam show tam-edit", /Guide >|Showing all text/],
    ["tam-search", "tam search shell", /Matches for 'shell'/],
  ];
  for (const [name, command, expected] of helpStarts) {
    await typeConsole(`clear; ${command} | head -n 30\n`);
    const shown = await until(async () => expected.test(await visible()), 15000);
    need(shown, `${command} showed no page`);
    await new Promise((r) => setTimeout(r, 500));
    await shot(`7-${name}`);
    console.log(`== ${name}\n${(await visible()).trimEnd()}`);
    await typeConsole(`echo left-${name}-$?\n`);
    if (!need(await until(async () => (await screen()).includes(`\nleft-${name}-`), 8000), `${name} did not return to the prompt`)) return false;
  }
  for (const [name, command, expected, quit] of starts) {
    await typeConsole(`clear; ${command}\n`);
    const shown = await until(async () => expected.test(await visible()), 8000);
    need(shown, `tam-${name} did not show what it should`);
    await new Promise((r) => setTimeout(r, 500));
    await shot(`7-${name}`);
    if (!quit) console.log(`== ${name}\n${(await visible()).trimEnd()}`);
    else await js(`demo.term.input(${JSON.stringify(quit)})`);
    await typeConsole(`echo left-${name}-$?\n`);
    if (!need(await until(async () => (await screen()).includes(`\nleft-${name}-`), 8000), `tam-${name} did not return to the prompt`)) return false;
  }
  await typeConsole("cd\n");
  return true;
}

async function windowPrograms({ run, msg, shot, until, need, environment }) {
  for (const name of ["tam-keys", "tam-math"]) {
    await run(`${environment}; setsid ${name} </dev/null >/tmp/${name}.log 2>&1 &`);
    if (!await until(async () => (await msg("windows")).includes(name), 10000)) {
      need(false, `${name} opened no window`);
      await run(`pkill -x ${name}`);
      continue;
    }
    await new Promise((r) => setTimeout(r, 3000));
    await shot(`8-${name}`);
    console.log(`== ${name}\n${await msg("windows")}${await run(`cat /tmp/${name}.log; pkill -x ${name}`)}`);
  }
  // BD04 desktop commands: launch-or-focus opens a terminal in /tmp/s,
  // cmd-terminal-cwd reports that cwd, and focusing tam-last succeeds.
  const before = (await msg("windows")).split("\n").filter((l) => l.startsWith("window")).length;
  const launched = await run(`${environment}; export PATH=/opt/tam-zest:$PATH SHELL=/usr/local/bin/tam-clam; cd /tmp/s; tam-launch-or-focus bd04nonexistent tam-last >/tmp/bd04-launch.log 2>&1 & echo launched:$?; sleep 2; cat /tmp/bd04-launch.log`);
  console.log(`== launch-or-focus launch\n${launched}`);
  if (!need(await until(async () => (await msg("windows")).split("\n").filter((l) => l.startsWith("window")).length > before, 10000), "tam-launch-or-focus opened no terminal")) return;
  if (!need(await until(async () => (await msg("focused")).includes("tam-last"), 10000), "the bd04 terminal did not take focus")) return;
  await shot("8-launch-or-focus");
  const cwd = await run(`${environment}; export PATH=/opt/tam-zest:$PATH; tam-cmd-terminal-cwd; echo rc:$?`);
  console.log(`== cmd-terminal-cwd\n${cwd}`);
  need(cwd.includes("/tmp/s"), "tam-cmd-terminal-cwd did not print the terminal cwd");
  const focus = await run(`${environment}; export PATH=/opt/tam-zest:$PATH; tam-launch-or-focus tam-last true; echo rc:$?; tam-pane msg focused`);
  console.log(`== launch-or-focus\n${focus}`);
  need(/rc:0/.test(focus) && focus.includes("tam-last"), "tam-launch-or-focus did not focus tam-last");
}

// Only send another command when the preceding one returned the console.
export async function restartDesktop(helpers, programs) {
  const { msg, js, screen, typeConsole, until, shot, need } = helpers;
  await msg("dispatch quit");
  const back = need(await until(() => js("demo.desktop === 'off' && document.getElementById('cover').hidden"), 15000),
    "leaving the desktop did not return to the console");
  if (back) await typeConsole("echo back-$?\n");
  const prompt = back && need(await until(async () => (await screen()).includes("\nback-0"), 5000),
    "the prompt did not come back after the desktop");
  if (prompt) await shot("6-back");
  if (programs) await guestPrograms(helpers);
  if (!prompt || (programs && !await terminalPrograms(helpers))) {
    console.log("Skipping remaining console commands and desktop restart without a working prompt");
    return;
  }
  await typeConsole("tam-desktop\n");
  if (!need(await until(() => js("demo.desktop === 'on'"), 20000), "the desktop did not start a second time")) return;
  const f = await js("new Promise((r) => { const c = demo.commits, t = performance.now(); setTimeout(() => r((demo.commits - c) / (performance.now() - t) * 1000), 1500); })");
  console.log("idle frames per second:", f.toFixed(1));
  if (programs) await windowPrograms(helpers);
}
