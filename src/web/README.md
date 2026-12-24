# Tamlinux in a browser tab

`make` builds a web page that runs Tamlinux. The page starts a real Linux
kernel compiled to WebAssembly by
[unkernel](https://github.com/pithings/unkernel) and shows its console with
[xterm.js](https://xtermjs.org). `tam-desktop` starts the desktop there, and
[wland](https://github.com/pithings/wland) shows its window. Nothing is
installed.

## What you need

Linux with the tools that the main `README` lists, about 4 GB of free
disk space, 8 GB of memory and an internet connection for the first build.
No root access. Chromium must be 137 or later.

## Build and try it

From the top of the repository:

    make
    make serve

Then open <http://localhost:8097/>. The server answers only this computer.
`make` leaves everything the page needs in `build/web/site`. `make clean`
removes it, with all downloads.

If port 8097 is in use, add another: `make serve PORT=8098`.

Add `?cpus=1` to the address to use one processor, or `?mem=1536` for more
memory.

## Try it without building

    make try

This downloads a ready-made demo of about 400 MB, checks it against the
checksum in `src/web/pins.mk` and serves it at <http://localhost:8097/>. The
next run skips the download. It needs only make, a C compiler, curl and tar.
No ready-made demo has been published yet, so for now the command says so and
stops.

To make that file, commit everything, run `make`, `make check` and
`make pack`, then publish `build/web/tamlinux-web.tar`. Put its address
and checksum in `src/web/pins.mk`. Give each new file a new address, because
older clones expect the old checksum. `SOURCES.txt` in the file names the
sources.

## Check

    make check

This opens the page in a private headless Chromium. It types at the console
prompt, starts the desktop, types and clicks the tag buttons there, and opens
Chromium, whose page processes must be sandboxed. Then it leaves the desktop,
uses the prompt again and starts the desktop a second time. It runs every other
program with `--version` and opens each one, terminal programs at the console
prompt and window programs on the desktop (`check-programs.mjs`).

At the same time it serves the page at 50 megabits a second. The prompt must
come within 10 seconds, and the desktop within 60 seconds and 150 MB. It also
tests the web server by itself, and `make try` with a small stand-in file.
Pictures go to `build/web/shots`. More settings are at the top of `check.mjs`.

## How it is built

`web.mk` has the steps, and make repeats only those whose inputs changed.

1. Fetch the Tamlinux components at the commits in `pins.mk`, and unkernel,
   its Alpine image, wland and xterm.js at the versions in `src/web/pins.mk`.
   `SHA256SUMS` has their checksums. Fetch the Alpine packages that
   `image.lock` and `build.lock` name, with a checksum for each, and the
   source of mkfs.erofs, because Alpine's own cannot write zstd images.
2. Compile the components for ARM64 with clang and lld (`src/demo.mk`),
   against Alpine's headers and libraries. The next build compiles only what
   changed. The programs beside the desktop's own are installed by their own
   `make install` into one folder, which `guest-pack.sh` copies into the image.
3. In a guest that unkernel runs, add Chromium, libraries and wland's relay
   to Alpine (`guest-base.sh`). The guest uses no network.
4. Run the demo once and save the drawing code that Mesa compiles
   (`check.mjs`). Without it the picture stops for about three seconds at a
   time, at the start and when Chromium opens.
5. Write the disk image (`guest-pack.sh`).

## Alpine packages

    make lock

This moves both lock files to the newest packages in Alpine 3.24. The image
includes Chromium, so do this for security updates, then run `make` and
`make check`. `site/packages.txt` lists what the image holds.

Alpine deletes a package when a newer version replaces it. An older checkout
can therefore fail to fetch one. Either run `make lock`, or put the missing
file in `build/web/apk` from a copy. `apks_kept` in `pins.mk` can name a
second archive to try.

## Limits

- The page needs Chrome or Edge 137, Firefox 153, Safari 27, or a later
  version. Other browsers get a message that says so.
- The guest has no network, so Chromium shows only a local welcome page. A
  web page cannot open ordinary connections. Access to the web needs a relay
  server that somebody runs (unkernel supports the Wisp protocol).
- Everything in the demo is lost when the tab closes.
- Browsers and desktops keep many Meta shortcuts for themselves.
- Drawing is done in software. `?gl=1` tries the graphics card and fails:
  tam-pane needs EGL_EXT_image_dma_buf_import, which the guest's graphics
  driver does not have.
- Chromium is Alpine's package. The Tamlinux programs are built from the
  pinned sources.
- The kernel has no virtual terminals (`/dev/tty1`), and the image has no
  login manager. The installed `tam-desktop` needs both, so the demo has its
  own.
- Alpine starts with BusyBox init, as unkernel's image does, and not with the
  OpenRC of a Tamlinux installation.
- A web host must answer Range requests. It should send the two isolation
  headers in `serve.c`. If it cannot, `isolate.js` adds them in the browser.
  Without them the demo still runs, on one processor and more slowly.
