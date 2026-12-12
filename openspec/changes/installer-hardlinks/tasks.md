# Tasks

## 1. Measure what is really duplicated

- [x] 1.1 Duplicates by size and hash: 715-720 MB, of it 580 MB the MSYS git under 150 names
- [x] 1.2 An installed release holds separate copies (the MSYS `git-add.exe` had one name)
- [x] 1.3 Installed 2026-11-28 build: 2,981 MB, 33,180 files

## 2. The link step

- [x] 2.1 `scripts/link-duplicates.ps1` (link, `-Unlink`)
- [x] 2.2 Target: identical files only (see Decisions)
- [x] 2.3 Run by `make shuttlecraft`, `make install` and `get-release.ps1`
- [x] 2.4 `package` ships the script; the archive itself is unchanged
- [x] 2.5 Tested on a copy of the installed tree: versions unchanged, native git merges, second run
      links nothing, `-Unlink` and relink

## 3. Filesystem checks

- [ ] 3.1 ReFS: not run, the D: Dev Drive was not mounted
- [x] 3.2 NTFS (C:) works
- [x] 3.3 exFAT (H:) keeps the copies and warns

## 4. The installer

- [x] 4.2 Options compared, 4.3 script chosen, 4.4 no signing needed (see Decisions)

## 5. Follow-up tests (not run)

- [ ] 5.1 `make shuttlecraft`, then `make smoke` on the linked tree (needs D:)
- [ ] 5.2 `make install` twice over the same folder, then `make smoke SMOKE_DIR=<DEST>` (changes an
      installed folder)
- [ ] 5.3 `get-release.ps1 -Setup` against a published release that carries the script (changes the
      user PATH)
- [ ] 5.4 `git merge` with the MSYS `usr\lib\git-core\git.exe` ends in "fatal: stash failed" with
      and without links, on a `git init` repo with `init.templateDir=`: find out why
