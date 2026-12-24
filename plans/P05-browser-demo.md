# P05 — Tamlinux in a browser tab

**Status** In progress. Current version 0.5.4. Next: BD07 and BD08, both waiting for Fred, under Work slices.

## Goal

A visitor opens a web page, sees Linux start in a text console, and starts
the real Tamlinux desktop from there, with nothing to install. [unkernel](https://github.com/pithings/unkernel) runs a
Linux kernel compiled to WebAssembly in the page and runs ARM64 programs on
it. [wland](https://github.com/pithings/wland) shows the desktop's window.

## Versions

| Version | Work | Done when |
| --- | --- | --- |
| 0.4.0 — Trial | Build the five pinned components for ARM64 in unkernel's Debian guest. Show the desktop and Chromium in a page served on this computer. | The dock, two terminals, clickable tags and typing work. Chromium opens with its page processes sandboxed. Fred tries it. |
| 0.4.1 — Repeatable build | `make` fetches pinned sources, builds them and writes a folder ready to serve. | A build from a clean clone passes the check. At 50 Mbit/s the desktop is ready within 60 seconds and needs less than 150 MB before Chromium. |
| 0.4.2 — Ready-made demo | `make try` downloads a finished build, checks it and serves it at http://localhost. `make pack` makes that file. | A fresh clone runs the demo from a local copy of the file. Damaged and missing files are refused. |
| 0.4.3 — Other browsers | Try Firefox, and Safari and Chrome on the M1. | Each browser is recorded as working, or as unsupported with a plain message on the page. |
| 0.4.4 — Browser only | Remove the WSL and Mac app code. `make` builds the browser demo. | `make` and `make check` pass without the removed code. |
| 0.4.5 — Alpine | Build the disk image on unkernel's Alpine image, with wland's relay added. Lock each package by version and checksum, and keep copies. | `make check` passes, with Chromium's page processes sandboxed. Nothing from Debian is left. If the desktop or the sandbox fails, stop and ask Fred. |
| 0.4.6 — Console | Show the kernel's console with a tam-clam prompt. `tam-desktop` starts the desktop, and leaving it returns to the prompt. | The check goes from boot to prompt to desktop and back. At 50 Mbit/s the prompt appears within 10 seconds, and the desktop within the 0.4.1 limits. |
| 0.4.7 — Mac and Windows | A small C web server replaces the Node one, and also downloads and checks the ready-made build. Try the M1, and Edge on the Windows laptop. | `make try` works on both without Node, from a local copy of the file. `make` works on the M1. |
| 0.4.8 — Apple's make | Build on macOS with make 3.81, the one Apple ships. | `make` and `make check` pass on the M1 with `/usr/bin/make`, and on Linux. |
| 0.5.0 — C programs | Build every Tamlinux component written in C. | Each one starts in the demo, or the README says why it cannot. |
| 0.5.1 — Help | Add the `tam` command and its help pages. | They can be read at the prompt without a network. |
| 0.5.2 — Commands | Add the `tam-*` commands. tam-moon's `ffi` module already runs on ARM64 (tam-moon 0.9.0). | The commands that make sense in the demo work. |
| 0.5.3 — Ready-made build | Rehearse `make pack` and `make try` with everything in the image. | Both work from fresh clones, from a local copy of the file. |
| 0.5.4 — Kernel | Add `make kernel`, which compiles unkernel's WebAssembly files too. | The demo passes its check with that kernel. |
| Tamlinux 0.10 — Publish | Put the ready-made build in GitLab's Generic Package Registry. | Fred uploads it. `make try` works from a fresh clone. |

## Work slices

"Do the next work slice for tam-zest" means: do the first slice here whose
Status is `todo`, whose Who is `agent`, and whose Needs are all `done`. One
prompt is one slice. Read "Facts for these slices" below it first. Fred's rules
for the demo are under Decided.

### BD01 — The C programs (0.5.0)

- **Status:** done 2026-12-24, 0.5.0 ([record](../work/W29-c-programs))
- **Who:** agent
- **Needs:** none
- **Work:** Add tam-moon, tam-edit, tam-grid, tam-view, tam-knox, tam-keys,
  tam-clif, tam-dump, tam-file, tam-ring and tam-math to `pins.mk`, `repos` in
  `Makefile` and `src/demo.mk`. Install them with their own `make install` into
  a folder that `guest-pack.sh` copies into the image. Leave the desktop's
  programs in `/opt/tam-zest`, because three are built specially for the demo.
  Add a check that starts every program.
- **README:** Add a section on what is in the demo and what cannot work there.
  tam-hide locks the screen through PAM, and the demo has no login, so leave it
  out. tam-clif starts, but there is no network for mail. tam-ring starts, but
  there is no system service for it to ask. Confirm the last two by trying.
- **Checks:** `make check` runs each program with `--version`. It also opens
  each one, terminal programs at the console prompt and window programs on the
  desktop, and saves a picture. Look at the pictures. tam-moon loads `ffi` and
  `bit` with no variables set. `make` and `make check` pass with make 3.81.
- **Done when:** Each program starts in the demo, or README says why it cannot.
  At 50 Mbit/s the desktop is still ready within 60 seconds and 150 MB.

### BD02 — The tam command and its help pages (0.5.1)

- **Status:** done 2026-12-24, 0.5.1 ([record](../work/W30-tam-command))
- **Who:** agent
- **Needs:** BD01
- **Work:** Add tam-bud and tam-alot. tam-bud's install puts tam-alot's help
  pages together when `TAM_ALOT_SRC` names that checkout. Leave out what
  installs or updates Tamlinux: `tam-upgrade` and `lib/tamlinux/grow`.
- **Checks:** At the console prompt, `tam`, `tam show tam-edit` and one search
  show pages. `make check` tests them. `make` passes with make 3.81;
  tam-bud's Makefile also uses `private`. (The pinned corpus has no
  `tam-clam` page, so the check shows `tam-edit` instead.)
- **Done when:** Someone at the prompt can read the help without a network, and
  the limits in BD01 still hold. Record how much the image grew.

### BD03 — tam-stem's Lua commands on ARM64 (in tam-stem and libtam)

- **Status:** done 2026-12-24, libtam 0.35.1 `f51ee68` and tam-stem 0.3.17
  `2c80027` ([P06](P06-bd03-arm64-lua.md), [record](../work/W31-arm64-lua))
- **Who:** agent
- **Needs:** BD01
- **Work:** The review in P06 found the main fix is in libtam, not only
  tam-stem: `tam.posix` carried the x86-64 `struct stat` and open flags, so
  most tam-stem Lua read files wrongly on ARM64. libtam 0.35.1 chooses the
  typedefs, `struct stat`, `O_DIRECTORY` and `O_NOFOLLOW` by `ffi.arch`
  (`x64` unchanged, `arm64` added). tam-stem 0.3.17 does the same for
  `tam-browser-command`'s own `tbc_stat`, takes both flags from `tam.posix`
  in `browser_policy.lua`, `pam-transaction.lua` and `native_recovery.lua`,
  and replaces the bare `0x20000` in `defaults/convert.lua`. Every other
  `ffi.cdef` file was re-read: none declares `struct stat` itself.
- **Checks:** `make test` passes in libtam and tam-stem on x86-64, and
  `make check-man` in libtam. In the ARM64 guest, the new libtam test passes
  (and fails with the old `posix.lua`); `tam-browser-command` resolves a test
  entry, `native_recovery.read` refuses a link, `convert.lua plan` refuses a
  symlinked lock, and `browser_policy.lua --check` and `pam-transaction.lua`
  start with their own messages. No x86-64 flag value is left in tam-stem's
  Lua files. See [W31](../work/W31-arm64-lua).
- **Done when:** The fixes are on `dev` in libtam and tam-stem (above).

### BD04 — The commands that make sense in the demo (0.5.2)

- **Status:** done 2026-12-24, 0.5.2 ([record](../work/W32-tam-stem-commands))
- **Who:** agent
- **Needs:** BD01, BD03
- **Work:** Go through every command in tam-stem's `src/commands`. Keep one if
  it can do its work with no network, no sound, battery, Bluetooth or other
  hardware, no package manager, no login manager and no system services. Many
  are bash scripts, so check which other programs each needs. Compile the kept
  C ones; tam-open needs Alpine's `file-dev`. Add the kept ones to the image.
- **README:** Name the kinds of command that are left out, and why.
- **Checks:** `make check` starts each kept command. Try each by hand once in
  the demo and list the result in the work record.
- **Done when:** Every command is either in the demo and works, or falls under
  a reason in README.

### BD05 — Rehearse the ready-made build (0.5.3)

- **Status:** done 2026-12-24, 0.5.3 ([record](../work/W33-ready-made-rehearsal))
- **Who:** agent
- **Needs:** BD02, BD04
- **Work:** From a fresh clone, run `make`, `make check` and `make pack`. In a
  second fresh clone, without Node in PATH, run `make try` from a local copy of
  that file. Do both on the M1 too if it answers. Collect what the GPL asks
  for: the sources of unkernel, Linux and BusyBox, and links to Alpine's
  recipes and source archive. Write down whether links are enough. Publish
  nothing.
- **Checks:** The whole browser check passes on the page that `make try`
  serves.
- **Done when:** README has the measured size and times, and "Source for the
  ready-made build" below says exactly what to publish.

### BD06 — Compile the kernel too (0.5.4)

- **Status:** done 2026-12-24, 0.5.4 ([record](../work/W35-kernel-built))
- **Who:** agent
- **Needs:** BD05
- **Work:** `make kernel` is in `src/web/web.mk`: Linux only, never part
  of `make`. It clones the pinned release, fetches Zig 0.16.0 with its
  hash checked, runs upstream's steps up to the bundle (zig build, the
  up and SMP kernels, the data disk, the base initramfs, the bundle)
  and puts the built `unkernel.wasm` in place of the downloaded one.
  It skips upstream's distro images and guest Vulkan, which the demo
  does not use. `/usr/lib/llvm22/bin` goes first in PATH for this
  build, because the pinned kernel does not compile with clang 23
  (see W34). Fred approved installing clang22/lld22/llvm22.
