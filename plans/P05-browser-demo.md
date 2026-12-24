# P05 — Tamlinux in a browser tab

**Status** In progress. Current version 0.4.3. Edge is left to try.

## Goal

A visitor opens a web page and uses the real Tamlinux desktop, with
nothing to install. [unkernel](https://github.com/pithings/unkernel) runs a
Linux kernel compiled to WebAssembly in the page and runs ARM64 programs on
it. [wland](https://github.com/pithings/wland) shows the desktop's window.

## Versions

| Version | Work | Done when |
| --- | --- | --- |
| 0.4.0 — Trial | Build the five pinned components for ARM64 in unkernel's Debian guest. Show the desktop and Chromium in a page served on this computer. | The dock, two terminals, clickable tags and typing work. Chromium opens with its page processes sandboxed. Fred tries it. |
| 0.4.1 — Repeatable build | `make web` fetches pinned sources, builds them and writes a folder ready to serve. | A build from a clean clone passes the check. At 50 Mbit/s the desktop is ready within 60 seconds and needs less than 150 MB before Chromium. |
| 0.4.2 — Ready-made demo | `make web-try` downloads a finished build, checks it and serves it at http://localhost. `make web-pack` makes that file. | A fresh clone runs the demo from a local copy of the file. Damaged and missing files are refused. |
| 0.4.3 — Other computers | Try Firefox, Safari on the M1, and Edge on the Windows laptop. | Each browser is recorded as working, or as unsupported with a plain message on the page. |
| Not assigned — Publish | Put the page on a web host. | Fred decides. |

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
| Chromium | x86_64 desktop, Arch Linux | Works. `make web-check` tests it. |
| Chrome 159.0.8154.113 | Apple M1, 16 GB, macOS 27.2.1 | Works. Fred tried it, 2026-12-23. |
| Safari 27.2 | The same M1 | Works. Fred tried it, 2026-12-23. |
| Firefox 162.0 | x86_64 desktop, Arch Linux | Works in an automated headless check, 2026-12-23. |
| A browser without JSPI | Firefox with it turned off | Not supported. The page names the browsers that work. |
| Edge | Windows laptop | Not tried |

## Dependencies

unkernel 0.3.0 and wland 0.1.0 at pinned builds, Node to run the guest
build, and Debian 13 packages inside the demo image only. Debian does not
become a rootstock.

## Risks

- unkernel is new. Pin its version and keep our page thin.
- unkernel cannot always unpack lz4 disk images. Use zstd. `make web-check`
  reads every file in the image.
- Browsers and desktops keep many Meta shortcuts, so everything needs a
  control to click.
- A kernel crash ends the session. The page says so and offers a restart.

## Decided

- A web demo needs a hosted disk image, and tam-zest is source only. Fred
  made an exception for the browser demo only, on 2026-12-23. Publish the
  exact sources and build steps beside the image.
- On 2026-12-23 Fred chose this demo over WSL and a virtual machine on
  macOS. People `git clone` tam-zest and run a local web server. Someone who
  codes on a Windows or Mac computer should need only `git clone` and `make`
  to get Tamlinux running in a browser. It should not be easier than that.
- The GitLab work waits for Tamlinux 0.10.

## Open points

- Whether to host the page at all, now that people run it from a clone.
  Fred was considering GitLab Pages.
- Where to put the file for `make web-try`. Fred suggests the project's
  Generic Package Registry on GitLab, for people on Windows and macOS too.
  GitLab.com allows 5 GB a file. Downloading from a public project without
  an account worked, including part of a file (2026-12-23). No published
  limit on traffic was found.
- What `git clone` and `make` need on Windows and macOS. Neither system comes
  with Node, and Windows has no make. Without WSL, nothing here has run on
  Windows. macOS lacks sha256sum, and its make is an old version. `make web`
  has run only on Linux.
- The guest has no network. Browsing the web from the demo would need a
  relay server that somebody runs.
