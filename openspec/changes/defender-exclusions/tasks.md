# Tasks

## 1. Port the exclusion logic

- [ ] 1.1 Take the two lists from `gitbash-optimize/defender-exclusions.ps1` (paths, processes)
      verbatim and make them `$Dest`-relative, dropping the `C:\Program Files\Git` and workspace
      entries
- [ ] 1.2 `-Defender` switch in `scripts/install-setup.ps1`, with the elevation check and the
      `-WhatIf` print-only path (same style as the PATH diff already there)
- [ ] 1.3 `-Uninstall` removes the same entries with `Remove-MpPreference`
- [ ] 1.4 Print `Get-MpPreference` (or the added entries) afterwards, as the old script does

## 2. Wiring

- [ ] 2.1 `Makefile`: `install-setup` passes the switch when `DEFENDER=1`
- [ ] 2.2 `Makefile`: `uninstall-setup` removes them
- [ ] 2.3 Decide whether `-Uninstall` only removes entries recorded in
      `$Dest\etc\defender-exclusions.txt` (ownership) or removes them blind

## 3. Docs and checks

- [ ] 3.1 `README.md` Windows notes: point at the script first, keep the manual lines
- [ ] 3.2 Run it on a machine with Defender: `Get-MpPreference -ExclusionPath` before and after,
      and time a `bash -lc true` loop before and after (not run yet)
- [ ] 3.3 Confirm whether a path exclusion already covers the 146 `usr\lib\git-core\git-*.exe`
      builtins, or whether they need process entries (not run yet)
