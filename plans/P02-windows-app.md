# P02 — Try Tamlinux inside WSL

- **Phase:** PH02
- **Ended:** 2026-12-23. Fred chose the [browser demo](P05-browser-demo.md) instead of WSL.
- **Status:** Existing Windows 11 WSLg retest completed on 2026-12-20.
- **Versions:** Feasibility at 0.2.x, retest at 0.3.5 for Tamlinux 0.8.9.

## Goal

On 2026-12-16 Fred decided that Windows users install Windows Subsystem
for Linux (WSL) before cloning the source. They build and run Tamlinux
inside WSL. This replaces the native Windows app.

The test is a usable Tamlinux desktop in a window on Windows. The Linux
VM trial in [P01](P01-guest-image.md) gives us a desktop to compare
against. Booting that image in another VM cannot establish WSL support.

## Slice 4 — Build and start the desktop (0.2.0)

1. Write the shortest setup in `README`. On Windows, explain administrator
   approval and a possible restart before `wsl.exe --install`. Cover first
   launch and Linux account setup. For an existing installation, check
   `wsl.exe --list --verbose` and reuse a suitable distribution.
2. Start with WSL 2 and [WSLg](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps).
   Record which distribution the [standard install](https://learn.microsoft.com/en-us/windows/wsl/install)
   supplies. Inside it, document how to get Git, Make and a C compiler,
   clone `tam-zest` under the Linux home directory and run `make` and
   `make install`. Print the exact launch command after installation.
3. Reuse P01's pinned sources and package findings. Identify dependencies
   specific to Arch, a booted guest or physical hardware. Build the needed
   programs in a private directory. Keep the user's distribution intact.
   Explain any missing prerequisite before starting a large download.
4. Try running `tam-pane` as a nested Wayland compositor under WSLg.
   Give the demo its own socket and direct its dock and applications there.
   Check that closing the window stops only the demo. If nesting fails,
   isolate the first failing step and keep the Windows trial open.
5. Test missing tools, an unavailable display, interrupted builds, damaged
   downloads, repeat installs, startup failure and removal with `make test`.
   Exercise the nested desktop on Linux where possible.

**Done when** the build, launch and removal checks pass on Linux and the
WSL instructions are ready for Fred. Label each check by where it ran.

### Linux rehearsal, 2026-12-16

Fred moved slice 4 ahead of the image recipe and approved a one-time
distro package setup for this prototype. He installed Arch Linux in WSL.
Use the [Arch instructions](../README) for the first Windows trial.

- Built five pinned public source trees from the 0.8.5 delivery on Arch
  x86_64. GCC and Clang both built the desktop. Clang reported extension
  warnings in system GLib headers. Ubuntu 24.04 in a disposable container
  compiled the initial desktop after supplying two missing graphics format
  identifiers. No Ubuntu GUI or Snap trial.
- The real nested compositor drew through llvmpipe. A headless test parent
  supplies a keyboard and pointer. Clicking Go then Terminal opened a
  second terminal. Tags, resizing the parent, typing four letters in the
  local Chromium form, returning focus, closing the window and preserving
  the parent passed. The private dock links a small adapter to start the
  three allowed actions without a systemd user manager or login shell.
- Missing tool, missing display, failed fetch and retry, changed source,
  repeated installation and removal alongside unrelated files passed.
  Some applications print disconnect diagnostics on shutdown.
- An early clean four-job GCC rehearsal took 32.55 s for the build and
  0.43 s for installation. Sampling RSS in the build session every 200 ms
  saw 257 MiB at peak. The five Git pack files totaled 4,418,779 bytes.
  These figures exclude distro packages and network overhead. The test
  tree used 64 MiB and an install about 12 MiB. Compositor startup alone
  measured 80 ms. Recheck everything on the laptop.

## Slice 5 — Fred's Windows trial (0.2.1)

On Fred's Windows 11 Home laptop (Core i3-1215U, 8 GB), follow only
`README` from setup through a fresh clone, build and launch. Before any
Windows feature change or restart, document how to undo it and get Fred's
approval. Record the Windows, WSL, WSLg and distribution versions.

- Confirm the compositor and applications run inside WSL. Check the dock,
  open a terminal, type, click, switch tags, resize and return focus to
  Windows. Compare with P01. A terminal alone cannot pass this trial.
- Close the window, check for leftover demo processes and reopen it.
  Verify Windows still starts normally.
- Measure every [key criterion](../arch/key-criteria.md). Separate WSL setup
  time, prompts, downloads and disk use from the build and later launches.
  Measure peak memory and responsiveness during both build and use.
- Run `make uninstall` inside WSL. Check the reported leftovers and verify
  that WSL, the distribution, unrelated applications and user files remain.
  Fix failures and repeat the affected checks on Windows.

### First Windows window, 2026-12-16

Fred built 6fe8619 on Arch in WSL. The launcher reported no display.
Setting WAYLAND_DISPLAY to /mnt/wslg/runtime-dir/wayland-0 opened
Tamlinux in a window. Fred could neither move nor resize it.

The follow-up tries that socket automatically and asks the parent
compositor to move or resize the window on a left drag. Linux tests
cover request serials, edges, corners and exclusions for Go and the
clock.

### Windows retest, 2026-12-17

Built 7a17355 in a separate directory on the laptop under Arch Linux
x86_64, WSL 2 kernel 6.18.58.1 and WSLg 1.0.79. Four build jobs took
39 seconds. Git packs totaled 4,420,542 bytes, the build tree 59 MiB
and the private install 12 MiB. The distro packages were already there.
These figures exclude setup and network overhead.

Without WAYLAND_DISPLAY, XDG_RUNTIME_DIR or WSL_DISTRO_NAME, the launcher
found the WSLg socket. Mesa 26.3.2 used llvmpipe. Compositor startup took
180 ms. Fred moved and resized the window. Output changed from 1280 by
720 to 1391 by 867. The live desktop mapped terminals and Chromium.

The separate headless test parent initially failed to create a renderer
because EGL_EXT_image_dma_buf_import was missing. Software rendering
matched the demo and let the private test exercise Go, tags, Chromium 159
form entry, focus return, close and removal. This test uses simulated
input. Keep the live laptop observations separate from these checks.

The installed build opened and closed three times with two seconds
between launches. The terminal reported visible content after 450, 231
and 223 ms. Each temporary directory disappeared. With no pause, the
second launch failed at backend creation on two separate runs, once
after 2,047 ms. The cause inside WSLg is unknown. The compositor, dock
and terminal together used about 128 to 139 MiB of RSS in three samples.
These are startup samples, not peak memory or Windows overhead.

The follow-up retries a slow failure once while creating the backend
on the standard WSLg socket. Four immediate launches reached terminal
content in 211, 2170, 2255 and 2196 ms. The final three recovered on
retry. All four removed their temporary directories. No retry happens
after the desktop starts. Unit tests cover a first-time success,
recovery, persistent failure, a fast failure and a non-WSLg display.

Still open: complete the live Windows keyboard, focus and close checks,
record the Windows and WSL application versions and measure first-time
setup, total traffic and peak memory. Full removal of the normal install
is deferred while Fred uses it.

### Live feedback, 2026-12-17

Fred reported that Terminal and Chromium worked, Meta did not work
and the typing form was confusing. The old demo bound both Alt and
Meta. It had no visible tag selector. The new trial uses Meta alone,
shows clickable tag numbers and opens Chromium normally. The offline
form is for the automated typing check. Retest on Windows. Whether
the host forwards the Windows key remains unknown.

On Linux the private parent with a virtual keyboard sent Meta+2 and
Meta+1 to the nested compositor. Both switched tags. Alt+2 left tag 1
active. Clicking the numbered buttons switched tags in both directions.
Chromium opened a new tab and the separate typing test passed.

### Acceptance on 2026-12-17

Fred accepted the working desktop, Terminal and Chromium on Arch WSLg
as proof of feasibility. Work moves to [macOS](P03-mac-app.md).
Live Meta and tag checks, focus, manual close, full removal, first-time
measurements and the newcomer trial were originally planned for 0.8.9.
See the revised [acceptance](#acceptance) below.

### Measuring a future trial

[First setup notes](../notes/windows.txt) record a reboot, a separate
Arch installation, a root shell and a new ordinary account. They give
no prompt count, timings or byte totals. The README now shows where to
return after changing accounts. Verify this on a fresh setup. Preserve
the working installation.

1. Record the Windows build from `winver` and the component versions from
   `wsl.exe --version`. On a first install record elapsed time, restarts,
   prompts, traffic and disk changes separately for WSL, Arch, packages
   and the clone. Record pacman's download and installed sizes. Note
   unrelated traffic when using Windows network counters.
2. For an instrumented run use `sh tests/measure.sh make -j4` in a clean
   checkout. On a laptop with an existing install, choose a new directory
   with `trial=$(mktemp -d)`, then use `make install PREFIX="$trial"` and
   `sh tests/measure.sh "$trial/bin/tam-zest"`. After the relaunch check
   use `make uninstall PREFIX="$trial"` in the same shell.
   Time first visible content separately. The launcher runs until close.
   Note responsiveness and Windows memory use with Task Manager.
3. Type in Terminal, open Chromium from Go and type in its address bar.
   Switch tags by clicking 2 then 1. Try Meta+2 and Meta+1 separately.
   Type in a Windows app, return and continue typing in Chromium.
   Close the outer window, check for leftovers and reopen the demo.

The optional sampler needs Linux ps and awk. It sums resident memory
across the command and descendants about every 200 ms. Shared pages
can count more than once and brief peaks can be missed. It excludes
Windows and the WSL VM overhead.

On Linux on 2026-12-17 a clean four-job build from local pinned Git
sources took 30.86 s and peaked at 266,180 KiB sampled RSS. The full
private test with Chromium passed in 15.73 s at 1,479,324 KiB sampled
RSS, including the test compositor. Neither run measures the laptop.

## Acceptance

On 2026-12-20 Fred removed the independent Windows newcomer trial
from Bear Swamp. The Windows requirement covers an existing WSLg
installation. Release decisions remain separate.

At 0.3.5 on Windows 11 with Arch under WSLg, a fresh checkout built
in 42.44 seconds and installed in 0.33 seconds. Clickable tags, Chromium
input, focus return, window resizing, closing, immediate relaunch and
isolated removal worked. Windows intercepted Meta+number. Original
installation and backup checksums were unchanged.

Record remaining limits at acceptance. First-time setup, total downloads,
controlled bandwidth and peak Windows memory during desktop use remain
unverified. The build observation of 6.8 GB was total Windows memory use.

## Dependencies and risks

WSL is required. WSL 2 with WSLg is the first configuration to test.
No Windows compiler, native launcher or second VM is planned. WSLg may
handle focus or shortcuts differently, and the distribution may lack
build dependencies. Test those assumptions early. Measure memory on the
8 GB laptop before claiming the demo fits.

## Open points

Other distributions and graphics configurations remain unverified.
