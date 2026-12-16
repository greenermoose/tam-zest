# Building on Windows and macOS

Planned; nothing is built yet. We release source code only. Nobody downloads
an app or a disk image from us (Fred, 2026-12-16).

## What each command does

| Command | Result |
| --- | --- |
| `make` | Checks the tools, builds the native app for this computer, then builds the guest image. Changes nothing outside the checkout. |
| `make install` | Installs the app, its virtual machine program and the image for the current user, with a Start menu or Applications entry. |
| `make test` | Runs the automated tests that this system can run. |
| `make uninstall` | Removes everything that `make install` added, and says what remains. |
| `make clean` | Removes `build/`. |

After `make install`, opening the app shows the Tamlinux desktop.

## Rules

- Detect the system and processor.
- Need only a C build chain, as below.
- Install for the current user without administrator rights: under
  `%LOCALAPPDATA%\Programs` on Windows and `~/Applications` on macOS. `PREFIX`
  overrides it.
- Leave turning on the Windows hypervisor feature to a step that explains the
  prompt first. It is needed before the image can be built, so `make` must
  detect it, stop with clear instructions, and carry on after the restart.
- Say before a large download how big it is. Resume it if interrupted.
- Need no developer account or signing certificate. An app built on the
  computer that runs it should avoid the warnings shown for downloaded ones;
  confirm that in the trials.

## Building the guest image

The image holds Linux programs, which Windows and macOS cannot build directly.
`make` therefore starts the official Arch Linux image in a virtual machine and
runs the image recipe inside it. The recipe fetches pinned public Tamlinux
sources and Arch packages, builds, removes what the demo does not need, and
saves a compact image. Nothing in it comes from us ready-made.

`make IMAGE=<file>` reuses an image built earlier. It is for development and
tests, and is not a supported way to get Tamlinux.

On Apple silicon this needs the ARM64 work in
[P03](../plans/P03-mac-app.md) first.

## Build tools

The user needs Git, Make and a C compiler, and nothing else (Fred,
2026-12-16). Everything that runs on their computer is therefore written in C,
with Objective-C allowed for Apple's frameworks, and uses only what comes with
the build chain and the system. Build helpers are C programs too: do not
assume Lua, Python or a Unix shell beyond what Make itself needs.

- **macOS:** Apple's Xcode command line tools supply Git, Make and the
  compiler in one install. The Virtualization framework is part of macOS.
  Check that an app signed locally, without an account, may use it.
- **Windows:** decide in slice 4 which build chains to support and test, such
  as GCC or Clang from MSYS2. Put the shortest setup in `README`.

## The virtual machine program on Windows

Windows supplies the hypervisor but no program that runs a whole Linux VM with
a screen. The user must not have to install one. Slice 4 chooses between:

1. **`make` fetches a pinned QEMU build for Windows** and checks it. Least
   work for us, and it adds to the amount fetched. Try this first. We would
   not be distributing it; confirm who publishes it and that we can pin it.
2. **Our own small VM program in C** on the Windows Hypervisor Platform. The
   smallest and cleanest for the user, and much more work.
3. **Building QEMU from source.** It needs Python and other tools, so it
   breaks the rule above unless `make` supplies them.
