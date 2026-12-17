# Building on Windows and macOS

Linux prototype and initial Mac build path (awaiting hardware trial). We publish no binaries or disk images.

## Before cloning

On Windows, follow [Microsoft’s WSL setup](https://learn.microsoft.com/en-us/windows/wsl/install)
first. Run `wsl.exe --install` if needed, then finish setup. Use the
Linux shell for Git, Make, compilation, launch and removal. On macOS
use the Mac toolchain. See [P02](../plans/P02-windows-app.md) for the
Windows trial and [P03](../plans/P03-mac-app.md) for the Mac trial.

## What each command does

| Command | Result |
| --- | --- |
| `make` | Checks tools and builds the desktop inside WSL or the app and guest image on macOS. Writes only inside the checkout. |
| `make install` | Installs for the current user and prints how to launch the demo. |
| `make test` | Runs the automated tests that this system can run. |
| `make uninstall` | Removes everything that `make install` added, and says what remains. |
| `make clean` | Removes `build/`. |

## Rules

- Detect the system and processor. Check the display at launch.
- Install under the Linux user's home directory in WSL or
  `~/Applications` on macOS. Respect `PREFIX`. Require no administrator
  rights for `make install`.
- Keep a list of installed files. Leave WSL, its distribution and the
  user's other files untouched on removal.
- Say before a large download how big it is. Resume it if interrupted.
- Need no developer account or signing certificate. An app built on the
  computer that runs it should avoid the warnings shown for downloaded ones;
  confirm that in the trials.

## Building the guest image for macOS

From 0.3.2, `make` will start a VM with a verified base matching the Mac
processor. Use the official Arch image for x86_64 trials. Evaluate Arch
Linux ARM separately for Apple silicon in slice 8. The recipe fetches
pinned public Tamlinux sources and distro packages inside the VM,
builds the desktop, removes what the demo does not need, and
saves a compact image. Nothing in it comes from us ready-made.

`make IMAGE=<file>` reuses an image built earlier. It is for development and
tests, and is not a supported way to get Tamlinux.

Slice 7 accepts an ARM64 live ISO via `make IMAGE=<file> IMAGE_SHA256=<verified digest>`; subsequent builds reuse the local copy. The app uses Apple frameworks and is signed ad hoc.

The first two [Mac milestones](../plans/P03-mac-app.md) allow a stock
or manually prepared guest while the automatic build is pending.

## Build tools

After WSL setup on Windows, both platforms need Git, Make and a C compiler.
Everything that runs on their computer is therefore written in C,
with Objective-C allowed for Apple's frameworks, and uses only what comes with
the build chain and the system. Build helpers are C programs too: do not
assume Lua, Python or a Unix shell beyond what Make itself needs.

- **macOS:** Apple's Xcode command line tools supply Git, Make and the
  compiler in one install. The Virtualization framework is part of macOS.
  Check that an app signed locally, without an account, may use it.
- **WSL:** the prototype targets Arch Linux. Fred approved a one-time
  package setup on 2026-12-16. See [the package list](packages).
  Keep simplifying setup toward the minimal toolchain goal.

## Portable source

Fred, 2026-12-16: "We will use GitLab to distribute our source code, which should be well
written so it can be compiled and run on a wide variety of hardware hosts and
software rootstocks."

- Write standard C17, following the shared
  [C coding standard](https://github.com/greenermoose/tam-idol/blob/dev/arch/c-coding-standard.md).
  Build without warnings on both GCC and Clang.
- Keep code for one system, such as WSL or macOS, behind a small interface
  in its own files. Everything else is shared.
- Assume nothing about the processor: support x86_64 and ARM64, and take sizes
  and byte order from the language, not from one machine.
- Keep what is specific to Arch in one part of the image recipe, so another
  rootstock can replace it. Arch comes first.
- Claim support only for systems where the demo has been built and run.
