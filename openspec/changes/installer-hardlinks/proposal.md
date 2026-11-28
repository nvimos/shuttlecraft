# Proposal

## Why

A Shuttlecraft install is 2,981 MB unpacked (34,983 files), packed into a 535 MB `.7z`. A single
folder accounts for a fifth of it:

| path                    | files | size   |
| ----------------------- | ----: | -----: |
| `usr\lib\git-core`      |   210 | 595 MB |
| of which one binary     |   146 | 568 MB |
| `ucrt64\bin`            |   645 | 1,771 MB |
| `usr\bin`               |   725 | 196 MB |

The 146 files are all exactly 4,078,341 bytes: the same `git.exe`, once per builtin
(`git-add.exe`, `git-merge.exe`, ...). In a Git for Windows install those are hardlinks to
`<arch>\bin\git.exe` and cost 4 MB in total; 7z cannot store NTFS hardlinks, so the archive carries
146 full copies, extraction materializes 146 full copies, and `make install` robocopy-copies them
again. It is not how git is built, it is how it is packed and unpacked.

There is a second, quieter problem in the same folder: `ucrt64\bin\git.exe` is 5,020 KB (our build:
mimalloc, no gettext) while the 146 copies are 3,983 KB (the SDK's stock build), and `usr\bin\git.exe`
is the stock one too. Anything that resolves through `usr\bin` or the dashed names runs a different,
slower git than `cmd\git.exe` and `ucrt64\bin\git.exe`. **Decided: the SDK's git does not ship.**
Every git a user can reach is our optimised build; nothing is left at a stock copy.

Git for Windows' installer already solves both: `installer/install.iss` declares
`CreateHardLinkW@Kernel32.dll` and uses `HardlinkOrCopyGit()` to hardlink each builtin to
`<arch>\bin\git.exe`, `MaybeHardlinkDLLFiles()` for the DLLs next to them, and falls back to
copying `git-wrapper.exe` when a link cannot be made. Hardlinks, not symlinks (decided: the user
does not want symlinks): no elevation, no Developer Mode, and they cannot break when the target is
replaced, as long as both files are on the same volume.

## What Changes

Phase 1, the cheap win, no installer needed:

- **Only our git in the tree (decided).** `ucrt64\bin\git.exe` is the build we compile (mimalloc, no
  gettext, `-march=native` / x86-64-v3). Every other git in the archive — `usr\bin\git.exe`,
  `usr\lib\git-core\git.exe`, the 146 builtins — is replaced by it: the builtins as hardlinks, the
  `usr` copies as hardlinks where possible and copies otherwise. The SDK's stock git (3,983 KB) is
  not shipped at all. The same rule for anything else we build: what we copy in is our optimised
  build, not the SDK's package version.
- A link step after every unpack: for each `usr\lib\git-core\git-*.exe` (and `git.exe`), delete the
  copy and create a hardlink to `$Dest\ucrt64\bin\git.exe` with `CreateHardLinkW` (P/Invoke, the
  same call Inno Setup uses). Fall back to leaving the copy when the link fails (exFAT, other
  volume, no privileges needed but a different filesystem).
- It runs in three places, because the file lands on disk three ways: at the end of
  `make shuttlecraft` (so `out\Shuttlecraft` drops from 2,981 MB to ~2,400 MB and the 7z gets
  smaller), after `make install` (robocopy does not preserve hardlinks), and in `get-release.ps1`
  after unpacking (the path a normal user takes).
- Report what happened: `linked 146 builtins, saved 568 MB`, and how many had to fall back.
- Verify: `git version` from `ucrt64\bin`, `usr\lib\git-core` and the dashed path agree; `git merge
  -s recursive` works; a builtin whose link was replaced by a copy still runs.

Phase 2, the installer the user asked for:

- Investigate what "installer" should mean here, using `build-extra/installer/install.iss` as the
  reference: Inno Setup (`setup.exe` wizard, Add/Remove Programs entry, uninstaller, `/SILENT`,
  hardlinks during install) versus a 7z SFX plus a PowerShell script (`get-release.ps1` plus the
  link step, which is nearly the current flow) versus `tar.zst`/`tar.xz`, whose formats *do* store
  hardlinks, so `bsdtar`/`7z` extract them as links and no post-step is needed.
- Whichever wins, the user-visible flow becomes one thing to run, and it leaves hardlinks behind
  instead of 3 GB of copies.

## Open Questions

- **Root cause, for the record:** the GitHub Actions build did build the optimised git; it just
  never replaced the `usr` copies. `make stage` installs our git with `prefix=/ucrt64` into
  `out/stage-git/ucrt64`, which is copied over `out/Shuttlecraft/ucrt64`, while `usr\bin` and
  `usr\lib\git-core` are filled by build-extra's `release.sh` from the SDK's *installed* git
  package. The fix is decided (replace them with ours); what is left is where in the build to do it
  — after `release.sh`, so `extras` and `package` see the final tree — and confirming which command
  made the user think the shipped build was not optimised (`git version`, a bench run, a dashed
  builtin), so the check in `smoke.sh` covers that case too.
- **The 33 KB wrappers:** `ucrt64\share\git\git-wrapper.exe` exists, and `cmd\git.exe`,
  `cmd\git-receive-pack.exe` and `cmd\git-upload-pack.exe` are copies of it. Git for Windows copies
  the wrapper for non-builtins and hardlinks the builtins; do those three also become links?
- **Archive format:** is switching the release from `.7z` to `tar.zst` acceptable? It would store
  the links natively and shrink the download, but `get-release.ps1` would unpack with bsdtar instead
  of 7z, and Windows Explorer no longer opens it.
- **Inno Setup or script?** Inno gives a wizard, an uninstaller and App/Remove Programs presence,
  but needs Windows to run the build, signing, and it re-implements what `install-setup.ps1` does.
  A script keeps one code path. Which one is "the installer"?
- **Code signing:** an unsigned `setup.exe` gets SmartScreen warnings and, with more `.exe` files
  under `usr\bin`, Defender already treats the folder as suspicious (see `defender-exclusions`).
  Is there a certificate, or do we ship unsigned and document it?
- **Hardlinks on ReFS:** the Dev Drive is ReFS and the checks above were reasoned, not run. Confirm
  `CreateHardLinkW` on ReFS, and decide the fallback on exFAT (`A:\applications` is not exFAT, but
  `H:` is), where hardlinks do not exist.
- **Is 3 GB even the right target?** 1.77 GB of the tree is the tool set, not git; if size matters,
  `trim-tools` and a "core archive + optional tools" split may be worth more than link tricks.

## Capabilities

### New Capabilities
- `install-without-duplicates`: every copy of a binary that is really the same binary is a hardlink
  after unpack and after install, with a copy fallback and a report of what was saved.
- `one-step-install`: one command or one `setup.exe` takes a user from a download to a working
  Shuttlecraft, install-setup included.

## Impact

- `scripts/`: a `link-git-core.ps1` (or a shared helper used by the next two).
- `Makefile`: link step in `shuttlecraft` and `install`; `package` reports the new size; `stage`
  stops leaving the SDK's git in `usr` (overwrite after `release.sh` or install ours into `usr`
  directly).
