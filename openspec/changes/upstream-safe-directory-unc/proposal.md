# Proposal

## Why

Git resolves every `safe.directory` entry when a repository has a foreign owner. An entry on an
unreachable host (`//host/share`) costs ~20 s per git command, although it cannot match a
repository elsewhere. `patches/safe-directory-unc.patch` skips such entries (measured: 96 ms
against 21.5 s). Carrying it costs a patch to refresh on every `make bump`.

## What Changes

Report it to Git for Windows (OP, 2026-12-22, D13). Drop the `.uncskip` line in `help.c` from what
goes upstream; it is only Shuttlecraft's marker. Upstream's `main` has moved this code into
`path_allowlist_apply()`, so the version for them differs from ours: `upstream.patch`, with its
commit message in `upstream-commit.txt`.
