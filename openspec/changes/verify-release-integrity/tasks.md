# Tasks

## 1. Attest releases

- [x] 1.1 `release.yml`: add `id-token: write` and `attestations: write` to `permissions`
- [x] 1.2 Add `actions/attest-build-provenance` with `subject-path: out/Shuttlecraft-*.7z` after Pack
- [x] 1.3 Check on the next release: `gh attestation verify Shuttlecraft-<tag>.7z --repo nvimos/shuttlecraft` (v2.56.1.windows.1-2 verified, 2026-12-12)

## 2. get-release.ps1

- [x] 2.1 Params: `-Tag` (default: latest via the GitHub API), `-Dest` (default `C:\Tools`), `-WhatIf`
- [x] 2.2 Download the `.7z` and `.sha256` to a temp dir; compare `Get-FileHash`; stop on mismatch
- [x] 2.3 If `gh` is on PATH, run `gh attestation verify`; stop on failure; say `skipped attestation (no gh)` otherwise (plus `-SkipAttestation` for releases from before attestations)
- [x] 2.4 Unpack with 7-Zip (find it in Program Files, else fail with the winget line)
- [x] 2.5 Terse output, one line per step (`verified sha256`, `verified attestation`, `unpacked C:\Tools\Shuttlecraft`)

## 3. Ship and document

- [x] 3.1 `make package` copies `get-release.ps1` to the archive top
- [x] 3.2 README install: download get-release.ps1, then run it (no piping into iex)
- [x] 3.3 Test: tamper one byte of a downloaded archive, the script must refuse (v2.56.1.windows.1-2, 2026-12-12: refused on SHA-256; with a matching .sha256, refused on attestation)
- [x] 3.4 `-WhatIf` failed on a machine without the temp folder (it skipped creating it); fixed
