# Tasks

## 1. Smoke script

- [x] 1.1 `scripts/smoke.sh <git-version>`: runs in Shuttlecraft's own `bin/bash.exe -l`, not the SDK
- [x] 1.2 DLL check over `ucrt64/bin` and `usr/bin`: `scripts/dll-check.ps1` reads the PE import tables itself (no objdump on a clean machine), allow-list `scripts/smoke-dll-allow.txt`
- [x] 1.3 `scripts/smoke-tools.txt`: ~100 commands with their version flag (names mapped to commands: ripgrep -> rg, bottom -> btm, ...)
- [x] 1.4 git round trip on a temp repo; `git version` matches the tag (a `.dirty` suffix allowed: the patch is applied on top); mimalloc heap stats present; delta renders `log -p`
- [x] 1.5 `man git`, `git status --help` with `MANPAGER=cat`; no man3 dirs
- [x] 1.6 Login shell: empty stderr (minus bash's no-job-control lines), `type -t aa ymd giti cd xa` all function, start-up under `SMOKE_SHELL_MS` (3000)
- [x] 1.7 One line per check (`passed` / `failed <check> <detail>`), exit 1 if any failed

## 2. Wire it in

- [x] 2.1 `make smoke` (`SMOKE_DIR=` for an installed one, `SMOKE_VERSION=` from GIT_REF)
- [x] 2.2 Instead of a step in release.yml: `.github/workflows/smoke.yml` runs after every successful release build (workflow_run) or by hand, on a clean runner: get-release.ps1, install-setup.ps1 (PATH and fragment checked), smoke.sh, `cmd\git.exe version`, install-setup.ps1 -Uninstall (both gone)
- [x] 2.3 It catches the eza case and more: on the 2026-11-28 local build it reported rsync, socat, lynx, w3m, mc, mosh, git-crypt (msys-crypto-4 / msys-ssl-4), groff (msys-stdc++-6), `man` (no col) and `git status --help`
- [ ] 2.4 smoke.yml green on a published release
  - Red on v2.56.1.windows.1-2 (run 46202039003): `mlr` missing, `git status --help`. Needs a new release to re-check.
- [ ] 2.5 `mlr`: pinned to v6.23.0 (v6.23.1 and v6.24.0 hold a file name with a quote, which `go install` rejects). Not built yet; check in the next release, unpin when upstream renames the file.
- [ ] 2.6 `git <cmd> --help`: still broken. `man.shuttlecraft.cmd` is cut at the unquoted `;`, and quoting does not help: our native git answers `failed to exec` for any `man.<tool>.cmd`, and for a `man.man.path` script (tried against the installed build). Likely needs git to leave MANPATH alone or a shell path it can start (patch or config.mak).
