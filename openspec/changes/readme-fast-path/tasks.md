# Tasks

## 1. README top

- [x] 1.1 What it is / isn't, in two or three lines
- [x] 1.2 Fast path: four commands (get-release.ps1, then install-setup -WhatIf and install)
- [x] 1.3 "What's in the box": ~20 rows, tool / what / why, link to the full lists

## 2. Release identity

- [x] 2.1 `package`: write `etc/shuttlecraft-release` (`release`, `commit`, `built`, `cpu`, one `key value` per line)
- [x] 2.2 `shuttlecraft-version`: print that file and `git version`
- [x] 2.3 `shuttlecraft-update-check`: `curl -s` the latest-release API, compare tags, print the newer one and the get-release line
- [x] 2.4 README "Updating": the Watch > Releases tip, `shuttlecraft-update-check`

## 3. Verify

- [x] 3.1 The `package` line writes the file (run against a temp dir); bash -n on the functions
- [x] 3.2 `shuttlecraft-update-check` against a published release (2026-12-24: v2.56.1.windows.2
      reports v2.56.1.windows.2-2 as newer, and that one reports itself as current)
- [x] 3.3 Fix the command it prints: `-Dest` was the install itself (`/..` is `/` in bash), so the new
      version would be unpacked inside the old one. Now the parent folder; `update command` in
      `scripts/smoke.sh` checks it (2026-12-24)
