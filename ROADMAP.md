# tam-zest roadmap

`tam-zest` is source code for trying Tamlinux in a web browser, served from
your own computer: "Get a zest for Tamlinux". The WSL trial and the Mac app
are earlier work.

- **Current version:** `0.4.3` (branch `dev`)
- **Progress:** Windows feasibility accepted on 2026-12-17. The first
  native Mac window passed all slice 7 checks on the M1. Fred accepted
  the manual ARM64 Tamlinux desktop in slice 8. The automatic Mac guest
  recipe passed slice 9 on 2026-12-18. Fred completed the Mac experience
  review in [P03 slice 10](plans/P03-mac-app.md) and walkthrough fixes
  the same day, and closed slice 11 (`0.3.4`) on 2026-12-19 for
  Tamlinux 0.8.7 with remaining items now carried to Tamlinux 0.8.11.
  Version 0.3.5 passed the existing WSLg retest with limitations.
  Version 0.4.1 builds the desktop and Chromium for a browser tab with
  `make web` ([src/web](src/web/README.md)).
- **Versioning:** Minor versions follow the phases. Patch versions mark
  milestones and fixes within a phase.

## Phase summary

| Phase | Versions | Goal | Plan | Status |
| --- | --- | --- | --- | --- |
| **PH01** | 0.1.x | Tamlinux starts by itself in a small virtual machine | [P01-guest-image.md](plans/P01-guest-image.md) | Deferred |
| **PH02** | 0.2.x | Try Tamlinux on Windows through WSL | [P02-windows-app.md](plans/P02-windows-app.md) | Feasibility accepted for Tamlinux 0.8.6; retested at 0.3.5. Ended 2026-12-23 |
| **PH03** | 0.3.x | A newcomer tries Tamlinux on a Mac | [P03-mac-app.md](plans/P03-mac-app.md) | Done for Tamlinux 0.8.7 (0.3.4). Ended 2026-12-23 |
| **PH04** | 0.4.x | Try Tamlinux in a browser tab, with nothing to install | [P05-browser-demo.md](plans/P05-browser-demo.md) | In progress |

## Decided

By Fred on 2026-12-23. This replaces the WSL and Mac app decisions below:

- We will not use WSL or a virtual machine on macOS. People `git clone`
  tam-zest and run a local web server
  ([browser demo](plans/P05-browser-demo.md)).
- "We do not want to make it too easy for people to try Tamlinux." Someone
  who codes on a Windows or Mac computer should be able to get Tamlinux
  running in a browser with `git clone` and `make`.
- The demo's GitLab work waits for Tamlinux 0.10.

By Fred on 2026-12-16:

- Ease of trying Tamlinux comes first
  ([key criteria](arch/key-criteria.md)).
- Windows users install WSL before cloning. macOS gets a native app. Tamlinux
  is a source-code-only-installs project: no binaries, no disk images, and
  nothing in the Apple or Microsoft stores. On 2026-12-23 Fred made one
  exception: a ready-made disk image for the browser demo.
- Use a C build chain inside WSL or on macOS. After setup, clone the
  source and run `make` and `make install` in that environment
  ([building.md](arch/building.md)).
- The source must compile and run on a wide variety of computers and
  rootstocks ([portable source](arch/building.md#portable-source)). GitLab
  will distribute it; until the planned move in Tamlinux 0.10 it is on GitHub.
- Windows comes first. Tamlinux 0.8.6 does not wait for the Mac app.
- The repository is `tam-zest` and the phrase is "Get a zest for Tamlinux".
- Size and speed numbers stay open until we see what is possible. Shrink the
  image by examining dependencies closely and dropping bloated ones.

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
| **0.4.3** | Firefox, Safari on the M1 and Edge on the Windows laptop | Started: Firefox works, and Safari and Chrome work on the M1. Edge is left |
| Not assigned | `git clone` and `make` work on Windows without WSL, and on macOS | Not started |

### Supporting plan — [P04, full ARM64 support](plans/P04-arm64.md)

Planned separately on 2026-12-17. Audit every locked component (A1),
build and test them (A2), verify Grow and rootstock selection (A3),
then verify a complete source installation (A4). No version assigned.
The Mac demo can proceed independently.

## How a milestone is done

Its slice's checks pass, Fred tries it where the plan says so, and `VERSION`,
the phase plan and this file change together.
