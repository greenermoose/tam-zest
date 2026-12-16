# P02 — Windows app

- **Phase:** PH02
- **Status:** Not started. Waits for P01.
- **Versions:** 0.2.0 to 0.2.2. This completes Tamlinux 0.8.6.

## Goal

Someone with a C build chain on Windows clones the repository, runs `make` and `make install`, opens
the app and sees Tamlinux. We publish the source, not the app.

## Slice 4 — Design and app (0.2.0, open)

Write one page in `arch/` covering the build tools, the output of `make`, the
app's screens, the wording of every prompt and error, the installed files and
removal. Check it against each [key criterion](../arch/key-criteria.md). Use
"Get a zest for Tamlinux" as the headline. Write it in C. Choose
which Windows build chains to support, and how the virtual machine program
arrives without the user installing it
([options](../arch/building.md#the-virtual-machine-program-on-windows)).

Then write the app and the Windows side of `make`, `make install`, `make test`
and `make uninstall` as [building.md](../arch/building.md) says. Include the
check for the Windows hypervisor feature, and carrying on after a restart.

Build from Linux too, so that agents can test it.

**Done when** the app builds from Linux by script, and the missing-tool,
resumed-build, damaged-file, install and removal paths pass automated tests.
Say plainly that building on Windows itself is untested until slice 5.

## Slice 5 — Windows trial (0.2.1, open; needs Fred)

On a Windows 11 Home laptop with a Core i3-1215U and 8 GB of memory, Fred
follows `README` from a fresh clone: set up the build tools, run `make` and
`make install`, and open the app. Windows must keep starting normally. Fred
approves turning on the Windows feature and the restart, with the undo written
down first. Record steps, prompts, warnings, times, amount fetched, disk space,
memory and responsiveness. Fix and repeat, then try `make uninstall`.

## Slice 6 — Newcomer trial and source release (0.2.2, open; needs Fred)

Give one newcomer only the repository link. Fix what stops them. Fred gives
separate Package, Test, Run and Release words. A release is tagged source
code.

## Acceptance

- `make` and `make install` from a fresh clone on Windows, following only
  `README`, give a working demo.
- Every key criterion is measured on Windows 11. Fred accepts any miss.
- A newcomer reaches the desktop and removes the demo without help.
- Removal leaves only what `make uninstall` said it would leave.

## Dependencies

A C build chain on Windows. A virtual machine program that `make` supplies,
probably QEMU.

## Risks

- **Windows has no build chain of its own.** Getting one is the biggest hassle
  left. Find the shortest way and test it on a computer without one.
- **Windows 11 Home may not offer the hypervisor feature.** Check Microsoft's
  documentation in slice 4 and the laptop in slice 5.
- **An 8 GB laptop may be tight,** above all while building. Measure memory in
  P01 first.
- **Sources move.** Arch packages change daily, so a recipe that works today
  can fail later. Pin what we can and test the recipe regularly.

## Open points

None.
