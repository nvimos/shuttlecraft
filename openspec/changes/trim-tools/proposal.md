# Proposal

## Why

The 2026 setup is a terminal setup: Shuttlecraft is a Git Bash with Linux tools, used from Windows
Terminal, Neovim, and scripts. But the distribution still carries the GUI half of Git for Windows
and a dependency tail the user does not want, and `scripts/extras.sh` installs every package listed
in `packages.md` **with its whole dependency closure** (`pactree -s`), so one wanted tool can drag
in a language runtime nobody asked for.

Measured in the v2.56.1.windows.1 release archive (34,983 files, 2,981 MB unpacked):

- Tcl 8.6: 9 MB; Tk 8.6: 6 MB; plus `wish.exe`, `tclsh.exe`, `tclsh86.exe` and the `cmd\git-gui.exe`
  and `cmd\gitk.exe` shims, the `git-gui`/`gitk` scripts under both `ucrt64\share` and `usr\share`,
  and the `git-gui.1`/`gitk.1`/`tclsh.1` man pages. All of it exists to open a window.
- Perl: 47 MB under `perl` paths plus 23 MB in `usr\lib\perl5`.
- `expect` (in `packages.md`, "used by my scripts") depends on `tcl`.
- Direct Perl dependencies among the listed tools: `parallel`, `ack`, `tig`, `git-crypt`, `fish`,
  `mosh`, `cloc`; `cloc` also pulls `perl-parallel-forkmanager`.

The decision: no GUI (`git-gui`, `gitk`, Tcl/Tk) and **no Perl in the distribution** — which retires
`parallel`, `expect`, `cloc`, `ack`, `tig`, `git-crypt`, `fish` and `mosh` in one rule instead of
eight separate arguments.

## What Changes

- Git is built without the GUI: `NO_TCLTK = YesPlease` next to `NO_GETTEXT` in `config-mak`
  (`Makefile`), so `git-gui`, `gitk`, `wish` and their scripts are not built.
- Anything build-extra's PortableGit still brings in (Tcl, Tk, the `git-gui`/`gitk` scripts under
  `ucrt64\share` and `usr\share`, `cmd\git-gui.exe`, `cmd\gitk.exe`, the man pages) is pruned in the
  Shuttlecraft assembly step, so the result does not depend on the file list of a repo we do not own.
- `packages.md`: remove `parallel`, `expect`, `cloc`, `ack`, `tig`, `git-crypt`, `fish` and `mosh`.
  The reason is one rule, not eight judgements: **no Perl in the distribution**, and every one of
  those pulls `perl` into the closure (`cloc` also `perl-parallel-forkmanager`). Each removal gets
  a line in `packages.readme.md` saying so, next to the explanations that are already there.
- `scripts/extras.sh` grows a guard: after resolving the dependency closure it fails if the closure
  contains `perl`, `tcl`, `tk` or `parallel`, unless `--allow-perl` / `--allow-tcl` is passed, so a
  future tool cannot silently bring the runtime back.
- `scripts/smoke.sh` asserts the absence, not just the presence: no `perl.exe`, `wish.exe`,
  `tclsh*.exe`, `git-gui.exe`, `gitk.exe`, `parallel.exe` in the installed tree, and the tool count
  in `etc/package-versions.txt` matches what `packages.md` asks for.
- `README.md` / `packages.readme.md`: the tool set is a choice, not an accident; say what is
  deliberately absent and why.

## Open Questions

- **Zero Perl, including Git's own scripts?** The rule "no Perl in the distribution" also removes
  `git svn`, `git send-email`, the `git add --interactive` helper and `git-cvsserver`, and the
  `perl-*` packages the msys `git` package depends on (`NO_PERL=YesPlease`). That is the only way
  to keep the rule absolute; confirm nothing you use depends on them.
- **The guard's exceptions:** `--allow-perl` / `--allow-tcl` as escape hatches, or no flag at all
  so the rule cannot be bent by accident?
- **GUI leftovers that are not Tcl:** `git-gui--askpass` is used by some credential flows. Drop it
  with the rest, or keep the askpass shim?
- **Is the goal size or taste?** These removals are ~15 MB (Tcl/Tk) plus ~70 MB (Perl) out of
  2,981 MB. The 595 MB of duplicated `git-*.exe` in `usr\lib\git-core` is a different problem, see
  `installer-hardlinks`. If size is the goal, that proposal matters more.
- **`packages.md` is a wish list, not a build list.** Today everything in it is installed. Should
  it stay one list, or split into "installed" and "candidates" so a thought does not become a
  download?

## Capabilities

### New Capabilities
- `tool-set-is-a-decision`: what Shuttlecraft ships is an explicit list with a stated reason per
  tool, and the build refuses to grow a language runtime by accident.

## Impact

- `Makefile`: `NO_TCLTK` in `config-mak`, a prune step in `shuttlecraft`.
- `packages.md`, `packages.readme.md`: the drop list and the reasons.
- `scripts/extras.sh`: dependency-closure guard.
- `scripts/smoke.sh`: absence checks and the tool count.
- `README.md`: a short "what is not included" note.
