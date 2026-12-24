# P01 — Guest image

- **Phase:** PH01
- **Ended:** 2026-12-23. Fred chose the [browser demo](P05-browser-demo.md) instead.
- **Status:** Deferred after 0.1.1. Fred moved the WSL trial ahead of slice 3 on 2026-12-16.
- **Versions:** 0.1.0 and 0.1.1, ARM64 recipe scheduled in PH03 0.3.2

## Goal

Tamlinux starts by itself in a virtual machine (VM), from an image as small
as we can make it. The Mac app will build the image locally. The Windows
trial uses the dependency audit inside WSL. We publish no images. No slice here needs
root on the development computer, a Mac, a Windows computer or Fred.

## Slice 1 — See the desktop in a VM (0.1.0, done)

1. In a scratch folder outside the repository, download the official Arch
   `basic` image, `Arch-Linux-x86_64-basic.qcow2`, from
   `https://geo.mirror.pkgbuild.com/images/latest/`. Check its SHA256 and
   signature and record the dated file name. Work on a copy-on-write overlay
   and enlarge it as needed.
2. Start it with `qemu-system-x86_64`, KVM, 4 GB of memory, 4 processors, user
   networking and `-device VGA`. On 2026-12-16 the development computer had
   QEMU 11.1.4 with no window display and no virtio graphics device. Use
   `-display none` or VNC on `127.0.0.1`, and take pictures with the QEMU
   monitor's `screendump`. Forward SSH on `127.0.0.1` only if needed.
