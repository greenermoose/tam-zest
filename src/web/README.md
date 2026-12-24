# Tamlinux in a browser tab

`make web` builds a web page that runs the Tamlinux desktop. The page starts
a real Linux kernel compiled to WebAssembly by
[unkernel](https://github.com/pithings/unkernel), and shows the desktop's
window with [wland](https://github.com/pithings/wland). Nothing is published
or installed.

## What you need

Linux with Git, make, curl, tar, Node 24.20 or later and Chromium 137 or
later, about 4 GB of free disk space, 8 GB of memory and an internet
connection for the first build. No root access and no ARM64 compiler: the
build runs inside unkernel's own ARM64 Debian guest.

## Build and try it

From the top of the repository:

    make web
    make web-serve

Then open <http://localhost:8097/>. The server answers only this computer.
`make web` leaves everything the page needs in `build/web/site`. `make
clean` removes it, with all downloads.

Add `?cpus=1` to the address to use one processor, or `?mem=1536` for more
memory.

## Check

    make web-check

This opens the page in a private headless Chromium and fails unless the
desktop appears, typing works, and Chromium opens in the demo with its page
processes sandboxed. It also serves the page at 50 megabits a second and
fails if the desktop takes over 60 seconds or 150 MB. Pictures go to
`build/web/shots`. More settings are at the top of `check.mjs`.

## How it is built

`web.mk` has the steps, and make repeats only those whose inputs changed.

1. Fetch the five components at the commits in `pins.mk`, and unkernel,
   its Debian image and wland at the versions in `src/web/pins.mk`.
   `SHA256SUMS` has their checksums.
2. In one guest, build the components for ARM64 (`guest-build.sh`). In
   another, add Chromium and libraries to Debian (`guest-base.sh`). Debian
   packages come from the archive as it was on the date in
   `src/web/pins.mk`.
3. Run the demo once and save the drawing code that Mesa compiles
   (`check.mjs`). Without it the picture stops for about three seconds at a
   time, at the start and when Chromium opens.
4. Write the disk image (`guest-pack.sh`).

To move to newer Debian packages, change the date. The image includes
Chromium, so do this for security updates. `site/packages.txt` lists what
the image holds.

## Limits

- The guest has no network, so Chromium shows only a local welcome page. A
  web page cannot open ordinary connections. Access to the web needs a relay
  server that somebody runs (unkernel supports the Wisp protocol).
- Everything in the demo is lost when the tab closes.
- Browsers and desktops keep many Meta shortcuts for themselves.
- Drawing is done in software. `?gl=1` tries the graphics card and fails:
  tam-pane needs EGL_EXT_image_dma_buf_import, which the guest's graphics
  driver does not have.
- Chromium is Debian's package. The other parts are the pinned sources.
- A web host must send the two isolation headers in `serve.mjs` and answer
  Range requests.
