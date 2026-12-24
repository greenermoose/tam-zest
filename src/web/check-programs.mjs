// The programs beside the desktop's own (see src/demo.mk). check.mjs gives its
// helpers. Every program must print its version and then show itself.
export async function terminalPrograms({ js, run, shot, screen, typeConsole, until, need }) {
  // tam's helpers (tam-man and the like) open pages through tam; they are not
  // version-printing programs, so the loop skips them and tam itself is next.
  const versions = await run(`for p in /usr/bin/tam-*; do case $p in */tam-man|*/tam-info|*/tam-tldr|*/tam-archwiki) continue;; esac; if o=$(timeout 5 $p --version 2>&1); then echo "ok $o" | head -n 1; else echo "FAIL $p $o"; fi; done`);
  console.log(versions);
  need(versions.split("\n").filter((l) => l.startsWith("ok ")).length === 12 && !versions.includes("FAIL"), "not every program printed its version");
  const tamVersion = await run(`tam --version 2>&1 | head -n 1`);
  console.log(`tam version: ${tamVersion.trim()}`);
  need(/^tam (command )?\d/.test(tamVersion.trim()), "tam did not print its version");
  const helpers = await run(`for p in tam-man tam-info tam-tldr tam-archwiki; do command -v $p || echo "MISSING $p"; done`);
  need(!helpers.includes("MISSING"), `tam helpers missing: ${helpers.trim()}`);
  const installer = await run(`test -e /usr/bin/tam-upgrade && echo PRESENT; test -e /usr/lib/tamlinux/grow && echo PRESENT; echo done`);
  need(!installer.includes("PRESENT"), "installer files are in the image");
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
    need(await until(async () => (await screen()).includes(`\nleft-${name}-`), 8000), `${name} did not return to the prompt`);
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
    need(await until(async () => (await screen()).includes(`\nleft-${name}-`), 8000), `tam-${name} did not return to the prompt`);
  }
  await typeConsole("cd\n");
}

export async function windowPrograms({ run, msg, shot, until, need, environment }) {
  for (const name of ["tam-keys", "tam-math"]) {
    await run(`${environment}; setsid ${name} </dev/null >/tmp/${name}.log 2>&1 &`);
    need(await until(async () => (await msg("windows")).includes(name), 10000), `${name} opened no window`);
    await new Promise((r) => setTimeout(r, 3000));
    await shot(`8-${name}`);
    console.log(`== ${name}\n${await msg("windows")}${await run(`cat /tmp/${name}.log; pkill -x ${name}`)}`);
  }
}
