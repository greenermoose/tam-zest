# P06 — BD03: tam-stem's Lua commands on ARM64

**Status** Done 2026-12-24: libtam 0.35.1 `f51ee68`, tam-stem 0.3.17
`2c80027` (record: [W31](../work/W31-arm64-lua)). Supports slice BD03 of
[P05](P05-browser-demo.md#bd03--tam-stems-lua-commands-on-arm64-in-tam-stem).
Reviewed 2026-12-24 against libtam 0.35.0 and tam-stem 0.3.16.

## Goal

On ARM64, tam-stem's Lua files read a file's size, type and owner correctly,
and refuse a symbolic link where they should. Nothing changes on x86-64.

## What is wrong today

Tried in the demo's ARM64 guest on 2026-12-24:

- `tam.posix`, in libtam, has the x86-64 `struct stat`. For a file of user
  1234 and group 567 it gives user 567 and group 0, and says that the file is
  not a file. Most of tam-stem reads files through it, so **the main fix is in
  libtam**. P05 names only tam-stem.
- The x86-64 `O_NOFOLLOW` (0x20000) opens a symbolic link without an error.
- The x86-64 `O_DIRECTORY` (0x10000) fails on a folder with "Invalid argument".
  The code that syncs folders ignores that, so the sync is silently skipped.

## The right values for ARM64

musl and glibc agree on these offsets.

    st_dev      8 bytes, at 0      st_rdev     8 bytes, at 32
    st_ino      8 bytes, at 8      (padding)   8 bytes, at 40
    st_mode     4 bytes, at 16     st_size     8 bytes, at 48
    st_nlink    4 bytes, at 20     st_blksize  4 bytes, at 56
    st_uid      4 bytes, at 24     (padding)   4 bytes, at 60
    st_gid      4 bytes, at 28     st_blocks   8 bytes, at 64

Then come three `struct timespec` at 72, 88 and 104, and 8 spare bytes. The
whole is 128 bytes; on x86-64 it is 144. `O_DIRECTORY` is 0x4000 and
`O_NOFOLLOW` is 0x8000. The other `O_` values in use are the same on both.

**Changing the order is not enough.** `st_nlink` and `st_blksize` are 4 bytes
here and 8 on x86-64, so the `nlink_t` and `blksize_t` typedefs must change
too. With the new order and the old widths, the guest read the owner as 0,
which is root. Code that checks for root's files would then trust any file.

## Files to change

| File | Change |
| --- | --- |
| libtam `lua/tam/posix.lua` | Choose the two typedefs, `struct stat`, `O_DIRECTORY` and `O_NOFOLLOW` by `ffi.arch`: `x64` or `arm64`. Stop with a plain error on any other. |
| tam-stem `src/commands/tam-browser-command/tam-browser-command` | The same choice for its own `struct tbc_stat`. It loads no libtam module, so keep it that way. |
| tam-stem `src/desktop/native/browser_policy.lua` | Use `P.O_DIRECTORY` and `P.O_NOFOLLOW`. |
| tam-stem `src/desktop/native/defaults/native_recovery.lua` | The same. |
| tam-stem `src/desktop/native/pam-transaction.lua` | Use `P.O_DIRECTORY`. |
| tam-stem `src/desktop/native/defaults/convert.lua` | Use `P.O_NOFOLLOW` for the bare `0x20000` in the call that opens the lock (line 429). P05 does not list this file. |

`tam.posix` already has both names, so the new tam-stem also works with an
older libtam on x86-64.

`ffi.cdef` appears in 38 files of tam-stem: 19 it ships or builds with, and 19
tests. The review found nothing to change in the other 14 of the first 19.
Their structures (`dirent`, `statx`, `passwd`, `termios`, `pollfd`,
`timespec`, `signalfd_siginfo`) are the same on both. In the tests it only
searched for `struct stat` and the two flags, and found neither. Read the
tests once and record the result.

## Steps

1. Run `make test` in libtam and tam-stem before any change, and note any
   failure that is already there. Run them outside an agent sandbox. They read
   the whole tree, so hold the checkout with `--exclusive` or agree the time.
2. **libtam**, next free patch version. Claim `lua/tam/posix.lua`, `tests`,
   `Makefile`, `VERSION`, `include/tam.h`, `man/man3`, `ROADMAP.md` and `work`.
   The version is also in `tam.h` and in every man page.
   Add a small Lua test that needs only `tam.posix`. It compares size, mode,
   owner, group and time with what `stat -c` prints, for a file whose owner and
   group differ when it runs as root. It checks that `O_NOFOLLOW` refuses a
   link, and that `O_DIRECTORY` opens a folder and refuses a file.
   `make test-lua` runs it, and so does step 4.
3. **tam-stem**, next free patch version. Claim the five files above,
   `VERSION`, `ROADMAP.md` and `work`. Make the changes.
4. **Check in the guest**, as below, before committing either one.
5. Commit both on `dev` and push `dev`, libtam first. Each gets its own work
   record and WHATNOW.
6. **tam-zest**, records only, with no new version. In P05, correct BD03's Work
   line, mark it done and name both commits. Add the facts for BD04 below.
   Update WHATNOW and ROADMAP, and write a work record.

## Checking in the guest

This needs no new disk image and takes a few seconds. `src/web/guest-run.mjs`
runs a shell script as root in the ARM64 guest. After a `make`, prepare a
temporary folder that holds:

- `node_modules`, a link to `build/web/node_modules`
- `dl`, a copy of `build/web/dl` (a link does not mount)
- `out`, which the guest sees as `/mnt/out`. Put in it `usr` from
  `build/web/out/extra`, `libtam/lua`, `tam-stem/src` and the new test. Keep
  libtam and tam-stem side by side: some tam-stem files set their own module
  path and look for `../libtam/lua`, whatever `LUA_PATH` says.

Then, from tam-zest:

    node src/web/guest-run.mjs FOLDER SCRIPT bd03 2

In the script, set `LUA_CPATH` to `/mnt/out/usr/lib/lua/5.5/?.so` and
`LUA_PATH` to `/mnt/out/libtam/lua/?.lua`, and run files with
`/mnt/out/usr/bin/tam-moon`. The guest has no command named `lua`.

The review ran this with trial changes to a copy, and the checks below that
name tam-stem's files gave the results they ask for. Before the changes,
`tam-browser-command` said "desktop entry is unavailable".

## Done when

- `make test` passes in libtam and tam-stem on x86-64, and `make check-man` in
  libtam.
- In the guest, the new libtam test passes. It fails there with the old
  `posix.lua`, which shows that it tests the right thing.
- In the guest, as root:
  - `tam-browser-command x.desktop` prints the command of a desktop entry made
    for the test, with `XDG_DATA_HOME` set to its folder.
  - `read` in `native_recovery.lua` reads a file of root's and refuses a link
    to it.
  - `convert.lua plan` says "cannot open lock" when
    `/run/lock/tamlinux-native-defaults.lock` is a symbolic link.
  - `browser_policy.lua --check` and `pam-transaction.lua` start and give their
    own messages, not a Lua error. The guest has none of the files they manage,
    and the new libtam test covers the flags they use.
- No x86-64 value of the two flags is left in tam-stem's Lua files.
- Both fixes are on `dev`, and BD03 in P05 names both commits.

## Facts for BD04

- `pins.mk` takes its commits from `components.lock`, whose libtam is older
  than this fix. BD04 must pin the fixed libtam and say why, as it does for
  tam-moon.
- The image does not hold libtam's Lua modules yet. tam-stem looks for them in
  `/usr/share/tamlinux/lua`. `src/demo.mk` must also run libtam's
  `install-lua`.
- `tam.re` needs the PCRE2 library (`libpcre2-8.so`), which the bare guest does
  not have. Check that the image does.

## Risks

- A wrong layout gives wrong answers and no error. Only the guest check shows
  it, so do not mark BD03 done without it.
- Every Lua tool that uses `tam.posix` gets the libtam change. The x86-64
  declarations must stay exactly as they are.

## Not part of this slice

About ten Lua scripts in tam-twig also declare `struct stat` themselves. None
is in the demo, and BD04 covers only tam-stem.