- `scripts/get-release.ps1`: link step after unpacking.
- `scripts/install-setup.ps1`: calls the same helper when run against an install.
- Maybe `release.yml` and the release notes: archive name, format and size.
- Investigates `usr/src/build-extra/installer/install.iss` (`HardlinkOrCopyGit`,
  `MaybeHardlinkDLLFiles`) as the reference implementation.

## Decisions (2026-12-12)

These replace the plan above where they differ.

- **Link identical files to each other, not the builtins to `ucrt64\bin\git.exe`.** The premise was
  wrong: the 150 names in `usr\lib\git-core` and `usr\bin` are the MSYS (POSIX) git, which imports
  `msys-2.0.dll`, not copies of our native git. Linking them to ours would change what runs.
  `scripts/link-duplicates.ps1` links only `.exe`/`.dll` files of 100 KB or more with the same
  SHA-256. Measured on the 2026-11-28 build: 218 links, 720 MB saved, 2,656 MB to 1,935 MB for the
  program folders.
- **Hardlinks**, no symlinks: no elevation, no Developer Mode.
- **Robocopy and `cp` write through a hardlink** (tested: one changed file left both names with
  wrong content), so `-Unlink` turns links back into copies before `install`, `extras` and
  `extras-go-cargo`. 7z replaces files and needs nothing.
- **The installer is the script**: `get-release.ps1` unpacks, links, and with `-Setup` runs
  `install-setup.ps1`. No Inno Setup (needs signing, duplicates `install-setup.ps1`) and no
  `tar.zst` (the link step already gets the disk space back; the archive format stays).

| option | links | new code | signing |
|---|---|---|---|
| 7z + PowerShell (chosen) | after unpack | one script | none |
| Inno Setup | during install | installer and uninstaller | SmartScreen without |
| `tar.zst` | stored in archive | switch both ends | none |
