# Tasks

## 1. Measure what is really duplicated

- [ ] 1.1 List every file in `out\Shuttlecraft` that has an identical twin by size and hash; the
      146 `usr\lib\git-core\git-*.exe` at 4,078,341 bytes are known, find the rest
      (`ast-grep.exe`/`sg.exe` was 56 MB each)
- [ ] 1.2 Confirm that 7z flattens the hardlinks and that a fresh unpack of
      `Shuttlecraft-v2.56.1.windows.1.7z` has 146 separate copies on disk
- [ ] 1.3 Record the current numbers: 2,981 MB unpacked, 535 MB packed, `usr\lib\git-core` 595 MB

## 2. The link step

- [ ] 2.1 `scripts/link-git-core.ps1`: `CreateHardLinkW` via `Add-Type`, for each
      `usr\lib\git-core\git-*.exe` and `git.exe`, target `ucrt64\bin\git.exe`; remove the copy
      first, keep it if the link fails, print `linked N, copied M, saved X MB`
- [ ] 2.2 Decide the target binary write-up: link to our `ucrt64\bin\git.exe` (5.1 MB, mimalloc)
      or produce the builtins from our own build first (see open questions)
- [ ] 2.3 Run it after `make shuttlecraft`, after `make install` (robocopy drops hardlinks), and in
      `get-release.ps1` after unpacking
- [ ] 2.4 `Makefile`: `package` reports the smaller archive; `install` runs the step after
      robocopy
- [ ] 2.5 Verify: `git version` equal from `ucrt64\bin`, `usr\lib\git-core` and a dashed builtin;
      `git merge -s recursive` on a real merge; `fsutil hardlink list` shows the links

## 3. Filesystem checks

- [ ] 3.1 ReFS (the D: Dev Drive) — `CreateHardLinkW` works (not run yet)
- [ ] 3.2 NTFS (C:) — works (not run yet)
- [ ] 3.3 exFAT (H:) — fails, and the script falls back to copies with a warning (not run yet)

## 4. The installer

- [ ] 4.1 Read `usr/src/build-extra/installer/install.iss` (`HardlinkOrCopyGit`,
      `MaybeHardlinkDLLFiles`, the uninstall keys) and write down what a Shuttlecraft equivalent
      needs
- [ ] 4.2 Compare the three options with a one-page table: Inno Setup, 7z SFX + PowerShell,
      `tar.zst` with native hardlinks
- [ ] 4.3 Decide, then build one: download to working shell in one step, links in place,
      `install-setup` behaviour offered at the end
- [ ] 4.4 Decide signing: unsigned with a SmartScreen note, or a certificate

## 5. Archive format experiment

- [ ] 5.1 Pack the same tree with `tar.zst` (bsdtar) and compare sizes with the 7z
- [ ] 5.2 Check that bsdtar/7z recreate the hardlinks on extract on NTFS and ReFS
- [ ] 5.3 If it works, switch `package` and `get-release.ps1` (and the release notes' unpack
      instructions)
