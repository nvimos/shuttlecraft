# Tasks

## 1. Measure what is really duplicated

- [x] 1.1 Duplicates by size and hash: 715-720 MB, of it 580 MB the MSYS git under 150 names
- [x] 1.2 An installed release holds separate copies (the MSYS `git-add.exe` had one name)
- [x] 1.3 Installed 2026-11-28 build: 2,981 MB, 33,180 files

## 2. The link step

- [x] 2.1 `scripts/link-git-core.ps1`: `CreateHardLinkW` via `Add-Type`, for each
      `usr\lib\git-core\git-*.exe` and `git.exe`, target `ucrt64\bin\git.exe`; remove the copy
      first, keep it if the link fails, print `linked N, copied M, saved X MB`
- [x] 2.2 Replace every git copy with ours (decided): `ucrt64\bin\git.exe` stays the target;
      `usr\bin\git.exe`, `usr\lib\git-core\git.exe` and the 146 builtins become it, hardlinked
      where possible and copied otherwise. No SDK-built git is left in the tree
- [x] 2.3 Do the replacement after `release.sh` has filled `usr` (so `extras`, `package` and the
      archive see the final tree) and confirm which command showed the user a non-optimised build
- [x] 2.4 Run it after `make shuttlecraft`, after `make install` (robocopy drops hardlinks), and in
      `get-release.ps1` after unpacking
- [x] 2.5 `Makefile`: `package` reports the smaller archive; `install` runs the step after
      robocopy
- [x] 2.6 (CI run 49047846937: version, merge and link checks passed) Verify: `git version` equal from `ucrt64\bin`, `usr\lib\git-core` and a dashed builtin;
      `git merge -s recursive` on a real merge; `fsutil hardlink list` shows the links
- [x] 2.7 Add the same check to `scripts/smoke.sh`: every `git.exe` in the tree has the same
      SHA-256 as `ucrt64\bin\git.exe`, so a stock copy cannot come back unnoticed

2.1 is done by `scripts/link-duplicates.ps1` after `scripts/replace-stock-git.ps1` has copied ours over
the stock files (2026-12-13). 2.5 needed no change: `package` prints the archive's size, and `install`
already links after robocopy. 2.6 needs a built tree.

## 3. Filesystem checks

- [x] 3.1 ReFS (D:) works: linked and unlinked three copies (2026-12-13)
- [x] 3.2 NTFS (C:) works
- [x] 3.3 exFAT (H:) keeps the copies and warns

## 4. The installer

- [x] 4.2 Options compared, 4.3 script chosen, 4.4 no signing needed (see Decisions)

## 5. Follow-up tests (not run)

- [x] 5.1 The smoke test on a linked tree: run 51450644820, after `get-release.ps1` linked it
- [ ] 5.2 `make install` twice over the same folder, then `make check-build check_dir=<DEST>` (changes an
      installed folder)
- [ ] 5.3 `get-release.ps1 -Setup` against a published release that carries the script (changes the
      user PATH)
- [x] 5.4 (closed: that git is no longer shipped, and a real merge passes in CI) `git merge` with the MSYS `usr\lib\git-core\git.exe` ends in "fatal: stash failed" with
      and without links, on a `git init` repo with `init.templateDir=`: find out why
