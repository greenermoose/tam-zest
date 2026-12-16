# Overview

Planned design. Nothing is built yet.

## The parts

- **Guest image:** a disk holding Arch Linux and Tamlinux that signs in by
  itself and opens the desktop. `make` builds it on the user's computer from
  pinned public sources ([building.md](building.md)).
- **App:** one per host system, built from source. It checks the computer,
  runs the image in a virtual machine (VM) and shows the window.

We publish source code only: no app and no image.

## Why a virtual machine

Tamlinux needs a Linux kernel and a screen it controls. A VM supplies both.
Containers on Windows and macOS also need a hidden VM, then take the screen
away. The
[Podman instructions](https://github.com/greenermoose/tam-bud/blob/dev/docs/install-help.txt)
remain for people who want only the command-line programs. They need a
separate container program and do not show the desktop, so they fail
criterion 9.

## Windows

Use QEMU with the
[Windows Hypervisor Platform](https://www.qemu.org/docs/master/system/whpx.html)
accelerator, fetched and checked by `make` so
that nobody installs it; [building.md](building.md) lists the alternatives.
That Windows feature must be turned on first, which causes the administrator
prompt and restart. Unconfirmed: that Windows 11 Home offers it.

## macOS

Try Apple's
[Virtualization framework](https://developer.apple.com/documentation/virtualization)
before QEMU. It is part of macOS and runs Linux on Intel and Apple silicon.
Apple publishes a
[sample that shows a Linux desktop](https://developer.apple.com/documentation/virtualization/running-gui-linux-in-a-virtual-machine-on-a-mac)
from macOS 13. Unproved: how fast `tam-pane` feels there without 3D
acceleration.

Intel Macs can use the same x86_64 image as Windows. Apple silicon needs an
ARM64 image. Tamlinux supports only x86_64 today, and Arch Linux has no
official ARM64 release; Arch Linux ARM is a separate project.

## Graphics

Start with software drawing, which Tamlinux already uses on one 2008 Mac. Add
acceleration only if the desktop misses the key criteria without it.

## Limits

Use no Omarchy images, packages or servers. Nothing here becomes a dependency
of an ordinary Tamlinux install.
