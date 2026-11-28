# Which pacman packages go into the PortableGit (EXTRA_PKGS)?

Goal: a Git Bash stocked like a Linux box, so tools don't need winget. Packages listed in
`EXTRA_PKGS` (Makefile) are added by `make extras` (also run by `make portable`) with all their
dependencies, from the package archives.

- `msys` packages are Unix-style tools: they understand `/c/...` paths, but start slower (they go
  through the MSYS runtime).
- `ucrt64` packages are native Windows programs, faster to start. Package name:
  `mingw-w64-ucrt-x86_64-<name>`. Prefer them when both exist.
- Versions as offered on 2026-11-28. Look around with `make shell`, then `pacman -Ss <word>`,
  `pacman -Si <pkg>`, `pacman -Ql <pkg>`.

Mark each line: keep / drop / later.

## Already in EXTRA_PKGS

- `bc` (msys 1.08.2)
- `man-db` (msys 2.13, pulls in groff)
- `mingw-w64-ucrt-x86_64-git-doc-man` (git's man pages)

## Used by the scripts in A:\bin.home

| tool | repo | version | note |
|---|---|---|---|
| `jq` | msys, ucrt64 | 1.8.2 | |
| `parallel` | msys | 20261122 | |
| `moreutils` | msys | 0.70 | `ts`, `sponge`, `vipe` |
| `fd` | ucrt64 | 10.5.2 | |
| `just` | msys, ucrt64 | 1.59.0 | |
| `sd` | ucrt64 | 1.1.0 | |
| `bottom` | ucrt64 | 0.15.0 | command `btm` |
| `rsync` | msys | 3.5.2 | |
| `pv` | msys | 1.12.7 | |
| `zip`, `unzip`, `p7zip` | msys | | |
| `wget` | msys, ucrt64 | 1.25.0 | |
| `whois` | msys | 5.6.6 | |
| `lynx`, `w3m` | msys | | |
| `imagemagick` | ucrt64 | 7.1.2 | `convert`, `identify` |
| `yq` | ucrt64 | 4.54.3 | |
| `procps-ng` | msys | 4.0.7 | `watch`, `ps`, `free` |
| `expect` | msys | 5.45.4 | |
| `zsh` | msys | 5.9.2 | |
| `vim` | msys | 9.2 | |

## Search and files

| tool | repo | version |
|---|---|---|
| `ripgrep` | ucrt64 | 16.0.0 |
| `ack` | msys | 3.10.0 |
| `fzf` | ucrt64 | 0.75.0 |
| `bat` | ucrt64 | 0.26.1 |
| `eza` | ucrt64 | 0.23.5 |
| `tree` | msys | 2.3.2 |
| `ncdu` | msys | 1.24.1 |
| `dust` | ucrt64 | 1.2.8 |
| `hexyl` | ucrt64 | 0.17.0 |
| `dos2unix` | msys | 7.5.7 |

## Git and code

| tool | repo | version |
|---|---|---|
| `delta` (diff pager) | ucrt64 | 0.22.0 |
| `lazygit` | ucrt64 | 0.66.3 |
| `tig` | msys | 2.6.1 |
| `github-cli` (`gh`) | ucrt64 | 2.106.0 |
| `shfmt` | ucrt64 | 3.14.1 |
| `ctags` | msys, ucrt64 | 6.2.1 |
| `tokei`, `scc`, `cloc` | ucrt64, msys | |
| `hyperfine` | ucrt64 | 2.0.0 |

## Shell and sessions

| tool | repo | version |
|---|---|---|
| `tmux` | msys | 3.8 |
| `fish` | msys | 4.9.3 |
| `starship` | ucrt64 | 1.27.0 |
| `zoxide` | ucrt64 | 0.10.0 |
| `mc` | msys | 4.8.33 |
| `rlwrap` | msys | 0.48 |
| `tealdeer` (`tldr`) | ucrt64 | 1.9.1 |
| `watchexec` | ucrt64 | 2.8.0 |

## Network and data

| tool | repo | version |
|---|---|---|
| `socat` | msys | 1.8.1 |
| `openbsd-netcat` | msys | 1.234 |
| `aria2` | ucrt64 | 1.37.0 |
| `rclone` | ucrt64 | 1.76.0 |
| `yt-dlp` | ucrt64 | 2026.11.23 |
| `sqlite` | msys, ucrt64 | 3.54.1 |
| `xmlstarlet` | ucrt64 | 1.6.1 |
| `tidy` | ucrt64 | 5.8.0 |
| `age` | ucrt64 | 1.3.2 |
| `pass` | msys | 1.7.4 |
| `pwgen` | msys | 2.08 |

## Heavy (many dependencies), only if wanted

| tool | version |
|---|---|
| `python`, `uv` | 3.14.10, 0.13.10 |
| `nodejs` | 26.13.1 |
| `go` | 1.27.4 |
| `rust` | 1.100 |
| `neovim` | 0.12.6 |
| `ffmpeg` | 9.1 |
| `cmake`, `ninja`, `gcc`, `make`, `clang` | |

## Not in pacman (keep winget/scoop)

shellcheck, php, dig/host, nmap, exiftool, htop, screen, units, pandoc, glow, direnv, duf, entr,
lsof, httpie, xh, miller, gron, ugrep, ag.

Stand-ins from the lists above: `bottom` for htop, `tmux` for screen, `watchexec` for entr,
`dust` for duf.

## Proposed first set

The script tools plus search and git:

```
jq parallel moreutils fd ripgrep ack fzf bat eza tree rsync pv zip unzip p7zip wget just sd yq
delta lazygit tig github-cli shfmt hyperfine tmux procps-ng ncdu socat dos2unix
```

ucrt64 ones need the `mingw-w64-ucrt-x86_64-` prefix in `EXTRA_PKGS`. Then `make extras`.

## Cost of the man pages (measured)

The PortableGit is 504.7 MB with extras. Of that:

| part | size | files |
|---|---:|---:|
| man pages, English, section 3 (C and Perl library APIs) | 40.4 MB | 11,168 |
| man pages, English, other sections (commands, config, Tcl) | 7.2 MB | 1,712 |
| man pages, translations | 2.2 MB | 328 |
| groff (renders the pages) | 11.3 MB | 783 |
| man-db (man, apropos, whatis) | 3.1 MB | 12 |

- git's own pages are 1.2 MB of that (201 files).
- Without section 3 (library APIs, rarely needed in a shell) and translations, man costs about
  21 MB in total: 7.2 MB of pages plus groff and man-db.
- Decide: drop man3 and translations in `extras.sh`?