3. Install the published Tamlinux 0.8.5 delivery by following the normal
   [install help](https://github.com/greenermoose/tam-bud/blob/dev/docs/install-help.txt).
   Use public sources only.
4. Log in on the VM's text console and start `tam-desktop`. If graphics fail,
   try the software-drawing settings under "GeForce 9400M" in that help. Never
   start or stop the desktop of the computer you are working on.
5. Send keys through the QEMU monitor: open `tam-last`, type a command, open a
   second window and switch tags.
6. Measure startup time, memory, idle processor use and disk size. List the 30
   largest packages for slice 2.

Scripts worth keeping go in `tools/`. Once there is code, add the `Makefile`,
`src/`, `tests/` and `playpen/` that the tam-idol standard asks for.

**Done when** a screenshot shows the dock and a typed command in `tam-last`,
and the result is written below: what worked, the measurements, and every
change the guest needed. If it fails, name the failing step and the cause.
Invite Fred to look if he is there; do not wait for him.

### Linux trial on 2026-12-16

- Verified the Arch boxes CI signature and SHA-256 of
  `Arch-Linux-x86_64-basic-20261215.640028.qcow2`
  (`88c9f42aeb42f14f851371cd64e49764fa470970c2397eb3ad89372a33308ae4`).
  Used the signed Arch qemu-img package in scratch, without installing it.
- QEMU 11.1.4, KVM, host CPU, four vCPUs, 4 GiB, standard VGA, no display
  window, user networking, temporary loopback SSH and a 40 GiB virtio
  qcow2 overlay. Logged in on tty1 using monitor sendkey.
- Updated Arch and installed the bootstrap packages from the install help.
  Clone libtam at a5b61e1 alongside tam-bud at 5d53c9b before calling Grow
  or it cannot load tam.cli. Use Grow's individual steps because this bud
  lacks the guide's build-user option. Pin --cultivar-ref to
  `14beb9484a95585d1d3a4814b1e545e95372d259` throughout. Fetch and check
  internet sources, install the packages listed by deps with pacman, run
  preflight, build as the ordinary user, then repeat preflight.
- A runner termination interrupted the first build. Grow reused an 8 KiB
  tam-stem cache entry and verification caught a missing tam-launch-terminal.
  Moved that entry aside, rebuilt and installed the new stage by digest as
  guest root. The stage contained 3,964 cultivar and 64 integration files.
  Stage digest `0780c13ec66e74f63edb89900ade45b07b3d5698402ab2bbbf955ac13ca4468c`.
  Log in again after installation for the profile and theme commands.
- Standard VGA failed EGL initialization even with the software settings.
  Extracted the signed Arch qemu-hw-display-virtio-gpu and
  qemu-hw-display-virtio-vga packages (11.1.4-1) into scratch. Set
  QEMU_MODULE_DIR to the extracted usr/lib/qemu. Used `-vga none -device
  virtio-vga -display none` with the three GeForce 9400M exports from
  install help in the guest's .bash_profile. No 3D device was needed.
- tam-desktop started tam-pane 0.8.41 with llvmpipe at 1280×800.
  Meta+Return opened tam-last, typing `tam --version` showed Bear Swamp
  0.8.5, and another Meta+Return opened a second terminal. Meta+2 showed
  an empty desktop and Meta+1 restored both windows. Verified the dock
  and output in a monitor screendump. The background was black.
  `tam grow verify` passed after installation and again on a second boot.

#### Baseline for slice 2

- The dock was visible within 18.8 seconds of starting QEMU on the repeat
  boot, including a 12-second wait and scripted console login. Compositor
  startup alone took 804 ms and 695 ms. No unattended build timing yet.
- With one terminal, the guest used 570 MiB and QEMU had 1,084 MiB resident.
  Over ten idle seconds the guest averaged 99% idle and QEMU used 1.09 CPU
  seconds (10.9% of one host core).
- Guest root used 3.37 GB including sources, caches and the failed stage.
  The overlay occupied 2.60 GB plus the 508 MB base. No trimming yet.
- About 1.28 GB measured, counting the 508,100,608-byte base,
  766,530,177 guest network bytes sampled after fetch during the first
  build, and 2.38 MB of host tools. Guest traffic includes protocol and
  control overhead. Later boots reset the counter. This estimate does
  not establish a criterion 7 pass. Arch package downloads totaled 426.54 MiB.

Largest installed Arch packages by pacman size, in MiB, before trimming.
The separately built Tamlinux files are outside pacman's totals.

| Package | MiB | Package | MiB | Package | MiB |
| --- | ---: | --- | ---: | --- | ---: |
| chromium | 446.6 | glibc | 50.7 | util-linux | 20.0 |
| gcc | 220.9 | binutils | 43.8 | glycin | 19.1 |
| llvm-libs | 164.9 | icu | 43.2 | coreutils | 17.7 |
| linux | 151.7 | grub | 43.2 | sqlite | 15.7 |
| python | 74.0 | systemd | 40.6 | gst-plugins-base-libs | 12.9 |
| perl | 72.3 | glib2 | 38.4 | texinfo | 12.7 |
| guile | 55.5 | git | 33.5 | openssl | 12.6 |
| mesa | 54.6 | gdb | 32.2 | gstreamer | 11.9 |
| gtk3 | 53.2 | iso-codes | 22.3 | adwaita-cursors | 11.4 |
| boost-libs | 51.1 | gettext | 20.8 | file | 10.5 |

## Slice 2 — Make it small (0.1.1, done)

Fred, 2026-12-16: "I'm hoping we can pare down the size as much as possible by
closely examining dependencies and jettisoning ones that are bloated."

1. List every package fetched or installed, with its download and installed
   size, whether building or running needs it, what needs it and what the
   trial uses it for.
2. Give each a verdict: keep, replace, strip or drop. Start with the largest.
   Likely candidates: compilers and build tools, hardware firmware, kernel
   modules for hardware a VM never has, documentation, translations, fonts,
   package caches, and the LLVM library that Mesa uses for software drawing.
3. Remove them step by step, checking that the desktop still works after each
   step. Record the size saved.
4. Where a Tamlinux component pulls in something bloated, report it for the
   [dependency plan](https://github.com/greenermoose/tamlinux/blob/dev/plans/P35-dependency-shrink.md),
   so ordinary installs shrink too. Do not change other repositories here.

**Done when** every remaining package has a written reason, the desktop works,
and the total fetched and disk space used, before and after, are recorded.
Count what is fetched only for building too. Propose a firm number
for criterion 7.

### Size trial on 2026-12-16

Rebuilt W2 on the same signed image, hardware settings and public pins.
Used tty1 and a temporary serial console, without SSH. Grow checked 21
repositories and 42 declared packages, built as the guest user and installed
3,964 cultivar and 64 integration files from stage
`e3a22c6b920bc0f01f85e64610b8817181597620808df3b883f7bd943dc11662`.
The [package audit](https://github.com/greenermoose/tam-zest/blob/dc66f48/arch/dependencies.md) accounts for 354 packages.

| Guest checkpoint | Root used (bytes) | Saved since previous |
| --- | ---: | ---: |
| Baseline desktop with two terminals | 3,319,402,496 | — |
| Discard source trees, stages and build caches | 3,009,253,376 | 310,149,120 |
| Remove 36 packages and clear package cache | 2,236,518,400 | 772,734,976 |
| Strip non-English locale and manual directories | 2,152,128,512 | 84,389,888 |

These are synced Btrfs `df -B1` samples. Background writes affect the
deltas. The last step alone measured 92,745,728 bytes immediately before
and after. Use the trial's C.UTF-8 locale. Keep the English manuals,
licenses, required fonts and unmodified kernel package. The kernel supplies
virtio and the root filesystem. Removing individual modules would make
the image depend on a fixed virtual hardware configuration. The compositor
mapped libLLVM.so.23.1, so keep LLVM with Mesa. Perl remains via groff.
No separate firmware bundle was needed.

After installation, remove base-devel, git, pkgconf, openssh and
qemu-guest-agent with pacman's recursive removal of unused dependencies.
Empty the package cache explicitly. The noninteractive double-clean
left the archives behind. Preserve the installed Grow stage. After each
step Grow verification passed, both terminals remained usable, typing
`tam --version` returned 0.8.5, clicking Go opened the menu and switching
to tag 2 and back hid and restored both windows. The tour starts with the image recipe.

After trimming free blocks and powering off, converting with
`qemu-img convert -c -O qcow2` produced a standalone 1,157,300,224-byte
image. It passed `qemu-img check`. The original running overlay occupied
2,377,912,320 bytes plus the 508,100,608-byte base. That comparison
includes compression and flattening. Keep room for both files during
conversion. The highest sampled guest usage was 3,611,045,888 bytes
during the extra source trial. No continuous peak measurement was taken.

#### Fetch budget

- Base and signature 508,100,727 bytes. Three signed scratch QEMU
  packages including signatures 2,376,682 bytes.
- Guest eth0 received 765,329,533 bytes from boot through the desktop
  sample, including protocol overhead, bootstrap, updates, pinned Git
  sources and all build downloads. The 447,163,797 archive bytes are
  already included. Total measured inputs **1,275,806,942 bytes** both
  before and after trimming. This excludes operator checks such as
  fetching the CI public key and mirror index, and Windows
  setup. Measure WSL separately. Post-build deletion saves no download bytes.
- Separately, shallow clones at the same 21 commits passed Grow source
  checks. They received 136,151,657 bytes including verification.
  The original full fetch and checks added about 147 MB after bootstrap.
  Do not count a saving until a clean shallow build succeeds.
- Propose **1.30 GB** for a clean Linux guest build including these host
  tools, and keep **1.50 GB** for the complete trial until Windows is
  measured. Recheck both with the unattended recipe.

#### Repeat boot and P35 follow-up

The compact image booted on a new overlay. The dock was visible within
18.35 seconds including the 12-second wait and scripted tty1 login
(W2 baseline 18.8 seconds). Two terminals, pointer menu and tag checks
worked. Grow verification passed with 318 packages. With two terminals,
guest memory was 577 MiB at baseline and 606 MiB after reboot. Each
one-second vmstat sample was 99% idle. These samples establish no speed
or memory improvement. Some captures caught a partial menu repaint.

On that disposable overlay only, removing Chromium and 11 dependencies
reduced used bytes from 2,150,940,672 to 1,714,241,536. Those archives
accounted for 156,928,778 download bytes. The open desktop still passed
the typing, menu and tag checks. Grow verification failed all
three browser checks (default, package and executable).

**Decision on 2026-12-16.** Fred wants Chromium in the Tamlinux experience
because it shows that people can do real work. Keep it in the guest.
Slice 2 checked its installation. The image recipe should exercise the browser.

For [P35](https://github.com/greenermoose/tamlinux/blob/dev/plans/P35-dependency-shrink.md),
test whether the compiler prerequisites alone can replace
base-devel, which brought in debugedit, gdb, Python and Boost.

## Slice 3 — Image recipe

On 2026-12-17 the ARM64 recipe moved to [P03 slice 9](P03-mac-app.md#slice-9--automatic-guest-build-032).
Track that work under 0.3.2. The original x86_64 recipe below remains
deferred. Use the base selected in P03 slice 8 on Apple silicon.

Write the guest recipe for Linux testing and the Mac app
([building.md](../arch/building.md)). It starts the official Arch image in a VM,
builds the slice 2 image inside it from pinned public sources, and needs no
root on the host. Keep the part that runs on the host small and portable,
so it works on Linux and macOS. Write that part in C, since a C
build chain is all the user has. Scripts inside the VM may use what Arch has. Keep finished steps, so a failed
build can carry on.

The image signs in by itself, starts the desktop, opens a short tour and shuts
down cleanly. Create machine identity, such as `/etc/machine-id`, on first
start. Run no SSH server. Write a manifest with versions and sizes.

**Done when** two clean builds both reach the desktop unattended, with an
automated test that checks it. Record the build time, the amount fetched and
the peak memory, with the VM limited to 4 GB.

## Acceptance

- The scripted image opens the desktop and tour with nobody typing.
- Launch Chromium from the desktop, type in a local HTML form and switch
  back to the terminal. This check needs no account or network.
- Startup time, memory, idle processor use, build time and amount fetched are recorded
  against the [key criteria](../arch/key-criteria.md).

## Dependencies

QEMU and KVM on the development computer. The guest uses the packages that
slice 2 keeps.

## Risks

- **Slow drawing without a graphics device.** Measure before adding any.
- **Over-trimming.** Dropping a package can break something nobody tests.
  Check typing, clicking, tags, the dock and the tour after each step.

## Open points

None.
