# P03 — Mac app

- **Phase:** PH03
- **Status:** Not started. Follows the WSL trial.
- **Versions:** 0.3.0 to 0.3.2. No Tamlinux version is assigned yet.

## Goal

Someone with a C build chain on a Mac clones the repository, runs `make` and `make install`, opens the
app and sees Tamlinux. We publish the source, not the app.

## Slice 7 — First window (0.3.0, open; needs Fred's Mac)

Build the app in C and Objective-C with Apple's Virtualization framework on an M1 MacBook Pro with
16 GB of memory and macOS 27. Any stock ARM64 Linux image will do to prove the
window, keyboard, pointer and scaling. Build and install it with `make` and
`make install`, as [building.md](../arch/building.md) says, with no developer
account.

Because `make` builds for the Mac it runs on, one source should serve Intel
and Apple silicon. Settle whether it can. Keep two only if one cannot meet
the [key criteria](../arch/key-criteria.md). Call Intel untested until an Intel
Mac running macOS 13 or later is found. An agent can write the code and build
script without the Mac, but must not claim that it works.

## Slice 8 — Tamlinux on ARM64 (0.3.1, open)

Choose an ARM64 base and record why. Build every component in the `tamlinux`
repository's `components.lock` there, starting with `libtam` and `tam-pane`,
and list each failure. Grow in `tam-bud` and `rootstocks.json` in `tamlinux`
must accept the new architecture. Then make the slice 3 recipe work
for ARM64. Split this slice by component group. Emulation is fine for
compiling; judge speed only on the Mac.

## Slice 9 — Mac trial and source release (0.3.2, open; needs Fred)

Repeat the desktop checks and unaided newcomer trial on macOS.

## Acceptance

On Apple silicon, build and install from a fresh clone with only the README.
Verify desktop input, shutdown, relaunch and removal. Measure each
[key criterion](../arch/key-criteria.md) and bring any miss to Fred.
A newcomer must complete the trial without help. State whether Intel
Mac support has been tested.

## Dependencies

Apple's Virtualization framework if it passes slice 7, otherwise QEMU.

## Risks

- **ARM64 is a port** of every component and may take long.
- **Apple may limit the Virtualization framework to apps signed with an
  account.** Check this first in slice 7, using an app signed locally.

## Open points

- One Mac source or two. Slice 7 settles it.
- Which Tamlinux version carries the Mac app. Fred decides.
