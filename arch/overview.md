# Overview

We distribute source only. The two trials share Tamlinux sources and
[acceptance criteria](key-criteria.md). Their display and startup paths
differ.

## Windows

Install Windows Subsystem for Linux before cloning. Build and run the
desktop inside the Linux distribution. First try a nested `tam-pane`
window on WSLg, with the dock and applications connected to that
compositor. [P02](../plans/P02-windows-app.md) tests input, focus and
shutdown on Windows. The desktop opened on Arch under WSLg 1.0.79.
Fred moved and resized the window. See P02 for outstanding checks.

## Guest image

[P01](../plans/P01-guest-image.md) uses an Arch Linux virtual machine
to check the desktop and identify its dependencies. The Mac app will
boot a guest image built locally from pinned sources. The Windows
trial reuses the dependency work and runs directly inside WSL.

## macOS

Try Apple's
[Virtualization framework](https://developer.apple.com/documentation/virtualization)
before QEMU. It is part of macOS and runs Linux on Intel and Apple silicon.
Apple publishes a
[sample that shows a Linux desktop](https://developer.apple.com/documentation/virtualization/running-gui-linux-in-a-virtual-machine-on-a-mac)
from macOS 13. Unproved: how fast `tam-pane` feels there without 3D
acceleration.

Plan one source tree for both CPUs. Intel Mac trials can start from the
x86_64 work in P01. Intel remains untested. Apple silicon needs an
ARM64 image. Tamlinux supports only x86_64 today, and Arch Linux has no
official ARM64 release; Arch Linux ARM is a separate project.
[P03](../plans/P03-mac-app.md) starts with the five demo components.
[P04](../plans/P04-arm64.md) tracks the complete port independently.

## Graphics

Start with software drawing, which Tamlinux already uses on one 2008 Mac. Add
acceleration only if the desktop misses the key criteria without it.

## Limits

Use no Omarchy images, packages or servers. Nothing here becomes a dependency
of an ordinary Tamlinux install.
