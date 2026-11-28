# Tasks

## 1. Git without the GUI

- [ ] 1.1 `Makefile`: add `NO_TCLTK = YesPlease` to `config-mak`, next to `NO_GETTEXT`
- [ ] 1.2 Prune what the PortableGit still brings: `tcl8.6`, `tk8.6`, `wish.exe`, `tclsh*.exe`,
      `git-gui`/`gitk` under `ucrt64\share` and `usr\share`, `cmd\git-gui.exe`, `cmd\gitk.exe`,
      `git-gui*.exe`, and their man pages
- [ ] 1.3 Check nothing starts them: `git gui`, `gitk` fail with a clear "not included" rather
      than a missing-DLL error

## 2. The tool list

- [ ] 2.1 Remove `parallel`, `expect`, `cloc` from `packages.md`
- [ ] 2.2 Decide the Perl-dependent ones (`ack`, `tig`, `git-crypt`, `fish`, `mosh`) and record
      each decision in `packages.readme.md` with its reason
- [ ] 2.3 Decide on `NO_PERL` (drops Git's own Perl scripts and ~70 MB), and if yes, remove the
      `perl-*` dependencies the msys `git` package brings
- [ ] 2.4 Split `packages.md` into installed and candidates, or state in the file that it is the
      installed list

## 3. Guard against regressions

- [ ] 3.1 `scripts/extras.sh`: after `pactree -s`, fail if the closure contains `perl`, `tcl`,
      `tk` or `parallel`, unless `--allow-perl` / `--allow-tcl` is given
- [ ] 3.2 `scripts/smoke.sh`: assert absence of `perl.exe`, `wish.exe`, `tclsh*.exe`,
      `git-gui.exe`, `gitk.exe`, `parallel.exe`, and that `etc/package-versions.txt` matches
      `packages.md`
- [ ] 3.3 Measure the new unpacked and packed size, and record it in the proposal or CLAUDE.md

## 4. Docs

- [ ] 4.1 `README.md`: a short "what is not included, and why"
