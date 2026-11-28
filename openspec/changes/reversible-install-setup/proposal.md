# Proposal

## Why

`install-setup.ps1` changes two things outside the Shuttlecraft folder: the user PATH and a
Windows Terminal fragment. There is no way back except editing both by hand, and `-WhatIf` says
what it would do but not what the PATH looks like before and after. Two common traps go
unexplained until they bite: an installed Git for Windows wins on PATH (machine PATH comes
first), and a release built for x86-64-v3 dies with "illegal instruction" on a CPU without AVX2.

## What Changes

- `install-setup.ps1 -Uninstall`: removes `<Dest>\cmd` from the user PATH and deletes the
  Windows Terminal fragment folder. Deleting the Shuttlecraft folder itself stays the user's
  step (the etc/gitconfig include lives inside it, so nothing else is left).
- Before changing PATH, it prints the old and new user PATH entries as a short diff (`+ entry`,
  `- entry`); with `-WhatIf` that diff is all it does.
- Preflight warnings, not errors:
  - Git for Windows found in the machine PATH or the registry: says it wins and prints the
    `winget uninstall --id Git.Git -e` line.
  - The CPU lacks AVX2 (checked with `IsProcessorFeaturePresent`, feature 40): says the
    release needs x86-64-v3 and won't run here; points to building it yourself.
- The same AVX2 check runs in `get-release.ps1` (see `verify-release-integrity`) before unpacking.

## Capabilities

### New Capabilities
- `install-reversible`: every change install-setup makes can be shown before and undone after.

## Impact

- `scripts/install-setup.ps1`: `-Uninstall`, PATH diff, two preflight checks.
- `Makefile`: `make uninstall-setup` (`-Uninstall`, `WHATIF=1` supported).
- `README.md`: an Uninstall section (three lines).
