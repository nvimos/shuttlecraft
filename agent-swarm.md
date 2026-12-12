# Shuttlecraft: agent board

Lanes, owned paths and handoffs only. Rules are in `CLAUDE.md` ("Working with several agents"),
decisions and the delegation log in `progress.md`, agents in `roster.md`, and what to build in
`openspec/changes/<proposal>/`. Where this board disagrees with one of those, the other file wins.

## Base branch

`no-perl` (owner, 2026-12-13). Lanes start from it (`git worktree add -b PR-<lane>
D:/ws/shuttlecraft-<lane> no-perl`), are built and checked against it, and merge back into it.
`master` gets nothing until the owner says how `no-perl` reaches it.

## Sessions

| session | owns |
|---|---|
| build session | `no-perl`, the SDK and every build, release and branch runs, merges and pushes to `master` |
| workflow session | nothing, finished 2026-12-13 |

## Lanes

| lane | work | owned paths | build | state |
|---|---|---|---|---|
| `no-perl` | trim-tools, the Perl part | branch `no-perl`: `Makefile`, `scripts/`, `packages*.md`, `branch-build.yml` | yes | building |
| `agent-workflow` | these files | `agent-swarm.md`, `progress.md`, `roster.md`, one section of `CLAUDE.md` | no | merged |
| `oha` | dropped, branch `PR-drop-oha` | `packages.go-cargo.md`, `packages.readme.md` | no | merged |
| `bump-ci` | stop at the branch (auto-bump-git 3.3 is left: run it once) | `.github/workflows/bump.yml` | no | merged |
| `small-edits` | installer-hardlinks 2.5, trim-tools 2.2 | `Makefile`, `packages.readme.md` | no | ready |
| `unc-test` | upstream-safe-directory-unc 2 | `patches/`, `tasks.md` | to run it | ready to write |
| `release-proof` | ci-smoke-test 2.4, 2.5, 2.7; readme-fast-path 3.2 | `tasks.md` only | no | after a release with `no-perl` |
| `hardlink-checks` | installer-hardlinks 3.1, 5.1, 5.4 | `scripts/link-duplicates.ps1` | yes | after `no-perl` |
| `trim-checks` | trim-tools: `git gui` and `gitk` errors, sizes, closure guard, HTTPS and ssh prompts | `scripts/prune.ps1`, `scripts/smoke.sh` | yes | after `no-perl` |
| `rust-toolchain` | bundle-rust-toolchain | `scripts/extras.sh` | yes | needs the owner's answers in its proposal |

`hardlink-checks` and `trim-checks` need the build slot, so they run one after the other. The
owner-only work is listed in `progress.md`.

Every push to `master` that changes more than docs builds and publishes a release.

## Handoffs

- 2026-12-13 workflow session: done, the build session takes over everything. Local `master` holds
  the merged lanes and is not pushed; pushing it publishes a release. The old clone
  `D:\ws\git-rebuild` has no work left in it, only old builds (`out/git-ref`, `out/git-mi`).
