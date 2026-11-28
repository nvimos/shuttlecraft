# Tasks

## 1. Show the change

- [ ] 1.1 Compute the new user PATH without writing it; print `+`/`-` lines for entries that change
- [ ] 1.2 `-WhatIf` prints the diff and the fragment path, writes nothing

## 2. Uninstall

- [ ] 2.1 `-Uninstall`: remove `<Dest>\cmd` from the user PATH (exact entry match, any case)
- [ ] 2.2 `-Uninstall`: delete `%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\Shuttlecraft`
- [ ] 2.3 Print `removed <thing>` per item, nothing for items already gone
- [ ] 2.4 `make uninstall-setup` (with `WHATIF=1`)

## 3. Preflight

- [ ] 3.1 Git for Windows: `Get-Command git -All` / `HKLM:\SOFTWARE\GitForWindows`; warn with the winget line
- [ ] 3.2 AVX2: P/Invoke `IsProcessorFeaturePresent(40)`; warn when false
- [ ] 3.3 Reuse the AVX2 check in `get-release.ps1`

## 4. Verify and document

- [ ] 4.1 Run install, then `-Uninstall`; user PATH and Fragments match the state before
- [ ] 4.2 README: Uninstall section (`install-setup.ps1 -Uninstall`, then delete the folder)
