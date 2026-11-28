# Draft: issue for git-for-windows/git (for the user to post, or not)

**Title:** Dropping mimalloc (#6231) makes `git status` about twice as slow on large repos

37bff807b3 ("Drop mimalloc", #6231) removed mimalloc after benchmarking `git repack`. On a large
working tree, `git status` got markedly slower with the default allocator.

**Setup:** i7-8550U (4 cores / 8 threads), 16 GB, Windows 11, UnrealEngine checkout (204k tracked
files) on an exFAT drive, `core.fscache=true`, `core.fsmonitor=false`, 2.56.1 built from source
on UCRT64 with NO_GETTEXT, five runs each after one warm-up.

| build | `git status` |
|---|---:|
| Git for Windows 2.46.2 (official, mimalloc) | ~4.6-5.6 s |
| 2.56.1, default allocator | ~12 s |
| 2.56.1 with #6231 reverted (mimalloc) | ~5.0-5.5 s |

The runs on this drive are noisy (quiet stretches give ~3-3.8 s for every build), so the
numbers should be rerun on NTFS before posting. Reports: `bench/published/` in
nvimos/shuttlecraft once published (see the bench-provenance change).

Would you consider bringing mimalloc back, or benchmarking `status` / `diff` on a large tree
before deciding?
