# Tasks

## 1. Port the exclusion logic

- [x] 1.1 Take the two lists from `gitbash-optimize/defender-exclusions.ps1` (paths, processes)
      and make them `$Dest`-relative, dropping the `C:\Program Files\Git` and workspace entries
- [x] 1.2 `-Defender` switch in `scripts/install-setup.ps1`, with the elevation check and the
      `-WhatIf` print-only path (same style as the PATH diff already there)
- [x] 1.3 `-Uninstall` removes the same entries with `Remove-MpPreference`
- [x] 1.4 Print the added entries and read `Get-MpPreference` back to verify them

## 2. Wiring

- [x] 2.1 `Makefile`: `install-setup` passes the switch when `DEFENDER=1`
- [x] 2.2 `Makefile`: `uninstall-setup` removes them
- [x] 2.3 Ownership: removed blind, no state file. Every entry is inside `$Dest`, which is being
      uninstalled (also removes the same entries added by hand)

## 3. Docs and checks

- [x] 3.1 `README.md` Windows notes: point at the script first, keep the manual lines
- [ ] 3.2 Run it elevated on a machine with Defender: `Get-MpPreference -ExclusionPath` before and
      after, and time a `bash -lc true` loop before and after (not run: needs elevation and changes
      Defender; add/remove/repeat were run against stand-in cmdlets only)
- [ ] 3.3 Confirm whether a path exclusion already covers the 146 `usr\lib\git-core\git-*.exe`
      builtins, or whether they need process entries (not run: needs 3.2)

## Decisions

- Opt-in (`-Defender`); unelevated it refuses with the admin command, it does not self-elevate.
- `-Uninstall` unelevated still removes PATH and profile and says the exclusions were skipped.
- Workspaces and the home folder are not excluded; a home folder or drive root `-Dest` is refused.
