# git-rebuild

Rebuild Git for Windows (git.exe, bash.exe, the MSYS2 runtime) from source, tuned for this
machine (i7-8550U, Windows 11 Home), and package it as a PortableGit with extra tools.
Start with `make help`. Recipes run in pwsh (see the user's global CLAUDE.md for Makefile rules).

## Layout

- `D:` is a 64 GB Dev Drive (ReFS) inside `H:\vhd\devdrive.vhdx`. After every reboot: `make mount`
  (one UAC prompt). `H:` is exFAT (no hard links, no file owners) and `C:` has ~8 GB free, so
  neither can hold the build.
- `D:\ws\git-sdk-64`: the Git for Windows SDK (shallow clone of git-for-windows/git-sdk-64). It is
  the whole toolchain (gcc, make, pacman, makepkg); no installer is needed. Sources in `usr/src/`:
  `git`, `build-extra`, `MSYS2-packages`, plus worktrees `git-ref`, `git-mi`, `git-mingw64`.
- The repo is `C:\Users\jazzo\ws\shuttlecraft`; `local.mk` (not committed) sets
  `SDK = D:/ws/git-sdk-64` and `OUT = D:/ws/shuttlecraft-out`, with `Q:/tmp/git-shuttlecraft`
  alternatives commented out. `D:\ws\git-rebuild` is the old clone (`out/git-ref`, `out/git-mi`).
- Old exFAT copies `H:\ws\git-sdk-64` and `H:\ws\git-rebuild` still exist; `make remove-old`
  deletes them (asks first).

## Workflow

`make fetch` -> `make flags git` -> `make shuttlecraft` (runs `stage`, `release.sh`, overlays,
`extras`, `prune.ps1`, post-install, the git replacement, linking) -> `make smoke` -> `make bench` / `bench-git` / `bench-status` -> `make install D=...`
-> `make install-setup`. `make shell` opens an SDK shell.

- **Shuttlecraft** is the name of this distribution (the user's choice; not "PortableGit"):
  `out/Shuttlecraft` is build-extra's PortableGit with the native git, the tools from
  `packages.md` and the man pages on top. Bench label: `shuttlecraft`.
- `make install` copies it to `DEST-<time>` and `scripts/use-version.ps1` points the junction
  `DEST` at it (`D=` for short, default `A:/applications/Shuttlecraft`); `get-release.ps1` does the
  same with `Shuttlecraft-<tag>`. Old versions stay. A plain `DEST` folder is renamed to
  `-previous` the first time. Never `Remove-Item -Recurse` the junction. `make install-setup` adds `DEST\cmd` to
  the user PATH and a Windows Terminal profile fragment. `DEFENDER=1` (`-Defender`, elevated)
  also excludes `DEST` and its shells and git from Defender; `-Uninstall` removes exactly those,
  no state file (all entries are inside `DEST`). Workspace exclusions stay in the setup repo. The winget Git (`C:\Program Files\Git`)
  stays the `official` baseline until it is uninstalled.
- Only our git ships: `scripts/replace-stock-git.ps1` (end of `make shuttlecraft`, before linking)
  overwrites the MSYS git that `release.sh` puts in `usr/bin` and `usr/lib/git-core` with ours and
  its DLLs; `smoke.sh` fails if a `git.exe` differs from `ucrt64/bin/git.exe`.
- `scripts/link-duplicates.ps1` hardlinks byte-identical `.exe`/`.dll` files (mostly our git under
  its ~150 names). `shuttlecraft`, `install` and
  `get-release.ps1` run it. **robocopy and `cp` write through hardlinks**: run it with `-Unlink`
  before writing over files in a linked folder.
- `extras` (`extras.sh`) adds `EXTRA_PKGS` with their dependencies from the package archives,
  restores the man pages release.sh strips, and sets `help.format=man`.
- `extras-go-cargo` (`extras-go-cargo.sh`, also run by `portable`) builds the tools in
  `packages.go-cargo.md` (not in pacman) with the SDK's go and rust (`make go-cargo-deps`)
  and copies only the `.exe` files into `ucrt64/bin`; versions in `etc/go-cargo-versions.txt`.
  The toolchains stay in the SDK; caches and build output stay in `out/go-cargo`.
- `overrides/` holds files that replace upstream ones (copied by `defaults` through
  `scripts/overrides.ps1`). `overrides.sha256` records each replaced file's hash; a changed one is
  still replaced, with a warning in the build: merge upstream's change and record the new hash.
  `etc/profile.d/git-prompt.sh` turns the prompt's git part off (`slow git`, for that shell)
  after `SHUTTLECRAFT_GIT_TIMEOUT` (2) seconds; with unpatched git it also cuts each call off.
- `patches/safe-directory-unc.patch` (applied by `make git`, carried by `make bump`): git skips
  `safe.directory` entries on another host than the repo instead of waiting ~20 s for them. It
  appends `.uncskip` to `git --version`, which the prompt reads. Upstream report: see
  `openspec/changes/upstream-safe-directory-unc`.
- `patches/help-shell-path.patch`: git starts `man.<tool>.cmd` with `sh` from PATH. Unpatched it uses
  the compile-time `SHELL_PATH` (the build machine's SDK, `D:/a/...` in releases) and the CRT's
  `execl`, which git does not wrap on Windows (arguments unquoted, parent does not wait), so
  `git <cmd> --help` fails once installed. `make git` applies every patch in `patches/`.
- Tool lists: `packages.md` (pacman names), `packages.go-cargo.md`; every tool's
  explanation goes into `packages.readme.md`.

## Routines

**Is there a newer git?** The pinned tag is the name of `patches/mimalloc.<tag>.patch`.
`git ls-remote --tags --refs https://github.com/git-for-windows/git 'v*.windows.*'` lists upstream's.
`bump.yml` checks daily and pushes a `bump/<tag>` branch to merge by hand, or opens an issue on conflicts.

**Check that the patches build** without touching `usr/src/git` (which may sit on `main`):
`git worktree add --detach D:/ws/tmp/git-patchcheck <tag>` from `usr/src/git`, write `config.mak`
as `make flags` does, `git apply --index` the other patches then the mimalloc patch, `make`
in an SDK UCRT64 shell, and check that `./git.exe --version` ends in `.uncskip`.

**Bump git:** `make bump TAG=<tag>` (all patches, 3-way, in the worktree `usr/src/git-bump`), check
the build as above, commit `patches/`, then `make src flags git shuttlecraft smoke`. A conflict
leaves the worktree and prints the steps. Pushing `master` publishes a release.

**Update the SDK:** `make sdk-update` (`pacman -Syu`), never `git reset` in the SDK clone: earlier
package updates changed tracked files. Not while a build is running. Run it twice (the first pass
upgrades the core and stops). If it fails on `/etc/inputrc` (`libreadline` and `git-extra` both
ship it): save the file, `pacman -Su --overwrite /etc/inputrc` in an MSYS shell, copy it back.

**The `no-perl` branch** (worktree `.claude/worktrees/no-perl`, own `local.mk` with
`OUT = D:/ws/no-perl-out`) builds without Perl (`NO_PERL`, `packages.perl.md`); `master` still ships
it. Its `branch-build.yml` builds and smoke-tests on GitHub and publishes nothing. Merge `master`
into it when no build is running there.

**Test the prompt and shell changes in Shuttlecraft's own bash**
(`pwsh -NoProfile -Command "& C:\Tools\Shuttlecraft\bin\bash.exe --login -i <script>"`): an agent's
Bash tool may be Git for Windows. A git stall is reproducible with `GIT_CONFIG_GLOBAL` pointing at a
temp config with `safe.directory = //<unused address>/x`; use a new address each time, Windows caches
the failure. `timeout` needs `--foreground`, or Ctrl-C does not reach git.

**The owner's proposals may be newer in another clone.** Before building from `openspec/`, check
`D:/ws/git-rebuild` for unpushed commits (on 2026-12-13 two changes were built from old proposals).

**GitHub Actions** (`.github/workflows/`): `release.yml` builds and publishes on every push to
`master` (docs and bench data excepted), `smoke.yml` tests each release, `bump.yml` runs
`make bump`. A new patch or build step has to reach all of: the Makefile, `scripts/bump.sh`,
`bump.yml`'s messages and the release notes in `release.yml`.

## Verify checks

Adopted from `~/ws/nvimos-ops` (owner, 2026-12-13): what needs a real machine is a scripted check,
not a task left for the owner. `make verify [case=name]` runs `scripts/verify/<name>.ps1`, each in
its own throwaway folder, and keeps `results/verify/<branch>/report-<n>.md` (tracked, never
overwritten). The agent runs them and ticks a box only for what a `passed` line covered; `skipped`
says why the rest is open. A new thing to verify is a new file there. A check that touches real
user state (the user PATH) puts it back in a `finally`.

`make git` skips a patch that is already applied, so a changed patch fails on a used SDK tree:
`git checkout HEAD -- <its files>` in `usr/src/git` first.

## Build choices

- `OPTFLAGS = -O2 -march=native -mtune=native -pipe`, written by `flags` into `config.mak` and the
  SDK's makepkg drop-ins (`etc/makepkg*.conf.d/native.conf`).
- No GUI: `NO_TCLTK = YesPlease` for git, and `scripts/prune.ps1` (end of `make shuttlecraft`)
  removes what the PortableGit and the packages still bring (Tcl/Tk, git gui, gitk, GCM, mintty,
  `git-bash.exe`) and sets `credential.helper=wincred`. Perl stays on `master` (see the `no-perl`
  branch); `fish` stays on both. `extras.sh` leaves tcl/tk and perl out
  of the dependency closure and fails if GNU parallel is in it.
- No Perl: `NO_PERL = YesPlease`, and `prune.ps1` removes perl, its libraries, scripts with a perl
  shebang and their `package-versions.txt` lines. What that costs: `packages.perl.md`.
- `NO_GETTEXT = YesPlease`: English only, no translations, no `libintl-8.dll` at start-up. The user
  only uses English. Not yet in the measured native build: rebuild with `make flags git portable`.
- `NO_RUST = YesPlease`: git's Rust parts (varint, hash, csum_file, loose, optional sha1dc) are
  optional until Git 3.0 and need a windows-gnu Rust in the SDK; with NO_RUST the C code is used.
- `DEVELOPER =` and `SKIP_DASHED_BUILT_INS = YesPlease`.

## Findings

Measured with `git version` and `git status`, official = installed Git for Windows 2.46.2.

- **Why UCRT64:** Git for Windows moved from MINGW64 (msvcrt) to UCRT64 in v2.56.0 (Sep 2026),
  because MSYS2 deprecated MINGW64 (2026-03-15) and dropped Windows 8.1 (2026-02-28); MINGW64
  packages are being dropped during regular updates.
- **Start-up: gettext on UCRT64, not the C runtime itself.** With gettext, every UCRT64 build
  starts ~20-30 ms slower before `main()` (trace2 `start`): official 2.46.2 ~15-38 ms, 2.46.2
  rebuilt on UCRT64 (`make git-ref`, has gettext and 2.46's mimalloc) ~60-70 ms, native 2.56.1
  ~35-65 ms. Without gettext and with mimalloc, UCRT64 (`git-mi`) and MINGW64
  (`git-mingw64-old`) both start in ~15 ms, faster than official (27 ms). Since git-ref had
  mimalloc but was still slow, gettext is the likely cost (its locale set-up at start-up).
  Not yet measured on its own: native without gettext, default allocator. Not the drive,
  not Defender, not DLL count.
- **-march=native** is ~5-7% faster than the SDK's stock 2.56 build on `git status`.
- **mimalloc** (fast allocator) explains the big-repo slowdown. Upstream dropped it in
  `37bff807b3` ("Drop mimalloc (#6231)", 2026-05-26) after benchmarking only `git repack`.
  `make git-mi` applies `patches/mimalloc.<tag>.patch` (the reverse of that commit, minus nedmalloc; fits the tag in its name;
  `make bump` moves it) and builds with USE_MIMALLOC and NO_GETTEXT. Checked: `MIMALLOC_SHOW_STATS=1`
  prints mimalloc's stats, and libintl-8.dll is no longer loaded. Status on UnrealEngine (fscache
  on, fsmonitor off): official ~4.6-5.6 s, native ~12 s, git-mi ~5.0-5.5 s. `git version`: git-mi
  24-42 ms, the fastest of the three (mimalloc and no gettext together; not separated yet).
  Both runs were noisy.
- **Big repo** (`bench-status`, H:/ws/UnrealEngine, 204k files, exFAT, N=5): without fsmonitor
  2.56 took ~11-12 s vs 4.3 s for official; with fsmonitor 2.56 took ~2.3-2.9 s vs 6.7 s.
  That run predates the fscache fix below; rerun it.
- **fscache**: the SDK's `etc/gitconfig` has no `core.fscache`, the official and PortableGit ones
  do. The bench targets pass `BENCH_GITOPTS = -c core.fscache=true` to every git.
- `git-mingw64-old`: same 2.56 commit on the old MINGW64 toolchain (`mingw64-old-deps` installs
  it, 629 MB), with NO_GETTEXT and mimalloc. `-old` because MINGW64 is going away. It starts as
  fast as `git-mi`, so going back to MINGW64 buys nothing once gettext is off.
- `bench-status` on UnrealEngine (exFAT) is very noisy: runs of 11-12 s hit whichever build ran
  during a bad stretch; quiet runs are ~3-3.8 s for all builds. Unexplained (exFAT or OS cache).
- Man pages: `extras.sh` drops sections 3 (library APIs) and n (Tcl/Tk) and translations;
  5.6 MB of pages remain (sections 1, 5, 7, 8). The PortableGit is ~460 MB.

## Tools to include (EXTRA_PKGS)

The user comes from Linux and wants a well-stocked Git Bash instead of winget installs. Current:
`bc man-db mingw-w64-ucrt-x86_64-git-doc-man`. Proposed next set (not added yet; ucrt64 ones need
the `mingw-w64-ucrt-x86_64-` prefix): jq moreutils fd ripgrep ack fzf bat eza tree rsync
pv zip unzip p7zip wget just sd yq delta lazygit tig github-cli shfmt hyperfine tmux procps-ng
ncdu socat dos2unix. Heavy, only on request: python/uv, nodejs, go, rust, neovim, ffmpeg.
Not in pacman: shellcheck, php, dig/host, nmap, exiftool, htop, screen, units, pandoc, glow,
direnv, duf, entr, lsof. Prefer ucrt64 (native, faster) over msys builds when both exist.

## Working with several agents

Adopted from `~/ws/nvimos-away-team` (owner, 2026-12-13). A session that works on this project
reads `progress.md` (decisions, open questions) and `agent-swarm.md` (lanes) first.

| file | holds | writer |
|---|---|---|
| `progress.md` | state, decisions, questions, checks, delegation log | PM |
| `agent-swarm.md` | lanes, owned paths, merge order, handoffs | PM |
| `roster.md` | agents, track record, quota incidents | PM |
| `openspec/changes/<proposal>/` | what to build; the PM ticks `tasks.md` | PM |
| `review.<lane>.<model>.<yyyy-mm-dd_hhmm>.md` | one review | its reviewer |
| `.archive/` | finished reviews and old drafts, dated (gitignored) | PM |

**Roles**
- One PM: the session the owner works with. It delegates what the owner asks for, answers, checks,
  merges and records. Two sessions at work: split the paths on the board first, and message each
  other before touching the other one's. If it is unclear who is PM, only append, signed and dated.
- Before starting, `git fetch` and check the remote branches, `git worktree list` and the other
  running sessions. (On 2026-12-13 a session redid finished work in a stale clone.)
- Code goes to an outside model only when the owner has agreed to that model.
- At most 4 agents at a time, any mix of builders, reviewers and spikes. The PM takes no slot.
- Every spawn gets a row in the delegation log: time, role, model, session or process id, result.

**A lane, from start to merge**
1. The PM claims the paths on the board, then
   `git worktree add -b PR-<lane> D:/ws/shuttlecraft-<lane> master` (local `master`, not origin).
2. The agent runs `git status` first. Changes already there: stop and tell the PM.
3. The builder commits per feature on its branch, and reports.
4. The PM checks the commits and reruns the checks. A report is not proof.
5. A different model family reviews. Reviewers change no code and no other review.
6. A fixer handles the blockers on the same branch; the PM checks again.
7. The PM merges `--no-ff`, names the review in the merge message, then removes the worktree and
   the branch.

**Put these in every agent's prompt**
- Edit only the paths your lane owns. Need another one: say so in the report.
- Never push, merge, touch another worktree or publish anything.
- Edit with the editor tools. Avoid heredocs, `python`, `sed` and `perl` for text files; if one
  mechanical replacement is really simpler that way, check the diff.
- Every shell command has a timeout.
- Invent no Makefile targets; the proposal names them or the owner asks.
- `git add <paths>`, never `-a`. The last line of a commit message is
  `Co-Authored-By: agent <agent@it-agent.no>`; before it `Proposal: <name>` when there is one.
- Append one line to the log file the PM names, at the start, every 5 minutes and at the end:
  time (from the clock), task, last thing finished, next step, blocker or `none`.
- Report deviations first, then: files, commits, commands run with their results, what was not
  checked, open questions.

**The build is shared**
- Worktrees share one SDK (`/usr/src/git`, pacman, `config.mak`) and one built tree. Only one agent
  has the build slot: `sdk`, `src`, `flags`, `git`, `stage`, `shuttlecraft`, `extras*`, `defaults`,
  `bump`, and everything else that writes to the SDK or `out/`.
- `local.mk` is not in a new worktree: pass `SDK=D:/ws/git-sdk-64` and an `OUT=` of your own on
  `D:`. A full build needs several GB there, so check first.
- No timing while anything builds.

**Watching agents**
- The PM checks each agent every 5 minutes: its log, and real activity (commits, files, CPU).
- Stalled: two checks without either, or the same last item three times. A quota error counts at
  once. An announced long command with its timeout does not count.
- Then: record it, stop only that process, look for half-written files, restart on the next model.
- An agent that moves or rewrites a file does not run beside agents that read it.

**Done means proven**
- Every bug found gets a check that fails without the fix, normally a line in `scripts/smoke.sh`
  or `scripts/smoke-tools.txt`.
- Builders don't grade their own work. Reviewers ask whether a check proves the behaviour or only
  repeats the code.
- Try it as a user would: the built Shuttlecraft, in its own login shell.
- The owner's machine is not a test fixture. The user PATH, Defender, installs, the winget Git and
  long benchmarks are the owner's to run, or run when the owner asks in that request.
- Tests clean up after themselves and use temp folders.
- Irreversible steps get a dry run or a reversible form.

## Preferences

- Benchmarks and reports follow the user-level `report-tables` skill: one line per row, short
  lowercase labels, baseline row plus deltas, history CSV plus a report file per run, print where
  the data went, open the newest report with glow (`bench-show`).
- Case labels: `official` (installed Git, the baseline), `sdk` (SDK's stock build), `native`
  (this build), `ref`, prefixed with `fsmonitor` when it is on and nothing when off.
- `N=5` is short for `BENCH_RUNS=5`.
- Background jobs are fine for long builds and benchmarks, but don't time anything while a
  compiler runs (check for cc1.exe/gcc.exe/make.exe first).

## Pitfalls hit

- Recipes: single quotes for pwsh. A `$(call ucrt,...)` / `$(call msys,...)` argument is already
  single-quoted: no `'` in it, double quotes are fine, and no comma or unbalanced `)` (a `case`
  pattern's `)` ended the call early and failed the release). `make -n` does not catch that: run it.
- build-extra is cloned fresh and moves: since 2026-12-03 `release.sh` calls `pwsh.exe`, so the
  recipe appends `$PSHOME` to the SDK shell's PATH (quoted, it has a space).
- `GIT_EDITOR` in the environment breaks release.sh (`unexport GIT_EDITOR`).
- The SDK shell must not inherit the Windows PATH (`MSYS2_PATH_TYPE=minimal`), or rustup and the
  installed Git leak in. Post-install runs with a PATH of only the portable and System32.
- `post-install.bat` does `CD` without `/D` and cmd won't run it from the current directory
  (`NoDefaultCurrentDirectoryInExePath`): start it with `-WorkingDirectory` and `.\`.
- The git-sdk-64 repo strips man pages that pacman still lists; take files from the package
  archives (`pacman -Sw`), not from the SDK disk. Use `-Sy` (stale lists 404) and `-dd` for
  download-only (a stale SDK has dependency conflicts). This bsdtar can't read `-T -`.
- 2.46 needs `git-ref-ucrt64` overrides to build on UCRT64 (it treated UCRT64 as 32-bit).
- On H: (exFAT) git needs `safe.directory`; the Makefile exports it for every child git.
