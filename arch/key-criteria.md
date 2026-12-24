# Key criteria: as easy as possible to try

Fred replaced this goal on 2026-12-23: "We do not want to make it too easy
for people to try Tamlinux." People need `git clone`, `make` and a web
browser ([plan](../plans/P05-browser-demo.md)). The WSL and Mac app parts
below no longer apply.

Fred, 2026-12-16: "I don't want it to be a major hassle just to see what
Tamlinux looks like on your computer."

Fred decided on 2026-12-16 that Windows users install WSL before cloning.
They build and run the demo inside WSL. Mac users build a native Mac app.
Both start from source and should reach the desktop in a window.

When ease conflicts with speed, features or elegance, choose ease.

Fred left the numbers open on 2026-12-16: "let's wait and see what we can do."
Each number below is a working target. Measure it, record the result, and
tighten it when we can do better.

1. **Two commands, then open it.** `make` and `make install` do everything
   else, including building the Linux side. No options in the usual case.
2. **Minimal tools.** Fred allowed a one-time package setup for the WSL prototype on 2026-12-16. The longer-term goal follows. After WSL setup on Windows, the only tools users
   should need are Git, Make and a C compiler. Document the shortest
   setup. Never ask users to install QEMU, Python, Lua or a container tool.
3. **A missing build tool is named up front,** with the command that installs
   it. Never fail halfway for something we could have checked.
4. **No technical questions from the demo** about disks, memory, packages
   or graphics. Explain WSL's first-run account setup in advance.
5. **Little interruption.** Count WSL setup prompts and restarts separately.
   Aim for at most one administrator prompt and one restart on Windows.
   Neither platform should require administrator rights for `make install`.
6. **Quick.** Working target: 20 minutes from `make` to the desktop at
   50 Mbit/s, with visible progress, and 30 seconds for later starts. Work
   already done is kept, so a second `make` after a failure carries on.
7. **As small as possible.** Count everything fetched and all disk space used.
   Working ceiling: 1.5 GB fetched. Fred wants it much smaller, by examining
   every dependency and dropping bloated ones.
8. **Works on an ordinary computer.** Working target: 8 GB of memory and
   integrated graphics, for building as well as running.
9. **Worth looking at.** The first screen is the real desktop, with a short
   tour, readable text, and a working keyboard and pointer. Keep Chromium
   so people can try real work. Check that they can launch it from the
   desktop, open a page, type in a form and switch back to the terminal.
10. **Safe.** No change to partitions, boot settings or personal files. No
    additional folder sharing or network listeners by default.
11. **Easy to leave.** Closing the window stops the demo. `make uninstall`
    removes its files and reports leftovers. WSL and its distribution stay.
12. **Failures explain themselves** in plain words, with the next thing to
    do. Never a raw error alone.

## Newcomer testing

A newcomer with an ordinary Mac computer, given only the link to
this repository, follows `README`, reaches the desktop and later removes
the demo without help.

Bear Swamp uses the [existing WSLg trial](../plans/P02-windows-app.md#acceptance)
for Windows. The twelve targets guide evaluation. Fresh Windows setup
and unaided Windows newcomer testing are outside the release requirements.
