# Tasks

## 1. README top

- [ ] 1.1 What it is / isn't, in two or three lines
- [ ] 1.2 Fast path: four commands (depends on get-release.ps1 from `verify-release-integrity`; until then the current download + 7z lines)
- [ ] 1.3 "What's in the box": ~20 rows, tool / what / why, link to the full lists

## 2. Release identity

- [ ] 2.1 `package`: write `etc/shuttlecraft-release` (`release`, `commit`, `built`, `cpu`, one `key value` per line)
- [ ] 2.2 `shuttlecraft-version`: print that file and `git version`
- [ ] 2.3 `shuttlecraft-update-check`: `curl -s` the latest-release API, compare tags, print the newer one and the get-release line
- [ ] 2.4 README "Updating": the Watch > Releases tip, `shuttlecraft-update-check`

## 3. Verify

- [ ] 3.1 `make package` locally (VERSION=test), check the file and both functions
