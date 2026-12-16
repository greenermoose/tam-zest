# Key criteria: as easy as possible to try

Fred, 2026-12-16: "I don't want it to be a major hassle just to see what
Tamlinux looks like on your computer."

`tam-zest` is source code, not a download of finished programs. Fred,
2026-12-16: "We are not planning to distribute binaries. We are releasing
source code than can build a native app on Windows and MacOS."

**The only requirement is a C build chain.** Fred, 2026-12-16: "All a user
should need to do is clone our tam-zest repo and then install whatever build
chain is necessary to compile and run C programs." And: "If they already have
a build chain, they should be good to go."

So they clone, run `make` and `make install`, open the app and get the
Tamlinux desktop in a window. Check every design choice against this list.
When ease conflicts with speed, features or elegance, choose ease.

Fred left the numbers open on 2026-12-16: "let's wait and see what we can do."
Each number below is a working target. Measure it, record the result, and
tighten it when we can do better.

1. **Two commands, then open it.** `make` and `make install` do everything
   else, including building the Linux side. No options in the usual case.
2. **Nothing to install but a C build chain:** Git, Make and a C compiler.
   Never ask for QEMU, Python, Lua, a package manager or a container program.
   Someone who already has a build chain installs nothing. `README` shows
   everyone else the shortest way to get one.
3. **A missing build tool is named up front,** with the command that installs
   it. Never fail halfway for something we could have checked.
4. **No technical questions** about accounts, disks, memory, packages or
   graphics, and no Linux knowledge needed.
5. **Little interruption.** Windows: at most one administrator prompt and one
   restart for the Windows hypervisor feature, explained first. macOS: none.
   Otherwise `make install` needs no administrator rights.
6. **Quick.** Working target: 20 minutes from `make` to the desktop at
   50 Mbit/s, with visible progress, and 30 seconds for later starts. Work
   already done is kept, so a second `make` after a failure carries on.
7. **As small as possible.** Count everything fetched and all disk space used.
   Working ceiling: 1.5 GB fetched. Fred wants it much smaller, by examining
   every dependency and dropping bloated ones.
8. **Works on an ordinary computer.** Working target: 8 GB of memory and
   integrated graphics, for building as well as running.
9. **Worth looking at.** The first screen is the real desktop, with a short
   tour, readable text, and a working keyboard and pointer.
10. **Safe.** No change to partitions, boot settings or personal files. No
    folder sharing and no port open to the network by default.
11. **Easy to leave.** Closing the window stops it. `make uninstall` removes
    the app, its image and its data, and says what it leaves behind.
12. **Failures explain themselves** in plain words, with the next thing to
    do. Never a raw error alone.

## The final test

A newcomer with an ordinary Windows or Mac computer, given only the link to
this repository, follows `README`, reaches the desktop and later removes
everything without help.
