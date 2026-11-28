# Proposal

## Why

Git is pinned to the tag in `patches/mimalloc.<tag>.patch`, and only `make bump` moves it.
Nobody watches for new Git for Windows tags, so Shuttlecraft falls behind until someone
remembers, including on security releases. And the whole speed-up rests on one patch that
reverts an upstream removal: the day it stops applying, there is no plan.

## What Changes

- New scheduled workflow `bump.yml` (daily, plus manual dispatch): runs `make bump` on a
  Windows runner. When a newer tag exists and the patch carries over, it pushes a branch
  `bump/<tag>` and opens a GitHub pull request with the tag's release notes link. Merging it
  triggers the normal release build.
- When the patch does not apply 3-way, the workflow opens an issue (once per tag) with the
  conflicting files instead of a PR.
- Documented fallback, in order: fix the conflicts by hand (the steps bump.sh prints); or
  release that tag with `MIMALLOC=` (git's default allocator: slower `status` on big repos, but
  current); never hold back a security release for the patch.
- Upstream: write up the benchmark (bench-status numbers, 200k-file repo) as an issue on
  git-for-windows/git asking to reconsider dropping mimalloc. If upstream brings it back, the
  patch goes away. This is the user's call to post.

## Capabilities

### New Capabilities
- `git-version-tracking`: new Git for Windows tags reach a reviewable PR without manual checking.

## Impact

- New `.github/workflows/bump.yml` (`contents: write`, `pull-requests: write`, `issues: write`).
- `scripts/bump.sh`: exit codes that tell the workflow "current", "bumped" and "conflict" apart.
- `README.md` / `CLAUDE.md`: the fallback order.
