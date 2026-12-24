# P03 — Try Tamlinux on macOS

- **Ended** 2026-12-23. Fred chose the [browser demo](P05-browser-demo.md) instead of a virtual machine.
- **Phase** PH03, done for Tamlinux 0.8.7 (with carries to 0.8.9). Current tam-zest version 0.3.4 on dev. Slices 7–11 done.
- **Milestones** 0.3.0 through 0.3.4. Assigned to Tamlinux 0.8.7 (carries to 0.8.9).

## Goal

A newcomer clones tam-zest, runs `make` and `make install`, opens a native
Mac app and tries the real Tamlinux desktop in a window. We distribute
source only. The Mac builds the app and its Linux guest locally.

On 2026-12-17 Fred chose the desktop, dock, terminal and Chromium as the
first working demo. [Full ARM64 support](P04-arm64.md) proceeds separately.
Windows feasibility is accepted. Its remaining trials can wait.

## Slice 7 — First Mac window (0.3.0)

1. On Fred's M1 MacBook Pro (16 GB), verify the architecture, macOS version
   (expected 27) and Command Line Tools. Check that a locally signed app
   with the [virtualization entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.virtualization)
   can start a VM without a developer account. Apple's
   [GUI Linux sample](https://developer.apple.com/documentation/virtualization/running-gui-linux-in-a-virtual-machine-on-a-mac)
   is a reference. Test the account-free build directly.
2. Add a Darwin build path using C17 and Objective-C for AppKit and
   Virtualization. Keep the Linux build and tests intact. Build one
   source tree for the host CPU. Use a verified stock ARM64 Linux guest
   for this trial. Development builds may use `make IMAGE=<file>`.
3. Follow the [build contract](../arch/building.md). Install the app in
   `~/Applications` as the current user and honor `PREFIX`. Open it from
   Finder, type, click, scroll, resize and check Retina text and pointer
   alignment. Close the window, confirm the VM stops, then reopen it.

**Done when** Fred can repeat those checks on the Mac. Record the toolchain,
prompts and results. If signing or graphics blocks the trial, document the
failure and evaluate QEMU against the same setup criteria before proceeding.
Keep Intel untested until the same checks pass on an Intel Mac with macOS
13 or later. Split sources only if measurements show one cannot meet the
[criteria](../arch/key-criteria.md).

### Implementation progress, 2026-12-17

The Darwin build path is implemented locally with AppKit and Virtualization,
an ad-hoc entitlement, a read-only live ISO, 4 GiB RAM and four CPUs.
The initial stock guest is Fedora Workstation 45 aarch64
([official download and verification](https://fedoraproject.org/workstation/download/)).
Its roughly 2.8 GiB ISO exceeds the final download target; the smaller
Tamlinux recipe comes later. Fred downloaded and verified the stock ISO locally; no image was published.
Dependencies for this slice are the Mac Command Line Tools and system
frameworks as anticipated in the dependency audit.

The existing Linux `make -j4 test` suite passed from a disposable snapshot.
On the M1 Mac (macOS 27.2.1), the installed Command Line Tools initially
provided SDK 11.3. After Fred installed updated tools, SDK 27.3 and Apple
clang 21.0.0 were active. Corrected the Objective-C CPUCount property and
removed a compiler extension warning. `make`, ad-hoc signing, `make install`
and `make test` passed. The signed app has the virtualization entitlement.
The installation tests covered repeated installation, removal and preservation
of unrelated files. Fred saw the full graphical Fedora live desktop after booting from the ISO. With the VM running, a process sample showed 4,905,008 KiB RSS for
the virtualization service and 23,680 KiB for the app; this is one sample,
not a peak or total system memory measurement.

Fred confirmed that moving and resizing the window, typing, clicking,
scrolling, Retina text and pointer alignment, and closing and relaunching
all worked. The app and virtualization service had new process IDs after
relaunch, and the initial processes were gone. A second RSS sample after
relaunch showed 6,953,712 KiB for the VM service and 78,816 KiB for the app.
This increases the importance of measuring memory on an 8 GB Mac later.

**Slice 7 passed on 2026-12-17.** Version 0.3.0 records the first native
Mac window, local signing and stock ARM64 guest trial. Start slice 8.


## Slice 8 — First Tamlinux desktop (0.3.1)

- Evaluate Arch Linux ARM first. Check boot, graphics, input, toolchain
  and sandboxed Chromium availability. Record the base, verification
  method, package versions, sizes and any blockers in the
  [dependency audit](https://github.com/greenermoose/tam-zest/blob/dc66f48/arch/dependencies.md). Justify any alternative.
- Start from [the five demo pins](../pins.mk). Build libtam and tam-atom,
  then tam-pane, tam-last and tam-twig's tam-dock. Record failures by
  component. Include the fonts, terminfo and session services they need.
- Start tam-pane on the guest's virtual display and input devices with
  software rendering. The WSL launcher expects a parent Wayland server.
  Reuse the demo layout and menu without that assumption.

**Done when** Fred sees the dock, types in a terminal, opens a second
terminal on tag 2 and returns to tag 1 by clicking. Check Meta shortcuts
and record which macOS intercepts. Launch sandboxed Chromium to a normal
new tab, browse and return to the terminal. Use the local form only in
tests. A manually prepared guest is sufficient here. Measure interaction
on the Mac before considering accelerated graphics.

### Implementation progress, 2026-12-17

The [dependency audit](https://github.com/greenermoose/tam-zest/blob/dc66f48/arch/dependencies.md#arch-linux-arm-trial-2026-12-17)
records the verified generic Arch Linux ARM base and initial package
resolution. A separate manual development runner under
`playpen/mac-arm64/` uses the existing AppKit window with a direct
Linux boot loader, a private writable virtual disk, a serial console
and NAT. It built and passed local code signature verification with
SDK 27.3. The guest booted on the M1, with virtio DRM, render and input
devices, and reached its login prompt. Outbound HTTPS and the package
keyring worked. The Fedora ISO installation remains available.

The signed dependency transaction completed. All five pins built from
source as the ordinary guest user, and the installed demo manifest
verified. The manual build omits the nested WSL window wrapper.
The kernel upgraded to 7.3.8-2; the matching signed kernel and generated
initramfs were copied alongside the Mac runner and hash-checked. The
updated guest booted again successfully.

The unmodified compositor reached native KMS and libinput on the active
tty1 seat, but rejected Mesa's software EGL device by policy. The narrow
opt-in experiment `playpen/mac-arm64/software-kms.patch` allowed the
software device for this trial. The existing component pins remain
unchanged. With this patch, tam-pane 0.8.41 started on the virtual DRM
output using EGL 1.5, llvmpipe (LLVM 23.1.7), tam GBM and direct libinput.
It modeset Virtual-1 to 1000×625 at 59.95 Hz and mapped tam-last; tam-dock
and tam-last ran as the ordinary user. The compositor logged 196.5 ms
startup time (not total VM boot time).

Fred tried the desktop on the M1 and confirmed that the trial worked.
He explicitly confirmed successful Chromium browsing, clickable
workspace tags, and Meta+1 and Meta+2. No Mac interception of those two
shortcuts was observed. Chromium used the existing ordinary-user
launcher without sandbox-disabling flags. A separate process-level
sandbox status sample was unavailable because Fred closed the trial
after acceptance. Guest shutdown unmounted the filesystem cleanly and
the Mac app and VM service had both exited.

The development disk occupied 11 GiB on the Mac at shutdown. During the
package transaction the VM service reached a sampled RSS of 3,438,480
KiB, and during the native build a sample showed 2,487,216 KiB. These
are individual samples, not a measured peak or a desktop idle sample.
The initial package transaction exceeds the download target. Keep the
manual trial available for repeat testing and reduce the image in slice 9.

**Slice 8 passed on 2026-12-17.** Version 0.3.1 records the accepted
manual ARM64 Tamlinux desktop trial. The automatic guest recipe follows
in slice 9, including an explicit software rendering path and repeatable
Chromium sandbox verification.

## Slice 9 — Automatic guest build (0.3.2)

Take up the [P01 recipe](P01-guest-image.md#slice-3--image-recipe)
for the ARM64 base chosen in slice 8. Plain `make` checks prerequisites,
reports download sizes and progress, verifies inputs and builds pinned
public sources inside a disposable VM. Keep completed steps across retries.
Record versions and sizes in the guest manifest. Start an ordinary demo
account, desktop and short tour automatically. Generate machine identity
on first boot. Enable no SSH server, host folder shares or inbound listeners.

**Done when** two clean builds with a 4 GB guest each reach the desktop
unattended after install and launch. Automate boot and browser typing
checks under `make test`. Interrupt a download and retry. Check missing
tools and invalid images give a useful next step. Verify custom prefixes,
repeat install, manifest-based uninstall and cleanup. Preserve unrelated
files. Repeat Linux regression checks on a private display.

### Implementation progress, 2026-12-18

Plain `make` now downloads the previously signature-verified Arch Linux
ARM archive, verifies its pinned digest and builds a bootstrap initramfs
using native Mac tools and the base's Linux utilities. A 4 GiB, four-CPU
VM initializes the guest filesystem, then a second boot installs signed
packages and builds the five pins as the ordinary demo user. It exports
the matching kernel and initramfs with checksums, package versions and
disk and network measurements. The explicit software KMS trial setting
is reused. The app clones the signed guest disk into a disposable session
directory, and the guest generates a new machine identity when it boots.

Three independent clean guest builds completed on the M1. The second
and final trimmed builds each passed two automatic launches of the
installed app from a temporary custom prefix, repeat installation and
removal, including preservation of unrelated files. A deliberately
interrupted base download resumed from 51,463,104 bytes. Missing compiler
and invalid image checks failed with actionable messages. The first boot
encountered an early DNS failure; waiting for name resolution before
the package transaction fixed it. The package upgrade warned when its
SSH restart hook encountered the masked service, but completed. The
kernel and initramfs checksums and the desktop installation verified.

The final two launches mapped the terminal, opened Chromium's normal
new tab, typed four characters in the test form, restored terminal
focus and switched to tag 2 and back. The renderer reported `Seccomp: 2`
and `NoNewPrivs: 1` on both. The guests powered off cleanly. The Linux
private-display regression suite passed with `BROWSER_TEST=1`.

The complete final `make test` run took 7m 20s, including download,
build, sign, install, two boots and removal. This used a fast connection,
not the 50 Mbit/s target. At the desktop, guest uptime was 12.02 and
11.66 seconds, used memory was 253 and 236 MiB, and the four subsequent
one-second CPU samples on each boot were 99–100% idle. The largest observed
VM-service RSS sample during final provisioning was 3,430,464 KiB;
the second build's partial two-second sampling window reached 2,490,976
KiB. Neither establishes a full-system peak or an 8 GiB Mac pass.
See the [dependency audit](https://github.com/greenermoose/tam-zest/blob/dc66f48/arch/dependencies.md#automatic-arm64-guest-2026-12-18)
for disk and download measurements. The download remains above the
working target.

**Slice 9 passed on 2026-12-18.** Version 0.3.2 records the unattended
build and tests. Start slice 10 for Fred's fresh-clone interactive review.

## Slice 10 — Fred's Mac trial (0.3.3)

From a fresh clone, repeat slices 7–9 using the README. Test keyboard
focus across Mac and guest apps, Meta, clickable tags, resizing, shutdown
from the guest and window close, quick relaunch and removal. Check for
leftover processes and files. Leave host settings and personal files alone.

**Done when** Fred reviews the experience and the results against
[all twelve criteria](../arch/key-criteria.md). Measure setup prompts,
build time, bytes fetched, disk use, launch time, peak memory and idle CPU.
Aim for 20 minutes to desktop at 50 Mbit/s, 30 seconds to relaunch,
under 1.5 GB fetched and operation on an 8 GB Mac. Record misses and
untested hardware explicitly. A 16 GB trial alone cannot verify 8 GB.

### Implementation progress, 2026-12-18

Fred built and installed from a fresh clone of 0.3.2 on the M1 using
plain `make` and `make install`. The sampled build ran for 3m 41s, and
installation for 40s. The first Finder launch spent 71 seconds before
the virtualization service appeared, with only a bouncing Dock icon.
macOS logged an ad-hoc signing warning. The next launch was immediate
at the process level, and Fred confirmed a quick relaunch. The signing
warning does not establish the cause of the entire delay.

The base archive and guest network counter totalled 1,696,417,984 bytes,
above the 1.5 GB target. This excludes the source clone and host network
overhead. Guest filesystem use was 3,555,360,768 bytes. The Mac reported
9,435,860 KiB allocated to build/ and 3,622,244 KiB to the installed app;
APFS clones share blocks. The observed VM-service RSS peak during the
build was 5,070,384 KiB; during the first interactive run it was
1,880,032 KiB. The Mac already had roughly 3.7 GiB swap in use before
the build, and its reported memory free percentage ranged from 63–73%
during the original trial. The connection was not limited to 50 Mbit/s,
and neither the 8 GB nor Intel Mac target is verified.

Fred confirmed the desktop and quick relaunch, and found that Leave
Tamlinux briefly exited the compositor before returning to a new desktop.
Closing the native window stopped both the app and VM. The guest's
login unit now powers off on session exit instead of restarting. The
automated test reports its result before quitting the compositor, then
relies on the same login shutdown path as the interactive session.
Both rebuilt guest test launches powered off and the full `make test`
passed, including repeat installation and removal. Fred reopened the
corrected app and confirmed Leave Tamlinux worked. He also confirmed
focus across Mac and guest apps, typing, scrolling, resize, text clarity,
Chromium browsing, clickable tags and Meta shortcuts. No prompts
required his input. The corrected relaunch reached the VM immediately.

During a 30-second quiet desktop interval, 29 host process samples
averaged 4.90% CPU in the VM service and 1.22% in the app (100% is one
CPU core). Peak sampled RSS across the final interactive session was
2,192,080 KiB for the VM service and 95,568 KiB for the app. After Leave
Tamlinux both processes and the temporary session directory were gone.
Plain `make uninstall` and `make clean` removed the app and build tree;
the source checkout remained.

### Twelve-criteria review

| Criterion | Slice 10 result |
|---|---|
| 1. Two commands | Passed, fresh clone and default make/install. |
| 2. Minimal tools | Passed, existing Command Line Tools and Mac frameworks. |
| 3. Missing prerequisites | Actionable tool/SDK checks passed in slice 9. |
| 4. No technical questions | Passed, Fred reported no prompts. |
| 5. Little interruption | Passed, no privilege prompts or restarts. |
| 6. Quick | Build/install about 4m 21s; relaunch quick. First launch had 71s with no window. Exact 50 Mbit/s target untested. |
| 7. Size | 1.70 GB measured downloads; above 1.5 GB target. |
| 8. Ordinary hardware | M1 16 GB passed; 8 GB and Intel Macs untested. |
| 9. Worth looking at | Fred confirmed desktop interaction, browsing and workspaces. |
| 10. Safe | Disposable guest, NAT, no host shares or guest inbound services; no host settings changed. |
| 11. Easy to leave | Passed after shutdown fix; default uninstall and clean verified. |
| 12. Failures explain themselves | Missing tools, invalid image and download retry verified in slice 9; first-launch feedback remains open. |

**Slice 10 passed on 2026-12-18.** Version 0.3.3 records Fred's
interactive Mac acceptance. Carry the download-size miss, first-launch
feedback and untested hardware into the newcomer trial.

## Slice 11 — Newcomer trial (0.3.4)

Give a newcomer only the repository link. Observe setup, build, launch,
tour, terminal, browsing, tag switching, exit and removal. Record where
help was needed, fix the instructions or behavior and repeat unaided.

**Done when** a newcomer completes the trial independently, Fred accepts
any remaining misses and the README states exactly which Macs were tested.
This establishes readiness for a source release. Publication is separate.

### Walkthrough and fixes, 2026-12-18

Tested hardware recorded (`6687a85`, also in `README`):
- **Model:** MacBook Pro (`MacBookPro17,1`, Model Number `G11C3LL/A`)
- **Chip / architecture:** Apple M1, 8 cores (4 Performance, 4 Efficiency), `arm64`
- **Memory:** 16 GB
- **macOS:** 27.2.1 (Build `26B131`, Darwin 27.2.0 `RELEASE_ARM64_T8103`)
- **Toolchain:** Apple Command Line Tools, macOS SDK 27.3, Apple clang 21.0.0 (`clang-2100.5.3.3`)

Fred walked through the Mac build, install and launch and found three
newcomer-friction issues, all fixed on `dev`:
1. **Cursor Position Report leak after `make` (`0237fc6`):** systemd's
   `ESC[6n` query on `hvc0` caused the Mac terminal to write a Cursor
   Position Report (`;48...;141R`) onto the shell prompt after `make`
   exited. Added a stateful C17 ANSI/VT filter (`src/mac/ansi.h`) for
   stdout forwarding in `src/mac/guest.m` and `src/mac/main.m` (raw
   serial logs preserved on disk) plus `tests/ansi.c`.
2. **Slow first launch and `make install` (`6b3b0da`):** storing the
   3.6 GB `root.ext4` inside `Tam Zest.app/Contents/Resources/` forced
   `codesign` and macOS first-launch signature verification to hash the
   entire disk image (~71 s bouncing Dock icon, ~40 s `make install`).
   Moved the guest files into a hidden `.tam-zest-guest` sibling
   directory alongside `Tam Zest.app` (shrinking the signed `.app` to
   92 KB, still cleaned up by `make uninstall`) and added an immediate
   "Starting Tamlinux…" startup window with spinner in `src/mac/main.m`.
3. **Misleading `alarm login:` pause during `make` (`dc1bdfa`):** masked
   `serial-getty@hvc0.service` on `guest-builder`'s kernel command line
   so unattended `make` runs no longer display an unusable login prompt
   while `provision.service` waits on DNS and installs packages.

Fred re-ran `make`, `make install`, and `Tam Zest.app` on the M1 and
confirmed all three run much faster.

### Acceptance and carries, 2026-12-19

Fred accepted the M1 MacBook Pro (`MacBookPro17,1`, 16 GB) trial results
from W12 and W14 to close Slice 11 for Tamlinux 0.8.7, carrying four
unproved items to Tamlinux 0.8.9 final acceptance:
1. An independent external newcomer trial (unaided by another person).
2. Download size (`1.70 GB` measured vs. `1.5 GB` working target).
3. Hardware breadth (`8 GB` Apple Silicon Macs and Intel Macs remain
   untested).
4. Bandwidth target (`50 Mbit/s` build-time limit untested; `3m 41s`
   measured on a fast connection).

**Slice 11 passed on 2026-12-19 (with carries).** Version 0.3.4 records
Fred's M1 acceptance for Tamlinux 0.8.7 and the carries to Tamlinux 0.8.9.

## Dependencies, risks and open points

Use the Mac system frameworks and C toolchain. Keep distro tools in the
guest. No extra host package manager, VM installer or developer account
should be needed. Track blockers in bugs/ and link them here. The largest
unknowns are local signing, ARM64 packages and software rendering speed.
Fred decides which Tamlinux version carries the Mac app.
