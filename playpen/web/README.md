# Tamlinux in a browser tab (trial)

This trial runs the Tamlinux desktop in a web page. The page starts a real
Linux kernel compiled to WebAssembly by
[unkernel](https://github.com/pithings/unkernel), and shows the desktop's
window with [wland](https://github.com/pithings/wland). It serves only this
computer. Nothing here is published or installed.

## What you need

Git, Node 24.20 or later, Chromium 137 or later, about 3 GB of free disk
space and an internet connection for the first build. No root access and no
ARM64 compiler: the build runs inside unkernel's own ARM64 Debian guest.

## Set up a work folder

Choose a new folder outside this repository, called WORK below.

1. From unkernel release `v0.3.0-261211-8c60aa6`, put `unkernel.tgz` and
   `debian.erofs` in `WORK/dl`. Check them against the SHA-256 values that
   the release page lists.
2. In `WORK/npm`, run `npm init -y`, then
   `npm install --ignore-scripts ../dl/unkernel.tgz wland@0.1.0-261208-e72f4c9`.
3. In `WORK/src`, put one `git archive` tar file for `tam-zest` and one for
   each component in `pins.mk`, at its pinned commit. Name them
   `tam-zest.tar`, `libtam.tar` and so on.

## Build and run

Run these in this folder:

    node guest-run.mjs WORK build-guest.sh build 8
    node guest-run.mjs WORK image-base.sh image 4
    node guest-run.mjs WORK image-pack.sh image 8
    node serve.mjs WORK

The first two can run at the same time. Then open <http://localhost:8097/>.

Add `?gl=1` to try the graphics card (it fails for now, see Limits), or `?cpus=1`
to use one processor.

## Check

`node check.mjs WORK` starts its own server, opens the page in a private
headless Chromium, types in the terminal, reports the timings and saves
pictures in `WORK/shots`. The settings at the top of the file add more:
open Chromium in the demo and check its sandbox, use another window size, or
serve at the speed of a home connection.

## Start faster

Mesa compiles its drawing code while the demo runs, which stops the picture
for about three seconds at a time. Save the compiled code from one run, then
pack the image again:

    CHECK_CHROMIUM=209,140,300,460 CHECK_SAVE=WORK/out/shaders.tar \
        node check.mjs WORK
    node guest-run.mjs WORK image-pack.sh image 8

Do this again after changing tam-pane or Mesa. The numbers are where the
check clicks: the Chromium entry in the Go menu, then the text box on the
welcome page.

## Limits

- The guest has no network, so Chromium shows only a local welcome page. A
  web page cannot open ordinary connections. Access to the web needs a relay
  server that somebody runs (unkernel supports the Wisp protocol).
- `?gl=1` fails. tam-pane needs EGL_EXT_image_dma_buf_import, which the
  guest's graphics driver does not have. Drawing is done in software.
- Chromium is Debian's package. The other parts are the pinned sources.
- Everything in the demo is lost when the tab closes.
- Browsers and desktops keep many Meta shortcuts for themselves.
