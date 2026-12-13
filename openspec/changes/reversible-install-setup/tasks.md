# Tasks

## 1. Show the change

- [x] 1.1 Compute the new user PATH without writing it; print `+`/`-` lines for entries that change
- [x] 1.2 `-WhatIf` prints the diff and the fragment path, writes nothing

## 2. Uninstall

- [x] 2.1 `-Uninstall`: remove `<Dest>\cmd` from the user PATH (exact entry match, any case)
- [x] 2.2 `-Uninstall`: delete `%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\Shuttlecraft`
- [x] 2.3 Print `removed <thing>` per item, nothing for items already gone
- [x] 2.4 `make uninstall-setup` (with `WHATIF=1`)

## 3. Preflight

- [x] 3.1 Git for Windows: `HKLM:\SOFTWARE\GitForWindows` / a `\Git\cmd` machine PATH entry; warn with the winget line
- [x] 3.2 AVX2: P/Invoke `IsProcessorFeaturePresent(40)`; warn when false (not seen on a CPU without AVX2)
- [x] 3.3 Reuse the AVX2 check in `get-release.ps1` (already there, step 1 of the script; `-Force` overrides)

## 4. Verify and document

- [x] 4.1 Run install, then `-Uninstall`; user PATH and Fragments match the state before
      (2026-12-13, `make verify case=install-setup`, report-4; it found and we fixed that the PATH
      was rewritten expanded, as a plain string, without its trailing `;`)
- [x] 4.2 README: Uninstall section (`install-setup.ps1 -Uninstall`, then delete the folder)
