# Tasks

## 1. Record the conditions

- [ ] 1.1 Machine info once per run: `Get-CimInstance Win32_Processor/ComputerSystem/OperatingSystem`
- [ ] 1.2 Repo info: drive type and file system of `BENCH_REPO`, `git ls-files | wc -l`, size
- [ ] 1.3 Report header (one `key: value` line each), CSV columns `cpu`, `os`, `fs`, `files`

## 2. Publish

- [ ] 2.1 `make bench-publish`: newest report -> `bench/published/<yyyy-mm-dd>-<target>.md`
- [ ] 2.2 Rerun `bench-status N=20` and `bench N=20` with the current build, publish both

## 3. README

- [ ] 3.1 Replace "more than twice as fast" / "about twice as fast" with the measured numbers, conditions and links
