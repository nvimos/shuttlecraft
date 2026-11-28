# Proposal

## Why

The README says `git status` is "more than twice as fast" and start-up "about twice as fast",
with no link to the numbers, the machine or the repo. Readers can't judge the claim, and nobody
can rerun it to see whether it still holds after a bump. The data exists (`bench/results.csv`,
the report files), but the reports are gitignored and don't record the machine.

## What Changes

- `bench-report.ps1` writes a header into each report: CPU, cores, RAM, Windows build, the
  repo's drive type and file system, the repo's tracked-file count and size, the git versions,
  `BENCH_RUNS` and the bench options (fscache, fsmonitor).
- The same machine fields go into `results.csv` as columns, so history stays comparable.
- The reports behind README claims are committed: `bench/published/<date>-<target>.md`
  (a new tracked folder; `bench/report-*.md` stays ignored as scratch).
- The README states each number with its conditions and links its report, in the form "on a
  204k-file repo (UnrealEngine, exFAT), i7-8550U, 20 runs: official <x> s, Shuttlecraft <y> s;
  report" (numbers from a fresh published run, not from memory).
- `make bench-publish`: copies the newest report into `bench/published/`.

## Capabilities

### New Capabilities
- `bench-provenance`: every performance claim links a report that says how it was measured.

## Impact

- `scripts/bench-report.ps1`: header block, extra CSV columns (old rows get empty values).
- `mk/bench.mk`: `bench-publish`.
- `.gitignore`: unchanged (`bench/report-*.md` ignored, `bench/published/` tracked).
- `README.md`: the performance bullets get numbers and links.
