## Goal

Do the next ready slice for [tam-zest](/home/fred/Code/tamlinux/tam-zest): **BD03 — tam-stem's Lua commands on ARM64**, as defined in [P05-browser-demo.md](/home/fred/Code/tamlinux/tam-zest/plans/P05-browser-demo.md:76). BD01 (0.5.0) and BD02 (0.5.1) are done; BD04 needs BD03, so BD03 is first ready. It does not hold up Tamlinux 0.8.11, and BD07/BD08 still wait for Fred.

## Success criteria

- On ARM64, the changed Lua files read a file's size, type and owner correctly and refuse a symbolic link where they should (P05's BD03 checks).
- x86-64 behaviour is unchanged: [tam-stem](/home/fred/Code/tamlinux/tam-stem)'s `make test` passes there.
- BD03's entry in P05 names the fixing commit(s); BD04 becomes the next ready slice.

## Key decisions

- **The centre of the fix is libtam, not only tam-stem — a correction to P05.** P05 says BD03 changes tam-stem, but the files it names get `stat` from [tam.posix](/home/fred/Code/tamlinux/libtam/lua/tam/posix.lua:28) (`local P = require("tam.posix")`), whose `struct stat` layout and `O_DIRECTORY`/`O_NOFOLLOW` values ([posix.lua](/home/fred/Code/tamlinux/libtam/lua/tam/posix.lua:172)) are x86-64. Fixing only tam-stem would leave the shared stat wrong. So this slice claims paths in libtam too, and records commits from both repos in P05. Flagged here for Fred's review before `go`.
- **Branch on `ffi.arch` in each declaration site.** `arm64` gets the values from the guest's Alpine musl headers ([stat.h](/home/fred/Code/tamlinux/tam-zest/build/web/sysroot/usr/include/bits/stat.h:1): `mode`/`nlink` before `uid`/`gid`, `__pad` after `st_rdev`; [fcntl.h](/home/fred/Code/tamlinux/tam-zest/build/web/sysroot/usr/include/bits/fcntl.h:10): `O_DIRECTORY` 0x4000, `O_NOFOLLOW` 0x8000). The x64 path stays byte-identical to today. Rejected: detecting arch some other way — `ffi.arch` is what P05 prescribes and what tam-moon exposes in the guest.
- **Delete local flag copies where a shared one exists.** [browser_policy.lua](/home/fred/Code/tam-stem/src/desktop/native/browser_policy.lua:53), [pam-transaction.lua](/home/fred/Code/tam-stem/src/desktop/native/pam-transaction.lua:55) and [native_recovery.lua](/home/fred/Code/tam-stem/src/desktop/native/defaults/native_recovery.lua:44) each hardcode `O_DIRECTORY = 0x10000`; they use `P.O_DIRECTORY` from tam.posix instead, so the values live in one place.
- **Audit all 25 `ffi.cdef` files in tam-stem, change only the arch-sensitive ones.** Most declare things with no arch variance (realpath, timespec, pollfd). Each file gets a recorded verdict: changed, or reviewed-and-unchanged with the reason.
- **tam-zest records only.** No image change and no VERSION bump in tam-zest (that lands with BD04); P05's BD03 status, WHATNOW's NEXT and the ROADMAP progress line are updated there.

## Steps

1. **Claim paths** with `tam-work begin` in each clone: libtam (`lua/tam/posix.lua`, its tests, VERSION), tam-stem (the named files, VERSION, work/), tam-zest (P05, ROADMAP, WHATNOW). Read the [Lua module standard](/home/fred/Code/tamlinux/tamlinux-private/agent/docs/agent-guides/lua-modules.md) before editing Lua. Recheck free versions (tam-stem is at 0.3.16, libtam at 0.35.0).
2. **Fix [tam.posix](/home/fred/Code/tamlinux/libtam/lua/tam/posix.lua:28):** select the `struct stat` cdef and the `O_DIRECTORY`/`O_NOFOLLOW` values by `ffi.arch` (`arm64` vs default x64). Note aarch64 musl and glibc layouts agree on the offsets of the fields this module reads, so one arm64 layout serves both.
3. **Fix tam-stem's own declarations:** [tam-browser-command](/home/fred/Code/tamlinux/tam-stem/src/commands/tam-browser-command/tam-browser-command:8)'s `tbc_stat` gets the arm64 layout; the three native files drop their local flag constants for `P.O_*`. Then the audit of the remaining `ffi.cdef` files (tam-dns, tam-fleet, tam-theme-set-templates' dirent/statx, tests), changing only those with arch-varying layouts or constants.
4. **Bump versions and test on x86-64:** tam-stem and libtam at their next free patch versions; tam-stem `make test`, libtam's tests.
5. **Verify in the demo guest:** stage the changed files into the ARM64 guest (minimal staging for this check only — wholesale command inclusion stays BD04's work), and confirm each changed file reads size/type/owner correctly and refuses a symlink where it should. Read guest output in pieces under 64 kB ([WHATNOW](/home/fred/Code/tamlinux/tam-zest/work/WHATNOW:71)).
6. **Commit and record:** libtam and tam-stem commits on `dev` (push `dev` only); a work record in tam-stem's `work/`; in tam-zest, BD03 marked done naming those commits, WHATNOW's NEXT becomes BD04. No tamlinux-private report (per the next-work-slice runbook for repository slices).

## Validation plan

- tam-stem `make test` and libtam tests pass on x86-64 (bosgame) — highest-risk step is the guest check, since only it proves the arm64 branch; a wrong layout reads garbage silently rather than failing.
- Guest check per P05: correct size/type/owner and symlink refusal for each changed file.
- `git status` clean outside claimed paths in all three repos before committing.

## Risks / open questions

- **P05's scope wording** ("changes tam-stem") contradicts the libtam evidence above; the plan follows the evidence. Fred can overrule at review.
- The x64 path must not move: any behaviour change there fails tam-stem's existing tests, which is the guard.
- Noted, not blocking: `fred-tamlinux-status --check` reports stale records in tamlinux-private. Repository slices don't touch those records, so BD03 proceeds; reconciling them is separate work.
