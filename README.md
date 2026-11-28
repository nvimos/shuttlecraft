# Shuttlecraft

A Git for Windows distribution for people who come from Linux: Git Bash with a faster git and
a well-stocked toolbox, so `rg`, `fd`, `jq`, `fzf`, `tmux`, `rsync` and friends are there
without winget.

Windows only (10 and 11, 64-bit).

## What is different from Git for Windows

- **Faster git.** Built without gettext (English only) and with the mimalloc allocator, which
  upstream Git for Windows dropped in 2.56. On a 200k-file repo, `git status` is back at 2.46
  speed instead of more than twice as slow, and git starts up about twice as fast as the official
  build.
- **Optimized builds.** Releases are built for x86-64-v3 (AVX2: Intel Haswell / AMD Excavator,
  2013 and newer). A local build uses `-march=native`.
- **Extra tools**, from MSYS2 packages and built from source with go and cargo. The lists are
  `doc-wip/packages.md` and `doc-wip/packages.go-cargo.md`.
- **Git defaults that use the tools.** `etc/shuttlecraft.gitconfig`, included from the system
  config: delta as the pager (diff, log, show, blame, `add -p`), difftastic for `git difftool`,
  zdiff3 conflicts, histogram diffs, `fetch.prune`, `push.autoSetupRemote`, rerere. Anything in
  your `~/.gitconfig` wins.
- **Man pages.** `man ls`, `man rsync`, `git <cmd> --help` in the terminal (`help.format=man`).
  Library API pages (section 3), Tcl/Tk pages and translations are left out.

It is built on the official Git for Windows SDK and its PortableGit layout, so `git-bash.exe`,
`cmd\git.exe` and Git Credential Manager work as usual.

## Install a release

1. Download `Shuttlecraft-<version>.7z` from
   [Releases](https://github.com/nvimos/shuttlecraft/releases). Optionally check it against the
   `.sha256` file:

   ```powershell
   (Get-FileHash -Algorithm SHA256 Shuttlecraft-2026-11-28.7z).Hash
   ```

2. Unpack it with [7-Zip](https://www.7-zip.org/) to a folder on an NTFS drive, for example
   `C:\Tools`. That gives `C:\Tools\Shuttlecraft`. (FAT/exFAT drives work but git warns about
   "dubious ownership", because they don't record file owners.)

3. Hook it into Windows: adds `Shuttlecraft\cmd` to your user PATH and a "Shuttlecraft"
   profile to Windows Terminal. `-WhatIf` shows what it would do.

   ```powershell
   pwsh C:\Tools\Shuttlecraft\install-setup.ps1
   ```

4. If Git for Windows is installed, it comes first on PATH (the machine PATH wins over the user
   PATH). Uninstall it to switch:

   ```powershell
   winget uninstall --id Git.Git -e
   ```

Your `~/.gitconfig`, SSH keys and saved credentials are not touched.

To update, close every Git Bash, unpack the new release over the old folder (or into a new
folder and delete the old one).

## Build it yourself

Needs Windows 10/11, PowerShell 7 (`pwsh`), GNU make for Windows (`winget install
ezwinports.make`), git, and about 25 GB on an NTFS or ReFS drive (not FAT/exFAT: the build needs
hard links). The Git for Windows SDK is downloaded by the build; no installer is needed.

```powershell
git clone https://github.com/nvimos/shuttlecraft
cd shuttlecraft
make help                 # every target, grouped
make fetch                # the SDK (~1.3 GB) and the sources
make go-cargo-deps        # go and rust, into the SDK only
make flags git            # build git (no gettext, mimalloc, -march=native)
make shuttlecraft         # out\Shuttlecraft: PortableGit + this git + tools + man pages
make install D=C:/Tools/Shuttlecraft
make install-setup D=C:/Tools/Shuttlecraft
```

The SDK goes next to the clone (`..\git-sdk-64`, `SDK=` to change it).

Settings, as `make` variables or in a `local.mk` next to the Makefile:

| variable | default | what |
|---|---|---|
| `CPU` | `native` | `-march` for git and cargo builds; releases use `x86-64-v3` |
| `NO_GETTEXT` | `YesPlease` | empty = translated git |
| `MIMALLOC` | `YesPlease` | empty = git's default allocator |
| `GIT_REF` | a425493416 | git commit to build; `mimalloc.patch` is made for it |
| `PACKAGES_MD` | `doc-wip/packages.md` | the MSYS2 tool list |
| `GO_CARGO_MD` | `doc-wip/packages.go-cargo.md` | the go and cargo tool list |
| `D` / `DEST` | `A:/applications/Shuttlecraft` | where `make install` puts it |

To add a tool, put its name in one of the two lists and run `make extras` (MSYS2 packages; the
native ucrt64 build is taken when there is one) or `make extras-go-cargo`.

`make bench`, `bench-git` and `bench-status` compare the installed Git for Windows with this
build; the reports go to `bench/`.

## Releases

`.github/workflows/release.yml` builds Shuttlecraft on a Windows runner with `CPU=x86-64-v3`
on every push to `master` and publishes a release tagged with the date (`2026-11-28`; a second
release that day gets `-2`, `-3`, ...). Pushes that only change the README, CLAUDE.md or bench
data don't build.

## License

The build scripts are MIT (LICENSE). A release bundles Git, the MSYS2 runtime and many other
programs under their own licenses, mostly GPL: see THIRD-PARTY.md. `mimalloc.patch` changes
Git's source and is GPL-2.0 like Git.

Shuttlecraft is not Git for Windows and is not endorsed by the Git or Git for Windows projects.
