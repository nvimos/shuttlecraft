# Packages that need Perl

Shuttlecraft ships no Perl, so none of these is installed: `extras.sh` reads only
[packages.md](packages.md). Plain text on purpose, no code block.

- `ack`: a Perl program (with `perl-file-next`). `rg` does the job.
- `mosh`: the `mosh` command is a Perl script. `ssh` with `tmux` instead.
- `tig`: the pacman package depends on the msys `git`, which needs Perl. Git for Windows' own
  bundle carries one too; `prune.ps1` removes it. `lazygit` or `gitui` instead.
- `git-crypt`: the same dependency. `sops` or `age` for secrets in a repo.
- `moreutils` stays in packages.md, without its Perl scripts: `chronic`, `combine`, `ts`, `vidir`,
  `vipe`, `zrun`.
- Git's own Perl commands: `git send-email`, `git svn`, `git archimport`, `git cvs*` (`NO_PERL`).

`fish`, `man-db` and `groff` stay: pacman lists Perl for groff, but only its helper scripts use it.
