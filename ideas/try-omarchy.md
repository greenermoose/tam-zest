# Try Omarchy

- **Project:** [Try Omarchy for Mac](https://github.com/omacom/try-omarchy)
  and [for Windows](https://github.com/omacom/try-omarchy-windows)
- **License:** MIT for the launchers; the guest images carry their own
- **Read:** 2026-12-16, their READMEs and design documents. The code has not
  been read and neither app has been run.

## What it is

Two separate apps that run Omarchy in a QEMU virtual machine. The Mac app is
for Apple silicon only and downloads about 3 GB. The Windows launcher is about
10 MB and downloads about 2 GB. Both patch QEMU and its graphics library.

## Ideas

- **Adopt:** a small launcher that hides the virtual machine.
- **Adopt:** build the image by script, and start it in an automated test.
- **Adopt:** fall back to drawing on the processor when graphics acceleration
  is missing.
- **Consider:** a way to move from the trial to a real install.
- **Reject for now:** a patched QEMU. It is a lot to maintain. Measure
  software drawing first.
- **Reject:** publishing ready-made apps and images. We release source only.
- **Reject:** their images, packages and servers.
