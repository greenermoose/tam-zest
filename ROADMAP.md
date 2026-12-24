# tam-zest roadmap

`tam-zest` lets people try Tamlinux in a web browser, served from their own
computer: "Get a zest for Tamlinux". Version 0.4.4 removed the earlier WSL
and Mac app code.

- **Current version:** `0.5.4` (branch `dev`)
- **Progress:** The page starts with the kernel's text console, and the desktop
  and Chromium start from there, on Alpine Linux. It builds and runs
  on Linux and macOS, with Tamlinux's C
  programs and the `tam` command with its offline help pages. BD03 is done
  (libtam 0.35.1, tam-stem 0.3.17 on ARM64), and BD04: the tam-stem
  commands that make sense in the demo. BD05 rehearsed the ready-made
  build from fresh clones on Linux and the M1. BD06 is done at 0.5.4:
  `make kernel` compiles the kernel too (with clang 22) and the demo
  passes its check with the built kernel; see W35. No agent slice is
  ready next: BD07 waits for the Windows laptop, BD08 for Tamlinux 0.10.
- **Versioning:** Minor versions follow the phases. Patch versions mark
  milestones and fixes within a phase.

## Phase summary

| Phase | Versions | Goal | Plan | Status |
| --- | --- | --- | --- | --- |
| **PH01** | 0.1.x | Tamlinux starts by itself in a small virtual machine | [P01-guest-image.md](plans/P01-guest-image.md) | Ended 2026-12-23 |
| **PH02** | 0.2.x | Try Tamlinux on Windows through WSL | [P02-windows-app.md](plans/P02-windows-app.md) | Feasibility accepted for Tamlinux 0.8.6; retested at 0.3.5. Ended 2026-12-23 |
| **PH03** | 0.3.x | A newcomer tries Tamlinux on a Mac | [P03-mac-app.md](plans/P03-mac-app.md) | Done for Tamlinux 0.8.7 (0.3.4). Ended 2026-12-23 |
| **PH04** | 0.4.x | Try Tamlinux in a browser tab, starting from a text console | [P05-browser-demo.md](plans/P05-browser-demo.md) | In progress |
| **PH05** | 0.5.x | All of Tamlinux in the browser demo | [P05-browser-demo.md](plans/P05-browser-demo.md) | In progress |

## Decided

By Fred on 2026-12-24:

- Build the demo's disk image on unkernel's ready-made Alpine image, not
  Debian.
- The page starts with the kernel's text console. From there people start the
  desktop.
- The ready-made build holds WebAssembly files as well as the disk image. It
  goes in GitLab's Generic Package Registry, in Tamlinux 0.10.
- Bring all of Tamlinux to the demo, including the ARM64 work this needs in
  tam-moon.

By Fred on 2026-12-23:

- We will not use WSL or a virtual machine on macOS. People `git clone`
  tam-zest and run a local web server.
- "We do not want to make it too easy for people to try Tamlinux." Someone
  who codes on a Windows or Mac computer should be able to get Tamlinux
  running in a browser with `git clone` and `make`.
- Tamlinux is installed from source only. The ready-made build of this demo is
  the one exception.
- The demo's GitLab work waits for Tamlinux 0.10.

By Fred on 2026-12-16:

- The repository is `tam-zest` and the phrase is "Get a zest for Tamlinux".
- Shrink the image by examining dependencies closely and dropping bloated
  ones. Keep Chromium.

## Phases and milestones

### Phase PH01: Guest image (0.1.x) — [P01-guest-image.md](plans/P01-guest-image.md)

| Version | Milestone | Status |
| --- | --- | --- |
| **0.1.0** | Slice 1: the Tamlinux desktop seen in a plain virtual machine on Linux | Done |
| **0.1.1** | Slice 2: every package in the image justified, replaced or dropped | Done |
| **Deferred** | Slice 3 — Original x86_64 image recipe | ARM64 work moved to PH03 slice 9 |

