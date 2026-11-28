# Proposal

## Why

The README answers everything, but a visitor has to read half of it to learn what Shuttlecraft
is, why they'd want it and how to get it. There's no five-line path at the top, no answer to
"what tools do I get", and no way to tell which release is installed or whether a newer one is out.

## What Changes

- Top of the README:
  - one sentence: what it is, and what it isn't (not Git for Windows, not endorsed, not a
    package manager; a fixed bundle you replace as a whole)
  - a fast path of four commands: download, verify + unpack (`get-release.ps1`), `-WhatIf`,
    install
- "What's in the box": a table of about 20 headline tools (tool, what it does, why it's there),
  with a link to `packages.md` / `packages.readme.md` for the full list. Not generated: the
  headline picks are an editorial choice.
- Versions:
  - `make package` writes `etc/shuttlecraft-release` (release tag, commit, build date, CPU level)
  - a `shuttlecraft-version` function in the profile prints it plus `git version`
  - `shuttlecraft-update-check` compares it with the latest GitHub release (one API call, only
    when run) and prints the download line if newer
  - README: watch the repo's releases (Watch > Custom > Releases) to get notified

## Capabilities

### New Capabilities
- `release-identity`: an installed Shuttlecraft can say which release it is and whether a newer one exists.

## Impact

- `README.md`: new top section and table; the rest moves down, nothing removed.
- `Makefile` (`package`): writes `etc/shuttlecraft-release`.
- `etc/profile.d/shuttlecraft-65-misc.sh`: two functions.
