# P05 — Tamlinux in a browser tab

**Status** In progress. Current version 0.4.8, not yet tried on Windows.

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
| 0.5.1 — Lua commands | Port tam-moon's `ffi` module to ARM64, in tam-moon. Add the `tam-*` commands. | tam-moon's tests pass on ARM64 and x86-64. The commands that make sense in the demo work. |
| Tamlinux 0.10 — Publish | Put the ready-made build in GitLab's Generic Package Registry. | Fred uploads it. `make try` works from a fresh clone. |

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
distribution's build recipes and source archive. Before publishing, check
whether those links are enough.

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
