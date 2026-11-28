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

The user's words: disable the Git UI, the Tcl/Tk-based tools, and the tools that pull in
`parallel`; maybe drop `parallel` itself.

## What Changes

- Git is built without the GUI: `NO_TCLTK = YesPlease` next to `NO_GETTEXT` in `config-mak`
  (`Makefile`), so `git-gui`, `gitk`, `wish` and their scripts are not built.
- Anything build-extra's PortableGit still brings in (Tcl, Tk, the `git-gui`/`gitk` scripts under
  `ucrt64\share` and `usr\share`, `cmd\git-gui.exe`, `cmd\gitk.exe`, the man pages) is pruned in the
  Shuttlecraft assembly step, so the result does not depend on the file list of a repo we do not own.
- `packages.md`: remove `parallel`, `expect` and `cloc`. The other Perl-dependent tools
  (`ack`, `tig`, `git-crypt`, `fish`, `mosh`) are decided in the open questions below; each removal
  gets a line in `packages.readme.md` saying why, next to the explanations that are already there.
- `scripts/extras.sh` grows a guard: after resolving the dependency closure it fails if the closure
  contains `perl`, `tcl`, `tk` or `parallel`, unless `--allow-perl` / `--allow-tcl` is passed, so a
  future tool cannot silently bring the runtime back.
- `scripts/smoke.sh` asserts the absence, not just the presence: no `perl.exe`, `wish.exe`,
  `tclsh*.exe`, `git-gui.exe`, `gitk.exe`, `parallel.exe` in the installed tree, and the tool count
  in `etc/package-versions.txt` matches what `packages.md` asks for.
- `README.md` / `packages.readme.md`: the tool set is a choice, not an accident; say what is
  deliberately absent and why.

## Open Questions

- **"Tools that pull in parallel":** GNU `parallel` (a package, depends on `perl`) or
  `Parallel::ForkManager` (a Perl module, pulled by `cloc`)? Both end at Perl, so the guard above
  covers either reading, but the drop list differs.
- **Which of the Perl tools stay?** `tig` is a text-mode UI the user might actually use, and
  `fish`/`mosh` are shells/remote tools that happen to be Perl scripts. Keep them and accept Perl,
  or drop them and go to zero Perl?
- **Zero Perl, i.e. `NO_PERL=YesPlease`?** That also removes Git's own Perl scripts
  (`git svn`, `git send-email`, `git add --interactive`'s helper, `git-cvsserver`) and the
  `perl-*` packages Git's msys package depends on. Bigger win (another ~70 MB), but a Git that
  cannot do `send-email`. Acceptable?
- **`expect`?** It is listed under "used by my scripts" but nothing in this repo uses it. Confirm
  before dropping.
- **GUI leftovers that are not Tcl:** `git-gui--askpass` is used by some credential flows. Drop it
  with the rest, or keep the askpass shim?
- **Is the goal size or taste?** These removals are ~15 MB (Tcl/Tk) plus ~70 MB (Perl) out of
  2,981 MB. The 594 MB of duplicated `git-*.exe` in `usr\lib\git-core` is a different problem, see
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
