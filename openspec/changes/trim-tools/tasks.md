# Tasks

## 1. Git without the GUI

- [x] 1.1 `Makefile`: add `NO_TCLTK = YesPlease` to `config-mak`, next to `NO_GETTEXT`
- [x] 1.2 Prune what the PortableGit still brings: `tcl8.6`, `tk8.6`, `wish.exe`, `tclsh*.exe`,
      `git-gui`/`gitk` under `ucrt64\share` and `usr\share`, `cmd\git-gui.exe`, `cmd\gitk.exe`,
      `git-gui*.exe`, and their man pages
- [x] 1.3 (CI run 49047846937: both say "not included") (follow-up) Check nothing starts them: `git gui`, `gitk` fail with a clear "not included" rather
      than a missing-DLL error

## 2. The tool list

- [x] 2.1 Remove `parallel`, `expect`, `cloc`, `ack`, `tig`, `git-crypt` and `mosh` from
      `packages.md`; `fish` stays (2026-12-13: it does not hurt, and it runs without Perl). The
      Perl part is on the `no-perl` branch
      (was: all eight, decided: no Perl in the distribution)
- [x] 2.2 In `packages.readme.md`, record each removal with that one reason, not eight different
      ones
- [ ] 2.3 Confirm `NO_PERL` (Git's own Perl scripts go too, ~70 MB), and if yes, drop the
      `perl-*` dependencies the msys `git` package brings
- [x] 2.4 Split `packages.md` into installed and candidates, or state in the file that it is the
      installed list

## 3. Guard against regressions

- [x] 3.1 `scripts/extras.sh`: after `pactree -s`, fail if the closure contains `perl`, `tcl`,
      `tk` or `parallel`, unless `--allow-perl` / `--allow-tcl` is given
- [x] 3.2 `scripts/smoke.sh`: assert absence of `perl.exe`, `wish.exe`, `tclsh*.exe`,
      `git-gui.exe`, `gitk.exe`, `parallel.exe`, and that `etc/package-versions.txt` matches
      `packages.md`
- [ ] 3.3 Measure the new unpacked and packed size, and record it in the proposal or CLAUDE.md

## 4. Docs

- [x] 4.1 `README.md`: a short "what is not included, and why"

## Decisions

- No GUI at all (2026-12-12): also gitweb, the askpass dialogs, Git Credential Manager (helper is now
  `wincred`), mintty with `git-bash.exe`, tkinter. `git-cmd.exe` and `headless-git.exe` stay (no
  window of their own). GUI-capable programs inside other packages (`heif-view`, `pango-view`) stay.
- Removal is `scripts/prune.ps1`, run by `make shuttlecraft`.
- Drop `parallel` (and moreutils' `parallel.exe`), `expect`, `cloc`. Perl and the packages that
  need it are removed on the `no-perl` branch; `fish` stays.
- 3.1: `tcl`/`tk` are left out of the closure instead of failing (sqlite and Python depend on
  them); GNU `parallel` fails the build. Perl is allowed.
- 3.2: smoke checks that no left-out package is listed, not a full match with `packages.md`.

## Follow-up tests (not run)

- [ ] 1.3 `git gui` / `gitk` in a built Shuttlecraft: "not a git command" / "command not found",
      no missing-DLL error
- [ ] 3.3 Measure the unpacked and packed size and record it
- [ ] `make git shuttlecraft smoke`: needs the `D:` Dev Drive (UAC mount), so nothing was built;
      `prune.ps1` was only run on a copy of the installed GUI files
- [ ] Check the `extras.sh` closure guard with the real pacman database
- [ ] HTTPS clone with a password through `wincred`; ssh passphrase prompt in the terminal

## Later: no Perl (2026-12-12)

Reverses the "Perl stays" decision: see packages.perl.md.

- [ ] 4.1 Full build and smoke: `man git`, `fish`, `git add -p`, `err 5` work without Perl
