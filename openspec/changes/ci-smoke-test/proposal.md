# Proposal

## Why

The release workflow checks that Shuttlecraft builds, not that it works. Today's eza break
(a newer libgit2 needing OpenSSL 4 DLLs the PortableGit lacked) would have shipped: the build was
green, `ls` was broken. The packaging step is where regressions come from (DLL versions, dropped
files, man pages, the profile), and all of it can be checked in a minute on the runner.

## What Changes

- New `make smoke` (and `scripts/smoke.sh`), run against `out/Shuttlecraft` or `SHUTTLE=`:
  - every `.exe` in `ucrt64/bin` and `usr/bin` resolves its DLLs (the extras.sh check, but
    failing instead of reporting; a short allow-list for known optional ones like the Python
    OpenEXR binding)
  - each tool in the package lists answers `--version` (or `-V`/`version`) with exit 0
  - git: `init`, `add`, `commit`, `status`, `log -p` through delta, on a temp repo; the reported
    version matches `GIT_REF`; mimalloc is linked (`MIMALLOC_SHOW_STATS=1 git version`)
  - `man git` and `git status --help` render to text; no section 3 pages exist
  - an interactive login shell starts with no stderr and defines the profile functions
    (`type -t aa ymd giti`), and starts under a time budget (e.g. 1.5 s on the runner)
- The release workflow runs `make smoke` between Pack and Publish; a failure blocks the release.

## Capabilities

### New Capabilities
- `release-smoke-test`: a release is published only after the packaged tools start and work.

## Impact

- New `scripts/smoke.sh`, `make smoke` target (section `shuttlecraft`).
- `.github/workflows/release.yml`: one step before Publish.
- `scripts/extras.sh`: the DLL check moves into a shared function both scripts use.