- **Checks:** `make check` passes with the built kernel (console,
  desktop, Chromium and both terminals in its screenshots). Plain
  `make` passes too. See [W35](../work/W35-kernel-built).
- **Done when:** README explains the command, with measured time and space.

### BD07 — Windows

- **Status:** todo
- **Who:** Fred + agent
- **Needs:** Fred turns on the Windows laptop and says how to reach it
- **Work:** Compile and run `src/web/serve.c` there and open the demo in Edge.
  Find the `winget` command for a C compiler, and test it before README names
  it.
- **Done when:** `serve try` works from a local copy of the ready-made file,
  and Fred has used the demo in Edge.

### BD08 — Publish

- **Status:** todo
- **Who:** Fred + agent
- **Needs:** BD05, Tamlinux 0.10
- **Work:** Write a short upload script for Fred. He uploads the file to
  GitLab's Generic Package Registry. Then fill in `ready` and `ready_sha256`.
- **Done when:** `make try` works from a fresh clone.

## Facts for these slices

Measured on 2026-12-24, on the Linux computer bosgame and with the image of
0.4.7. The programs were compiled with `src/cross/cc` against the demo's Alpine
files, and each printed its version in the ARM64 guest.

- **Commits.** Take them from `components.lock` in the `tamlinux` repository.
  tam-moon is the exception: its lock commit has no ARM64 `ffi`. Use `45d9dc6`
  (0.9.0) on its `dev`, and say so in `pins.mk`. All 21 commits can be fetched
  from GitHub.
