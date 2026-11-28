# Tasks

## 1. Smoke script

- [ ] 1.1 `scripts/smoke.sh <shuttle-dir>`: runs in Shuttlecraft's own `bin/bash.exe -l`, not the SDK
- [ ] 1.2 DLL check over `ucrt64/bin` and `usr/bin` (shared with extras.sh), with an allow-list file
- [ ] 1.3 `--version` for the names in packages.md and packages.go-cargo.md (map name -> command where they differ)
- [ ] 1.4 git round trip on a temp repo; compare `git version` with GIT_REF; mimalloc stats line present
- [ ] 1.5 `man git | head`, `git status --help` with `MANPAGER=cat`; `ls usr/share/man/man3` must not exist
- [ ] 1.6 Login shell: empty stderr, `type -t aa ymd giti cd` all function, start-up under the budget
- [ ] 1.7 One line per failed check (`failed <check> <detail>`), exit 1 if any failed

## 2. Wire it in

- [ ] 2.1 `make smoke` (SHUTTLE= overridable)
- [ ] 2.2 `release.yml`: `make smoke` after Pack, before Release notes
- [ ] 2.3 Prove it catches the eza case: delete `libcrypto-4-x64.dll` locally, `make smoke` must fail
