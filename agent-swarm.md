# Shuttlecraft: agent board

Lanes, owned paths and handoffs only. Rules are in `CLAUDE.md` ("Working with several agents"),
decisions and the delegation log in `progress.md`, agents in `roster.md`, and what to build in
`openspec/changes/<proposal>/`. Where this board disagrees with one of those, the other file wins.

## Base branch

`master`: `no-perl` was merged into it on 2026-12-13. A push publishes a release.

## Sessions

| session | owns |
|---|---|
| build session | the SDK and every build, release and branch runs, merges and pushes to `master` |
| workflow session | nothing, finished 2026-12-13 |

## Lanes

| lane | work | owned paths | build | state |
|---|---|---|---|---|
| `no-perl` | trim-tools, the Perl part | branch `no-perl`: `Makefile`, `scripts/`, `packages*.md`, `branch-build.yml` | yes | merged |
| `agent-workflow` | these files | `agent-swarm.md`, `progress.md`, `roster.md`, one section of `CLAUDE.md` | no | merged |
| `oha` | dropped, branch `PR-drop-oha` | `packages.go-cargo.md`, `packages.readme.md` | no | merged |
| `bump-ci` | stop at the branch (auto-bump-git 3.3 is left: run it once) | `.github/workflows/bump.yml` | no | merged |
| `small-edits` | installer-hardlinks 2.5, trim-tools 2.2 | `Makefile`, `packages.readme.md` | no | merged |
| `unc-test` | upstream-safe-directory-unc 2 | `patches/`, `tasks.md` | to run it | done, 2026-12-22 |
| `release-proof` | ci-smoke-test 2.4, 2.5, 2.7; readme-fast-path 3.2 | `tasks.md` only | no | done, 2026-12-24 |
| `hardlink-checks` | installer-hardlinks 3.1, 5.1, 5.4 | `scripts/link-duplicates.ps1` | yes | done, 2026-12-24 |
| `trim-checks` | trim-tools: HTTPS and ssh prompts (the rest is done) | `scripts/prune.ps1`, `scripts/check-build.sh` | no | needs a real terminal |
| `update-check` | readme-fast-path 3.3 | `etc/profile.d/shuttlecraft-65-misc.sh` | no | done, 2026-12-24 |
| `rust-toolchain` | bundle-rust-toolchain | `scripts/extras.sh` | no | closed (D11) |

The `no-perl` branch and its worktree were deleted on 2026-12-24. The owner-only work is listed in
`progress.md`.

Every push to `master` that changes more than docs builds and publishes a release.

## Handoffs

- 2026-12-13 workflow session: done, the build session takes over everything. Local `master` holds
  the merged lanes and is not pushed; pushing it publishes a release. The old clone
  `D:\ws\git-rebuild` has no work left in it, only old builds (`out/git-ref`, `out/git-mi`).
