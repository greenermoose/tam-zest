# Overview

tam-zest shows the Tamlinux desktop in a web page served from the visitor's
own computer. [The browser demo plan](../plans/P05-browser-demo.md) holds the
decisions and measurements.

## Parts

- **Web server** (`src/web/serve.c`): one C file for Linux, macOS and Windows,
  with no libraries beyond the system's. It listens on 127.0.0.1 only and
  refuses requests for other host names, so that a page elsewhere cannot read
  it by pointing a name here. It sends the isolation headers that shared
  memory needs, and serves parts of files. `serve try` also downloads the
  ready-made build with the system's curl and tar, and checks its SHA-256.
- **Page** (`src/web/index.html`, `demo.js`): starts the kernel, shows its
  console and then the desktop, and reports problems in plain words.
- **Console** (xterm.js): draws the kernel's console, `hvc0`. BusyBox logs the
  user in there, and `/etc/profile.d/zz-tamlinux.sh` (`src/web/console.sh`)
  starts tam-clam. Pinned release, not our code.
- **`tam-desktop`** (`src/web/tam-desktop`): asks the page to make room, runs
  the launcher until the visitor leaves, and gives the console back. The page
  answers through a host command, `demo-page`.
- **Kernel** (unkernel): Linux compiled to WebAssembly. It runs ARM64 programs
  by translating them to WebAssembly. Pinned release, not our code.
- **Window code** (wland): a Wayland compositor in the page. A small relay in
  the guest connects tam-pane to it. Pinned release, not our code.
- **Disk image** (`tamlinux.erofs`): Alpine Linux, Chromium and the
  Tamlinux programs. The page fetches only the parts the guest reads.
- **Launcher** (`src/zest.c`): runs in the guest. It gives the desktop a
  private temporary home and cleans up after it.

## Building

clang and lld compile the Tamlinux programs for ARM64 on the visitor's
computer, against Alpine's headers and libraries (`src/cross`). `make` then
runs unkernel under Node, with no browser, to install Alpine's packages and
write the disk image. That needs a Linux system, but no root access on the
visitor's computer. [building.md](building.md) has the rules.

## Graphics

Mesa draws in software. The guest's graphics driver lacks a feature that
tam-pane needs for the graphics card.

## Limits

Use no Omarchy images, packages or servers. Nothing here becomes a dependency
of an ordinary Tamlinux install.
