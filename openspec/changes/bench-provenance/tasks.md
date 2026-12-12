# Tasks

## 1. Record the conditions

- [x] 1.1 Machine info once per run: `Get-CimInstance Win32_Processor/ComputerSystem`, the Windows build
- [x] 1.2 Repo info: file system and media type of `BENCH_REPO`'s drive, `git ls-files` count
- [x] 1.3 Report header lines, and one row per run in `bench/runs.csv` (results.csv keeps its columns, so old rows stay valid)

## 2. Publish

- [x] 2.1 `make bench-publish`: newest report -> `bench/published/<yyyy-mm-dd>-<target>.md`
- [ ] 2.2 Rerun `bench-status N=20` and `bench N=20` with the current build, publish both (on the user's machine; long runs)
  - Pending (2026-12-12): not run, parallel builds were loading the machine and the Dev Drive was not mounted; numbers would not be reliable.

## 3. README

- [ ] 3.1 Replace "more than twice as fast" / "about twice as fast" with the measured numbers, conditions and links (after 2.2)
