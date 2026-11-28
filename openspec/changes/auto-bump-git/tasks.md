# Tasks

## 1. bump.sh exit codes

- [ ] 1.1 Exit 0 = bumped, 10 = already current, 20 = conflict (worktree left), other = error
- [ ] 1.2 Print the new tag on the last line, so the workflow can read it

## 2. Scheduled workflow

- [ ] 2.1 `bump.yml`: `schedule` daily + `workflow_dispatch`; steps sdk, src, bump (no full build)
- [ ] 2.2 Bumped: branch `bump/<tag>`, commit the renamed patch, `gh pr create` unless that PR exists
- [ ] 2.3 Conflict: `gh issue create` titled `mimalloc patch conflicts on <tag>` unless it exists
- [ ] 2.4 Current: nothing

## 3. Fallback and upstream

- [ ] 3.1 README "Updating git": manual conflict steps, the `MIMALLOC=` release, security releases first
- [ ] 3.2 Draft the upstream issue text (numbers from bench/, the repo size, the hardware) for the user to post
- [ ] 3.3 Test with `TAG=` an older tag in a fork or with `workflow_dispatch` input
