# Shuttlecraft: progress

Decisions, questions for the owner, checks and the delegation log. Finished rows are removed after
about 7-14 days; `git log` keeps the history. Lanes are in `agent-swarm.md`.

## Decisions

Ids are given here only, and never reused.

| id | date | decision | by |
|---|---|---|---|
| D1 | 2026-12-13 | Adopt the Away Team's coordination, general rules and multi-agent workflow | owner |
| D2 | 2026-12-13 | Haiku at low effort builds small lanes, free OpenCode models review | owner |
| D3 | 2026-12-13 | "No Perl" includes git's own Perl scripts (`git svn`, `git send-email`, `git cvsserver`); it has its own branch, `no-perl` | owner |
| D4 | 2026-12-13 | Drop `oha` until it is easier to integrate (branch `PR-drop-oha`) | owner |
| D5 | 2026-12-13 | New git versions: `bump.yml` only pushes a `bump/<tag>` branch, with the default token; it is merged by hand | owner |
| D6 | 2026-12-13 | `fish` stays; it does not hurt | owner |
| D7 | 2026-12-13 | Only our git ships: every stock `git.exe` is replaced (proposal commit of 2026-11-29) | owner |
| D8 | 2026-12-13 | The remaining tasks run against `no-perl` | owner |
| D9 | 2026-12-13 | `no-perl` is merged into `master` and pushed; work goes on on `master` | owner |
| D10 | 2026-12-13 | What needs a real machine is a `make verify` check the agent runs (from nvimos-ops) | owner |
| D11 | 2026-12-22 | No Rust toolchain in Shuttlecraft; `bundle-rust-toolchain` is closed | OP |
| D12 | 2026-12-22 | `install-setup.ps1` is the source for Shuttlecraft's own Defender entries; `gitbash-optimize` keeps the workspaces | OP |
| D13 | 2026-12-22 | The `safe.directory` patch goes to Git for Windows, once its test is written | OP |

## Questions for the owner

| id | question | blocks |
|---|---|---|
| Q6 | Post the mimalloc issue to Git for Windows? Skipped for now (OP, 2026-12-22) | nothing |

- **Q6:** the draft is `openspec/changes/auto-bump-git/upstream-issue.md`. Its numbers come from a
  noisy exFAT drive; they need a rerun on NTFS first.

Why `oha` was dropped: 1.6.0 to 1.17.0 uses `tikv-jemallocator` on Windows with gcc. Release run
46198816717 (1.17.0): "could not find native static library `jemalloc`". `tikv-jemalloc-sys` 0.8.0
links the right name (`jemalloc_s.lib`); oha 1.17.0 asks for 0.7. Versions 1.4.0 and 1.5.0 use
jemalloc on Unix only. Read from the published crates, no build tried.

## Owner only

- `make bench-status` and `make bench` with `N=20`, then `make bench-publish` (bench-provenance).
- `make install` twice and `get-release.ps1 -Setup` (installer-hardlinks 5.2, 5.3).
- `make install-setup` and its uninstall (reversible-install-setup 4.1), with `DEFENDER=1`
  elevated (defender-exclusions 3.2, 3.3).
- Posting the upstream reports.

## Verification log

| date | check | result |
|---|---|---|
| 2026-11-28 | `smoke.yml` on `v2.56.1.windows.1-2` (run 46202039003) | failed `mlr` and `git status --help`; both changed on `master` since, not yet proven on a release |
| 2026-12-13 | release runs for `dd12491`, `f615f24` | failed: `make git` quoting, then `release.sh` without `pwsh.exe`; both fixed, nothing published |
| 2026-12-13 | git replacement on a copy of an install | every `git.exe` is ours, commit works; no full build yet |
| 2026-12-23 | release run 51443921257, `smoke.yml` run 51450644820 | published `v2.56.1.windows.2-2`; every smoke check passed |
| 2026-12-24 | `v2.56.1.windows.2-2` unpacked and linked in `C:\Tools` | `core.pager` and `profile functions` fail here only: OP's `~/.gitconfig` sets `cat`, and `cd` is an alias for `z` |

## Next

1. Lane `update-check`, then the prompts in `trim-checks`.

## Delegation log

One row per spawn, follow-up and re-spawn.

| when | role | lane | model | result |
|---|---|---|---|---|
| 2026-12-13 00:15 | builder | release-checks | Haiku, low effort | stopped by the PM: already done on `master` |
| 2026-12-13 00:15 | builder | hardlink-spike | Haiku, low effort | stopped by the PM: already done on `master` |
| 2026-12-13 00:15 | reviewer | ci-green | opencode/deepseek-v4.1-flash-free | stopped by the PM: reviewed a stale clone |
| 2026-12-22 08:20 | reviewer | plan items 1, 4 | opencode-go/subq-savant-1.4-free | ready; 5 of 6 findings taken in |
| 2026-12-22 08:37 | reviewer | `unc-test` | opencode-go/beam-contributor | not ready; findings handled, both tests proven |
| 2026-12-22 08:58 | reviewer | plan item 5 | opencode-go/iceman-contributor-free | failed: protocol error |
| 2026-12-22 09:02 | reviewer | plan item 5 | opencode-go/subq-savant-1.4-free | ready; better check taken in |