### Phase PH02: Windows trial inside WSL (0.2.x) — [P02-windows-app.md](plans/P02-windows-app.md)

| Version | Milestone | Status |
| --- | --- | --- |
| **0.2.0** | Slice 4: build and launch inside WSL, with preliminary Linux checks | Done on Linux |
| **0.2.1** | Slice 5: trial on Fred's Windows 11 laptop | Feasibility accepted; retested at 0.3.5 |
| **0.2.2** | Original Windows newcomer trial | Removed from Bear Swamp requirements on 2026-12-20 |

### Phase PH03: Mac app (0.3.x) — [P03-mac-app.md](plans/P03-mac-app.md)

| Version | Milestone | Status |
| --- | --- | --- |
| **0.3.0** | Slice 7 — Open a stock ARM64 Linux guest in a locally built Mac window without a developer account | Done (2026-12-17, M1) |
| **0.3.1** | Slice 8 — Use the Tamlinux desktop, dock, terminal and Chromium on Apple silicon | Done (2026-12-17, M1) |
| **0.3.2** | Slice 9 — Build the guest automatically and reach the desktop unattended | Done (2026-12-18, M1) |
| **0.3.3** | Slice 10 — Fred verifies the Mac experience, resource use and removal | Done (2026-12-18, M1) |
| **0.3.4** | Slice 11 — Mac walkthrough fixes and M1 acceptance; external newcomer trial and remaining misses carried to Tamlinux 0.8.9 | Done (2026-12-19, M1; with carries) |
| **0.3.5** | Windows build timer, prerequisite diagnostics and safe removal fixes | Linux regression passed. Existing WSLg trial completed with limits (P02). |

### Phase PH04: Browser demo (0.4.x) — [P05-browser-demo.md](plans/P05-browser-demo.md)

| Version | Milestone | Status |
| --- | --- | --- |
| **0.4.0** | Trial: the desktop and Chromium in a page served on this computer | Done (2026-12-23) |
| **0.4.1** | `make web` builds the page and its disk image from pinned sources | Done (2026-12-23) |
| **0.4.2** | `make web-try` runs a ready-made build without compiling | Done (2026-12-23), nothing published |
| **0.4.3** | Firefox, and Safari and Chrome on the M1 | Done (2026-12-23) |
| **0.4.4** | Remove the WSL and Mac app code | Done (2026-12-24) |
| **0.4.5** | Build the disk image on Alpine instead of Debian | Done (2026-12-24) |
| **0.4.6** | Start with a text console, and the desktop from there | Done (2026-12-24) |
| **0.4.7** | A C web server, so `make try` needs no Node. Try it on macOS and Windows | Done on Linux and macOS (2026-12-24). Windows not tried |
| **0.4.8** | Build on macOS with the make that Apple ships | Done (2026-12-24) |

### Phase PH05: All of Tamlinux (0.5.x) — [P05-browser-demo.md](plans/P05-browser-demo.md)

| Version | Milestone | Status |
| --- | --- | --- |
| **0.5.0** | The programs written in C (BD01) | Done (2026-12-24) |
| **0.5.1** | The `tam` command and its help pages (BD02) | Done (2026-12-24) |
| **0.5.2** | The commands that make sense in the demo (BD03, BD04) | Done (2026-12-24) |
| **0.5.3** | Rehearse the ready-made build (BD05) | Done (2026-12-24) |
| **0.5.4** | `make kernel` compiles the kernel too (BD06) | Done (2026-12-24) |
| Tamlinux 0.10 | Publish the ready-made build on GitLab | Waits for 0.10 |

### Supporting plan — [P04, full ARM64 support](plans/P04-arm64.md)

Planned separately on 2026-12-17. Audit every locked component (A1),
build and test them (A2), verify Grow and rootstock selection (A3),
then verify a complete source installation (A4). No version assigned.
Phase PH05 does the part that the browser demo needs.

## How a milestone is done

Its slice's checks pass, Fred tries it where the plan says so, and `VERSION`,
the phase plan and this file change together.
