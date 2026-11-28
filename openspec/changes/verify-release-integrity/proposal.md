# Proposal

## Why

A release is a 434 MB archive of executables, and the only integrity check is a SHA-256 the
user compares by eye. Nobody does that, and a checksum served next to the file only proves the
download wasn't cut off: whoever can replace the archive can replace the `.sha256` too. The
releases come from one GitHub workflow, so the provenance question ("was this built by
nvimos/shuttlecraft's workflow from this commit?") can be answered without managing keys.

## What Changes

- The release workflow adds a GitHub artifact attestation for the archive
  (`actions/attest-build-provenance`). `gh attestation verify <file> --repo nvimos/shuttlecraft`
  then proves which workflow run and commit built it. No signing key to keep or rotate.
- New `scripts/get-release.ps1`: downloads a release (default: the newest), checks the SHA-256
  against the `.sha256`, verifies the attestation when `gh` is available, and unpacks it to
  `-Dest`. Refuses to unpack when a check fails. The README's manual `Get-FileHash` step goes.
- Not doing GPG: a key that lives in CI secrets is no stronger than the attestation, and a key
  outside CI means releases can't be fully automatic. minisign stays an option if that changes.

## Capabilities

### New Capabilities
- `release-integrity`: every release can be checked for corruption and provenance with one command.

## Impact

- `.github/workflows/release.yml`: `id-token: write` and `attestations: write` permissions, one
  attest step after `make package`.
- New `scripts/get-release.ps1`; shipped at the top of the archive like `install-setup.ps1`.
- `README.md`: the install section becomes one `get-release.ps1` line.
