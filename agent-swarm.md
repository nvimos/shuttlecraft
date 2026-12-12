# Shuttlecraft: agent board

Lanes, owned paths and handoffs only. Rules are in `CLAUDE.md` ("Working with several agents"),
decisions and the delegation log in `progress.md`, agents in `roster.md`, and what to build in
`openspec/changes/<proposal>/`. Where this board disagrees with one of those, the other file wins.

## Sessions

| session | owns |
|---|---|
| build session | `no-perl`, the SDK and every build, release and branch runs, merges and pushes to `master` |
| workflow session | these coordination files, `oha` |

## Lanes

| lane | work | owned paths | build | state |
|---|---|---|---|---|
| `no-perl` | trim-tools, the Perl part | branch `no-perl`: `Makefile`, `scripts/`, `packages*.md`, `branch-build.yml` | yes | building |
| `agent-workflow` | these files | `agent-swarm.md`, `progress.md`, `roster.md`, one section of `CLAUDE.md` | no | ready to merge |
| `oha` | see Q2 in `progress.md` | `packages.go-cargo.md`, `packages.readme.md` (its line), `scripts/smoke-tools.txt` | to test | needs Q2 |
| `bump-ci` | `bump.yml` can't open its pull request | `.github/workflows/bump.yml` | no | needs Q1 |
| `release-proof` | ci-smoke-test 2.4, 2.5, 2.7; readme-fast-path 3.2 | `tasks.md` only | no | after the next release |
| `hardlink-checks` | installer-hardlinks 3.1, 5.1, 5.4 | `scripts/link-duplicates.ps1` | yes | after `no-perl` |
| `trim-checks` | trim-tools: `git gui` and `gitk` errors, sizes, closure guard, HTTPS and ssh prompts | `scripts/prune.ps1`, `scripts/smoke.sh` | yes | after `no-perl` |
| `rust-toolchain` | bundle-rust-toolchain | `scripts/extras.sh` | yes | needs the owner's answers in its proposal |

`hardlink-checks` and `trim-checks` need the build slot, so they run one after the other. The
owner-only work is listed in `progress.md`.

Every push to `master` that changes more than docs builds and publishes a release.

## Handoffs

- 2026-12-13 workflow session: the old clone `D:\ws\git-rebuild` has 5 unpushed commits. Four are
  superseded by `master` and this branch. `2845563` is the owner's proposal update of 2026-11-29;
  the build session compares it with `openspec/` before that clone is deleted.
