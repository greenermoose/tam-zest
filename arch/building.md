# Building

## Commands

| Command | Result |
| --- | --- |
| `make` | Builds the demo from pinned sources into `build/web/site`. |
| `make serve` | Serves it at <http://localhost:8097/>, to this computer only. |
| `make try` | Downloads a ready-made build, checks it and serves it. |
| `make check` | Tests the demo in a private headless Chromium. |
| `make pack` | Makes the file that `make try` downloads. |
| `make clean` | Removes `build/`, with all downloads. |

There is no `make install`, because the demo installs nothing.

## Rules

- Write only inside the checkout. Need no administrator rights.
- Pin everything that is downloaded, by commit or by checksum.
- Name a missing tool before starting. Keep finished work, so that a second
  `make` after a failure carries on.
- The repository holds source only. The one exception is the ready-made
  build for `make try`: Fred allowed a hosted disk image on 2026-12-23, and on
  2026-12-24 said that this covers the WebAssembly files too. Publish the exact
  sources and build steps beside it.

## Source code

- Programs for the guest are C17, following the shared
  [C coding standard](https://github.com/greenermoose/tam-idol/blob/dev/arch/c-coding-standard.md).
- The web server is C17 without compiler extensions, so that it also compiles
  on macOS and Windows. Visitors who run `make try` need no Node.
- The page and the build driver are JavaScript, because the browser and
  unkernel need it. `make` and `make check` need Node.
- Compile with clang and lld, not inside the guest. The same work took about
  ten minutes in the guest, which translates every instruction, and takes
  about 20 seconds outside it.
- Claim support only for systems where the demo has been built or run.
