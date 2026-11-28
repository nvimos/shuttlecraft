# Proposal

## Why

Every process start is scanned by Defender, and a Git Bash starts many, so the first minutes in a
fresh Shuttlecraft feel slow. The README already says what to do, but it says it as two
`Add-MpPreference` lines the user must copy into an elevated shell, with `C:\Tools\Shuttlecraft`
hardcoded in the text. `install-setup.ps1` explicitly does not set them ("Defender exclusions are
not set here"), so after `make install-setup` the shell is still slow and the fix is still a manual
step that most people will never take.

The logic already exists and works: the setup repo's `gitbash-optimize/defender-exclusions.ps1`
(not in this repo) builds two lists, adds them with `Add-MpPreference -ExclusionPath` and
`-ExclusionProcess`, removes them with `-Remove`, warns about entries that do not exist, and prints
`Get-MpPreference` afterwards to prove it. It is written against `C:\Program Files\Git` and the
user's workspaces. A second, slightly different implementation in `install-setup.ps1` is how the
two drift apart.

## What Changes

- `install-setup.ps1` gains the Defender step, ported from `defender-exclusions.ps1` rather than
  rewritten: the same two lists, the same `Test-Path` warnings, the same `Get-MpPreference`
  verification, the same add/remove pair.
- The paths come from `-Dest` (`$Dest`, and `$Dest\ucrt64\bin`, `$Dest\bin`, `$Dest\cmd`), not from
  a hardcoded `C:\Program Files\Git`, so it works for any install location.
- Excluded: the `$Dest` folder (one path entry, which covers everything started from it) plus the
  gate binaries as process entries, the way the old script does it for Git for Windows:
  `cmd\git.exe`, `ucrt64\bin\git.exe`, `bin\bash.exe`, `usr\bin\bash.exe`, `usr\bin\sh.exe`.
- Runs only when asked (`-Defender`, name to be settled) because it needs elevation and because
  excluding is a security decision. It prints what it would add, and with `-WhatIf` prints only.
- `-Uninstall` removes exactly the entries `-Defender` adds (`Remove-MpPreference`), and leaves the
  user PATH and Terminal profile removal it already does untouched.
- `Makefile`: `make install-setup DEFENDER=1` passes the switch; `make uninstall-setup` passes
  `-Uninstall`, which now also removes the exclusions.
- `README.md`: the manual two lines stay for people who do not run the script, with a note that
  `install-setup.ps1 -Defender` does it for them, and the same warning that Defender stops
  checking what runs from there.

## Open Questions

- **On by default or opt-in?** The setup repo's script is a thing you run deliberately, as admin.
  `install-setup.ps1` today runs unelevated and writes only to the user's own environment. Opt-in
  (`-Defender`) keeps that model; default-on means every install pops a UAC prompt.
- **Elevate or refuse?** Either `Start-Process -Verb RunAs` to re-run itself elevated (one UAC
  prompt inside the script, and the parent has to wait and read an exit code), or refuse with the
  exact elevated command printed. The old script just requires admin.
- **Which process entries exactly?** The 146 `usr\lib\git-core\git-*.exe` builtins are separate
  executables; if the path exclusion is not enough for them, they need 146 process entries or a
  wildcard (Defender supports wildcards in exclusions, worth confirming on this Windows build).
- **Ownership on uninstall:** Defender stores plain strings, so `-Uninstall` cannot tell an entry
  this script added from one the user added by hand. Removing it could remove the user's. Options:
  remove anyway (documented), or record what was added in `$Dest\etc\defender-exclusions.txt` and
  remove only that.
- **Workspaces:** the old script also excludes `C:\Users\jazzo\ws`, `Documents`, `Local Sites`,
  `AppData\Local\nvim` and `H:\ws\UnrealEngine`. The installer cannot know those; leave them to the
  user, or add a `-Workspace` parameter?
- **%USERPROFILE%:** the old script deliberately does not exclude the home folder because that
  would stop scanning Downloads and browser caches. Keep that rule here, stated in the script.

## Capabilities

### New Capabilities
- `install-sets-defender-exclusions`: an install can turn off Defender scanning for the folder it
  just created and for the programs that start in a loop, and undo it.

## Impact

- `scripts/install-setup.ps1`: Defender add/remove step, ported from `defender-exclusions.ps1`.
- `Makefile`: `install-setup`/`uninstall-setup` pass the switch.
- `README.md`: the Windows notes point at the script instead of only at the manual commands.
- The setup repo (`gitbash-optimize`) and this script stay two copies of one list; decide whether
  this one becomes the source of truth and the other is deleted.
