# Tasks

## 1. bump.sh exit codes

- [x] 1.1 Exit 0 = bumped or already current (the patch name tells which; keeps `make update` working), 20 = conflict (worktree left), other = error
- [x] 1.2 On conflict, a last line `conflict <tag>` the workflow reads

## 2. Scheduled workflow

- [x] 2.1 `bump.yml`: `schedule` daily + `workflow_dispatch`; steps sdk, src, bump (no full build)
- [x] 2.2 Bumped: branch `bump/<tag>`, commit the renamed patch, `gh pr create` unless that PR exists
- [x] 2.3 Conflict: `gh issue create` titled `mimalloc patch conflicts on <tag>` unless it exists
- [x] 2.4 Current: nothing
- [ ] 2.5 Note: a PR opened with GITHUB_TOKEN gets no CI runs of its own; the release build starts when it is merged (push to master)

## 3. Fallback and upstream

- [x] 3.1 README: manual conflict steps, the `MIMALLOC=` release, security releases first
- [x] 3.2 Draft the upstream issue text (`upstream-issue.md`) for the user to post; numbers need a quiet rerun first
- [ ] 3.3 Test with `workflow_dispatch` (tag input) once on master
