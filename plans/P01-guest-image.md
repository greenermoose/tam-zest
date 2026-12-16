# P01 — Guest image

- **Phase:** PH01
- **Status:** Not started (0.0.1). Next: slice 1.
- **Versions:** 0.1.0 to 0.1.2

## Goal

Tamlinux starts by itself in a virtual machine (VM), from an image as small
as we can make it. The same recipe later runs on people's Windows and macOS
computers as part of `make`, because we publish no images. No slice here needs
root on the development computer, a Mac, a Windows computer or Fred.

## Slice 1 — See the desktop in a VM (0.1.0, open)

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

## Slice 2 — Make it small (0.1.1, open)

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

## Slice 3 — Image recipe (0.1.2, open)

Write the recipe that `make` will run on every computer
([building.md](../arch/building.md)). It starts the official Arch image in a VM,
builds the slice 2 image inside it from pinned public sources, and needs no
root on the host. Keep the part that runs on the host small and portable,
because it must work on Windows and macOS. Write that part in C, since a C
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
