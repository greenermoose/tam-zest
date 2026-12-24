# Dependencies

## On the visitor's computer

- **Git and make**, to get the source and start the build.
- **Node 24.20 or later**, for `make` and `make check`. unkernel needs it.
- **curl, tar and sha256sum**, to download and check.
- **clang and lld**, only for `make`: they compile for ARM64 Linux on any
  computer. A system's usual linker writes programs only for its own kind.
- **A C compiler**, for the web server.
- **Lua 5.5, pkg-config, wayland-scanner and tic**, only for `make`: the
  components' own builds run them. Homebrew has no wayland-scanner for
  macOS, so make compiles it from Wayland's source where there is none.
- **llvm-ar**, only on macOS: Apple's `ar` cannot index Linux object files.
  Homebrew's lld brings it.
- **Chromium or Chrome**, only for `make` and `make check`.
- **make 3.81 or later**. macOS still has 3.81. It does not know the word
  `private`, which tam-pane's Makefile uses, so src/demo.mk removes the word
  as it hands that file to make.
- **A browser** with WebAssembly JSPI, to see the demo.

## Downloaded, at pinned versions

- **unkernel**: the kernel as WebAssembly, its loader and a base disk image
  (`src/web/pins.mk`, `SHA256SUMS`).
- **wland**: the page's Wayland compositor (the same files).
- **libtam, tam-atom, tam-pane, tam-last and tam-twig**: Tamlinux sources
  (`pins.mk`).
- **xterm.js 6.0.0** and its fit add-on: draw the console. MIT license.
- **Alpine 3.24 packages** (`image.lock`, `build.lock`): Chromium, Mesa and
  the libraries that the Tamlinux programs use, and the headers to compile
  them with. `site/packages.txt` lists what a build holds.
- **erofs-utils 1.9**: its `mkfs.erofs` writes the disk image.

The audits for the older virtual machine trials are in
[the last commit that had them](https://github.com/greenermoose/tam-zest/blob/dc66f48/arch/dependencies.md).