- **Compiling.** All eleven programs of BD01 took 8 seconds together and needed
  no new Alpine package. This is the command, with the variables that
  `src/demo.mk` exports:

      make -s -C build/src/NAME CC="$(cross) -w" AR=llvm-ar PREFIX=/usr \
        DESTDIR=/folder install

- **Help pages.** The same with `TAM_ALOT_SRC=/path/to/tam-alot` built tam-bud
  in 13 seconds, with 2,313 pages. Everything together was 36 MB before
  compression. The pages belong in `/usr/share/doc/tamlinux/knowledge`. In the
  trial they were in the wrong place, so `tam show` did not find them.
- **tam-moon** loaded `ffi.so` with `LUA_CPATH` set, because the trial's files
  were in a temporary folder. Whether it finds `/usr/lib/lua/5.5` by itself is
  not known.
- **`lua`.** The guest has no command of that name, and some scripts start with
  `#!/usr/bin/env lua`.
- **Flags on ARM64.** `O_DIRECTORY` is 0x4000 and `O_NOFOLLOW` is 0x8000. The
  x86-64 value of `O_DIRECTORY`, 0x10000, means `O_DIRECT` there. `char` has no
  sign. Alpine's headers in `build/web/sysroot` have the layout of `struct
  stat`.
- **BD03 outcome (2026-12-24).** libtam 0.35.1 `f51ee68` and tam-stem 0.3.17
  `2c80027` fix `struct stat` and the open flags on ARM64; the guest check in
  [W31](../work/W31-arm64-lua) passes with them and fails with the old
  `posix.lua`. Facts for BD04: `pins.mk` takes its commits from
  `components.lock`, whose libtam is older than this fix, so BD04 must pin
  libtam 0.35.1 and say why, as it does for tam-moon. The image does not hold
  libtam's Lua modules yet; tam-stem looks for them in
  `/usr/share/tamlinux/lua`, so `src/demo.mk` must also run libtam's
  `install-lua`. `tam.re` needs the PCRE2 library (`libpcre2-8.so`), which
  the bare guest does not have; check that the image does. The guest's
  BusyBox `stat -c '%s %f %u %g %Y'` works, so the libtam test runs there as
  root (stub `tam.re` only to load the test file; the stat test itself does
  not call it).
- **BD04 outcome (2026-12-24).** Of 174 entries in tam-stem 2c80027's
  `src/commands` (173 with Makefiles), 17 are in the demo: tam-open
  (native; `file-dev` joined `build_packages` and `build.lock`, its
  runtime `libmagic` was already in `image.lock`), `tam-browser-command`
  and `tam-settings-preserve` (Lua; demo.mk links `/usr/bin/lua` to
  tam-moon and runs libtam's `install-lua`), and 14 bash scripts
  (tam-cmd-present, tam-cmd-terminal-cwd, tam-default-editor,
  tam-font-current, tam-font-list, tam-hook, tam-launch-or-focus,
  tam-prompt, tam-show-done, tam-show-logo, tam-system-stats,
  tam-toggle, tam-toggle-enabled, tam-toggle-idle). The rest fall
  under README's named kinds. Near misses: tam-default-browser and
  tam-default-terminal end by sending a notification, and
  tam-file-select needs the XDG portal. `guest-pack.sh` lists the
  demo's tam-clam in `/etc/shells` for tam-cmd-terminal-cwd. Pins:
  tam-stem `2c80027` and libtam `f51ee68`, both newer than
  `components.lock` (see pins.mk). Checks pass in the guest,
  including tam-launch-or-focus opening a terminal in /tmp/s and
  tam-cmd-terminal-cwd reporting it; make 3.81 passes; the M1 did not
  answer, so BD04 is untried there (see W32).
- **BD05 outcome (2026-12-24).** The ready-made file `tamlinux-web.tar` is
  411,740,160 bytes (Linux pack at 594fb6f, SHA-256 4b7cacea...52e24; the M1
  pack of the same site is 411,730,944 bytes under BSD tar). Fresh-clone
  rehearsal on Linux (make 264 s, check passed) and on the M1 (make 3.81:
  no-Node try fetch, browser check passed, pack passed; a full M1 rebuild
  was not repeated — lld/lua/pkg-config absent, proven at W28/W30). At
  50 Mbit/s on the try page: prompt 4.4 s, desktop 21.8 s after 113.0 MB.
  Two fixes along the way: `SOURCES.txt` now names the Linux 7.3 and
  BusyBox 1.37.0 sources and Alpine's distfiles archive (e1213d7), and pack
  uses a sorted `find` list with `tar --no-recursion -T -` because BSD tar
  has no `--sort=name` (594fb6f). See W33 for the GPL links assessment.
- **BD06 outcome (2026-12-24).** `make kernel` builds the bundle with
  clang 22 (Fred approved `pkexec pacman -S clang22 lld22 llvm22`) and
  `make check` passes with it (W35). Two changes from the first recipe:
  it runs upstream's steps only up to the bundle, skipping the distro
  images and guest Vulkan; and when Alpine has deleted the pinned
  busybox-static apk (r32 is gone; r35 is current), it fetches the
  current one from the same Alpine release and re-pins it in the
  cloned tree. Resumed figures: 307 s to finish compiling, 91 s to
  bundle, 5.1 GB for `build/kernel-src`, on top of about 20 minutes
  from the failed clang 23 attempt (W34).
- **Where to build.** Copy the checkout to `/tmp`. A build takes 3 to 4 minutes
  and 4 GB, and a second one much less. On bosgame, spare Alpine's servers
  first:

      mkdir -p build/web/apk
      cp -a /data/distro/alpine-arm64/v3.24/* build/web/apk/

Copy new packages back there after `make lock`. clang and lld are installed on
bosgame. Other computers may lack them.

### make 3.81 on Linux

macOS has make 3.81, and Fred wants it to be enough. To test without a Mac,
compile it in a temporary folder. The two edits are for today's glibc only.

    curl -LO https://ftp.gnu.org/gnu/make/make-3.81.tar.gz
    tar xzf make-3.81.tar.gz && cd make-3.81
    sed -i 's/_GNU_GLOB_INTERFACE_VERSION == GLOB_INTERFACE_VERSION/_GNU_GLOB_INTERFACE_VERSION >= GLOB_INTERFACE_VERSION/' \
      configure glob/glob.c glob/fnmatch.c
    sed -i 's/^\( *\)gl->gl_stat = .*/&\n\1gl->gl_lstat = lstat;/' dir.c
    CFLAGS='-O2 -std=gnu89 -w' ./configure && make

Put the folder first in PATH and run `make` and `make check`.


## Measured at 0.4.1

On an x86_64 desktop, in Chromium, with four guest processors:

| | |
| --- | --- |
| Page open to usable desktop, served locally | 4 s |
| The same at a simulated 50 Mbit/s | 20 s |
| Data sent before the desktop is usable | 104 MB |
| Go > Chromium to its first page | 11 s |
| Data sent in total after opening Chromium | 261 MB |
| Frames drawn while idle | none |

## Browsers

| Browser | Computer | Result |
| --- | --- | --- |
| Chromium | x86_64 desktop, Arch Linux | Works. `make check` tests it. |
| Chrome 159.0.8154.113 | Apple M1, 16 GB, macOS 27.2.1 | Works. Fred tried it, 2026-12-23. |
| Safari 27.2 | The same M1 | Works. Fred tried it, 2026-12-23. |
| Firefox 162.0 | x86_64 desktop, Arch Linux | Works in an automated headless check, 2026-12-23. |
| A browser without JSPI | Firefox with it turned off | Not supported. The page names the browsers that work. |
| Edge | Windows laptop | Not tried |

## Dependencies

unkernel 0.3.0 and wland 0.1.0 at pinned builds, Node to run the guest
build, and Alpine 3.24 packages, each locked by version and checksum. Alpine is
also one of Tamlinux's rootstocks, on x86-64.

## Risks

- unkernel is new. Pin its version and keep our page thin.
- unkernel cannot always unpack lz4 disk images. Use zstd. `make check`
  reads every file in the image.
- Browsers and desktops keep many Meta shortcuts, so everything needs a
  control to click.
- A kernel crash ends the session. The page says so and offers a restart.

## The console and the desktop

The kernel has a real text console, `hvc0`, but no virtual terminals such as
`/dev/tty1`, and the guest has no login manager. The installed `tam-desktop`
needs both. The demo therefore has its own small `tam-desktop`, and the README
says so.

## Source for the ready-made build

The build includes programs under the GPL, so we must offer their source too.
Put the sources of unkernel, Linux and BusyBox beside the file, and link the
distribution's build recipes and source archive. BD05 (W33) checked every
link and wrote the assessment down; README's "Source for the ready-made
build" now names the exact items to publish in BD08: the unkernel source at
v0.3.0-261211-8c60aa6 (with kernel/patches/linux), the Linux 7.3 tarball from
kernel.org, the BusyBox 1.37.0 tarball from busybox.net, and Alpine's aports
recipes and distfiles archive by link. Links are enough for Alpine; for the
kernel they are not, because Linux needs unkernel's patches.

## Decided

- On 2026-12-23 Fred chose this demo over WSL and a virtual machine on
  macOS. People `git clone` tam-zest and run a local web server. Someone who
  codes on a Windows or Mac computer should need only `git clone` and `make`
  to get Tamlinux running in a browser. It should not be easier than that.
- tam-zest is source only. On 2026-12-23 Fred made an exception for the
  browser demo's disk image. On 2026-12-24 he said that it covers the
  WebAssembly files too. Publish the exact sources and build steps beside
  them.
- On 2026-12-24 Fred chose unkernel's ready-made Alpine image over Debian.
- On 2026-12-24 Fred kept the demo's GitLab work on hold until Tamlinux 0.10.
  The file goes in the project's Generic Package Registry.
- On 2026-12-24 Fred included the ARM64 port of tam-moon's `ffi` module.
- On 2026-12-24 Fred chose a small C program of our own as the web server, so
  that `make try` needs no Node. The demo is for developers, who have a C
  compiler. README will explain how to install one.
- On 2026-12-24 Fred chose to compile with clang and lld on the visitor's
  computer, not inside the guest. `make try` needs neither.

## Open points

- What `git clone` and `make` need on Windows. It comes with neither Node nor
  make.
- unkernel 0.3.0 sometimes stalls when a guest program writes more than its
  buffers hold. On an M1 it was 1 time in 12, on the Linux computer never. The
  build reads such output in small pieces. Nobody has told the project yet.
- GitLab.com allows 5 GB a file. Downloading from a public project without an
  account worked, including part of a file (2026-12-23). No published limit on
  traffic was found.
- The guest has no network. Browsing the web from the demo would need a
  relay server that somebody runs.
