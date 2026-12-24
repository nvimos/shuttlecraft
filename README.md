# Shuttlecraft

A Git for Windows distribution for people who come from Linux: Git Bash with a faster git and
a well-stocked toolbox, so `rg`, `fd`, `jq`, `fzf`, `tmux`, `rsync` and friends are there
without winget.

Windows only (10 and 11, 64-bit, a CPU with AVX2: 2013 and newer).

What it isn't: not Git for Windows and not endorsed by it, and not a package manager. A release
is one fixed bundle; you replace it as a whole.

```powershell
iwr https://raw.githubusercontent.com/nvimos/shuttlecraft/master/scripts/get-release.ps1 -OutFile get-release.ps1
pwsh ./get-release.ps1 -Dest C:\Tools                    # download, verify, unpack
pwsh C:\Tools\Shuttlecraft\install-setup.ps1 -WhatIf     # what it would change
pwsh C:\Tools\Shuttlecraft\install-setup.ps1             # user PATH + Windows Terminal profile
```

## What's in the box

The headline tools; the full lists are `packages.md` and `packages.go-cargo.md`, with what each
one is in `packages.readme.md`.

| tool | what | why it's here |
|---|---|---|
| `git` | 2.56 without gettext, with mimalloc | faster start-up and `status` on big repos |
| `delta` | diff pager | git's pager by default: syntax colours, line numbers |
| `difft` | syntax-aware diff | `git difftool` |
| `rg`, `fd` | search contents, find files | fast, respect `.gitignore` |
| `fzf` | fuzzy picker | `cdi`, `cz`, history and file pickers |
| `zoxide` | frecent dirs | `cd foo` jumps to the dir you mean |
| `eza`, `bat` | `ls`, `cat` | the `ls`/`ll`/`cat` aliases |
| `jq`, `yq`, `mlr` | JSON, YAML, CSV | pipes on structured data |
| `lazygit`, `gitui` | git UIs | staging, history |
| `gh`, `glab` | GitHub, GitLab CLIs | PRs, CI runs |
| `tmux`, `zsh`, `fish` | multiplexer, shells | for those who want them |
| `nvim`, `vim`, `micro` | editors | |
| `rsync`, `rclone`, `restic` | copy, sync, back up | |
| `man` | man pages | `man ls`, `git <cmd> --help` in the terminal |
| `hyperfine`, `tokei` | benchmark, count code | |
| `uv`, `ruff` | Python tools | without a Python install |
| `yazi`, `nnn`, `mc` | file managers | |
| `age`, `minisign` | encrypt, sign | |

Which release you have: `shuttlecraft-version`. A newer one: `shuttlecraft-update-check`, or
watch the repo's releases on GitHub (Watch > Custom > Releases).

## Defaults and your own config

Shuttlecraft comes with defaults that use its tools: aliases, delta as git's pager, zoxide as
`cd`. Aliases are welcome here. And your own config always wins:

| layer | Shuttlecraft's | yours, wins |
|---|---|---|
| git | `etc/shuttlecraft.gitconfig` (included from `etc/gitconfig`) | `~/.gitconfig`, `.git/config` |
| bash | `etc/profile.d/shuttlecraft-*.sh` | `~/.bash_profile`, `~/.bashrc` (run after it) |

```bash
git config --show-origin --get core.pager   # which file a git setting comes from
unalias cat                                 # drop one alias, in ~/.bashrc
```

## What is different from Git for Windows

- **Faster git.** Built without gettext (English only) and with the mimalloc allocator, which
  upstream dropped in 2.56. On a 200k-file repo `git status` is back at 2.46 speed (more than
  twice as fast as the official build), and git starts up about twice as fast.
- **Optimized builds.** Releases target x86-64-v3 (AVX2, 2013 and newer); a local build uses
  `-march=native`.
- **Extra tools** from MSYS2 packages and built with go and cargo: `packages.md`,
  `packages.go-cargo.md`.
- **Git defaults that use the tools.** delta as the pager (diff, log, show, blame, `add -p`),
  difftastic for `git difftool`, zdiff3 conflicts, histogram diffs, `fetch.prune`,
  `push.autoSetupRemote`, rerere.
- **Man pages.** `man ls`, `git <cmd> --help` in the terminal. No section 3 or
  translations.

Built on the official Git for Windows SDK and its PortableGit layout: `bin\bash.exe` and
`cmd\git.exe` work as usual. No GUI (`git gui`, `gitk`, mintty, Git Credential Manager): see
"Not included" in packages.readme.md. No Perl either: no `git send-email`, `git svn`,
`git cvs*`, `ack` or `mosh`: see `packages.perl.md`.

## Install a release

```powershell
winget install 7zip.7zip Microsoft.PowerShell GitHub.cli   # gh: to check the attestation

# get-release.ps1: download the newest release, check its SHA-256 and build attestation, unpack
iwr https://raw.githubusercontent.com/nvimos/shuttlecraft/master/scripts/get-release.ps1 -OutFile get-release.ps1
pwsh ./get-release.ps1 -Dest C:\Tools          # -Tag v2.56.1.windows.1 for another release

pwsh C:\Tools\Shuttlecraft\install-setup.ps1 -WhatIf   # shows what it does
pwsh C:\Tools\Shuttlecraft\install-setup.ps1           # user PATH + Windows Terminal profile

winget uninstall --id Git.Git -e   # if installed: the machine PATH wins over the user PATH
```

`~/.gitconfig`, SSH keys and saved credentials are not touched. To update, run
`pwsh C:\Tools\Shuttlecraft\get-release.ps1 -Dest C:\Tools` and restart your terminals. Each
version unpacks into its own `C:\Tools\Shuttlecraft-<tag>`, and `C:\Tools\Shuttlecraft` is a
junction to the current one; `use-version.ps1 -Link ... -Target ...` switches back. The first
update of a plain folder renames it to `Shuttlecraft-previous`, so close every Git Bash for
that one. By hand: the `.7z` and `.sha256` are on the releases page, and
`gh attestation verify Shuttlecraft-<tag>.7z --repo nvimos/shuttlecraft` checks which build made it.

Uninstall:

```powershell
pwsh C:\Tools\Shuttlecraft\install-setup.ps1 -Uninstall   # PATH entry, Terminal profile; as admin also Defender exclusions
[IO.Directory]::Delete('C:\Tools\Shuttlecraft')            # the junction only
Remove-Item -Recurse -Force C:\Tools\Shuttlecraft-*        # the versions; all else lives in them
```

## Windows notes

**Defender.** A Git Bash feels slow mostly because Defender scans every program start, and a
shell starts many. Excluding the Shuttlecraft folder and its main programs helps a lot; it also
means Defender no longer checks what runs from there. Your call, as admin:

```powershell
pwsh C:\Tools\Shuttlecraft\install-setup.ps1 -Defender -WhatIf   # what it would exclude
pwsh C:\Tools\Shuttlecraft\install-setup.ps1 -Defender           # and -Uninstall removes it
```

Your workspaces are not excluded. By hand, the two that matter most:

```powershell
Add-MpPreference -ExclusionPath 'C:\Tools\Shuttlecraft'
Add-MpPreference -ExclusionProcess 'C:\Tools\Shuttlecraft\usr\bin\bash.exe', 'C:\Tools\Shuttlecraft\ucrt64\bin\git.exe'
```

**Long paths.** `core.longpaths` is on, so git handles paths over 260 characters. Other
programs need Windows' own switch (admin, then sign out and in):

```powershell
Set-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem LongPathsEnabled 1
```

**WSL.** Shuttlecraft's git and the git inside WSL are two installs with two configs. Use the
one that owns the files: Shuttlecraft for repos on `C:\`, WSL's git for repos in the Linux file
system. Windows git on `\\wsl$\...` repos is slow and gets file modes wrong. Line endings:
Shuttlecraft keeps Git for Windows' `core.autocrlf=true`; WSL's git should use `input`.

## Build it yourself

```powershell
winget install Microsoft.PowerShell ezwinports.make Git.Git   # git only to clone

git clone https://github.com/nvimos/shuttlecraft
cd shuttlecraft
make help                 # every target
make fetch                # the SDK (~1.3 GB, to ..\git-sdk-64) and the sources
make go-cargo-deps        # go and rust, into the SDK only
make flags git            # git: no gettext, mimalloc, -march=native
make shuttlecraft         # out\Shuttlecraft
make install D=C:/Tools/Shuttlecraft
make install-setup D=C:/Tools/Shuttlecraft
```

The build needs about 25 GB free (the SDK, sources, go/cargo caches and build output); the
finished Shuttlecraft is about 2.4 GB.

```powershell
make shuttlecraft CPU=x86-64-v3     # portable build, like the releases
make git MIMALLOC= NO_GETTEXT=      # git's own allocator, translated
make extras                         # after adding a name to packages.md
make extras-go-cargo                # after adding one to packages.go-cargo.md
make bench-status N=5               # official vs this build; reports in bench/
make bench-publish                  # keep the newest report in bench/published (tracked)
make bump                           # newest Git for Windows tag: carries the patch over
make bump TAG=v2.56.0.windows.4     # a given tag
make update                         # bump, then rebuild everything
cp local.mk.example local.mk        # keep the SDK and out/ outside the clone
```

| folder | what |
|---|---|
| `etc/` | shipped into Shuttlecraft's `etc/`: git defaults, bash profile, completions |
| `patches/` | `mimalloc.<tag>.patch`; its tag is the git that gets built |
| `scripts/` | what the Makefile runs |
| `packages*.md` | the tool lists and what each tool is |
| `bench/` | benchmark history and reports |

Settings go on the command line, as environment variables or in `local.mk`:

| variable | default | what |
|---|---|---|
| `CPU` | `native` | `-march` for git and cargo builds |
| `NO_GETTEXT` | `YesPlease` | empty = translated git |
| `MIMALLOC` | `YesPlease` | empty = git's default allocator |
| `GIT_REF` | from `patches/mimalloc.<tag>.patch` | Git for Windows tag to build |
| `PACKAGES_MD` | `packages.md` | MSYS2 tool list |
| `GO_CARGO_MD` | `packages.go-cargo.md` | go and cargo tool list |
| `SDK` | `../git-sdk-64` | where the SDK goes |
| `D` / `DEST` | `A:/applications/Shuttlecraft` | `make install` target |

## Releases

Every push to `master` builds on a GitHub Windows runner (`CPU=x86-64-v3`) and publishes a
release tagged like the git it builds: `v2.56.1.windows.1`, a rebuild of the same git
`v2.56.1.windows.1-2`, ... Git moves only with `make bump` and a commit. Pushes that only change
the README, CLAUDE.md or bench data don't build. See `.github/workflows/release.yml`.

After every release, `check-release.yml` installs it on a clean runner the way a user does
(`get-release.ps1`, `install-setup.ps1`), runs `scripts/check-build.sh` in it and uninstalls it.
`make check-build` runs the same checks on a local build.

`bump.yml` looks for a new Git for Windows tag every day. It pushes a `bump/<tag>` branch when the
patches carry over (merge it by hand), or opens an issue when one conflicts. Then, in this order:
fix it by hand (`make bump TAG=<tag>` prints the steps); or release that tag without mimalloc
(`MIMALLOC=`, slower `status` on big repos, but current). A security release is never held back
for the patch.

## License

The build scripts are MIT (LICENSE). A release bundles Git, the MSYS2 runtime and many other
programs under their own licenses, mostly GPL: see THIRD-PARTY.md. `patches/mimalloc.<tag>.patch` changes
Git's source and is GPL-2.0 like Git.

Shuttlecraft is not Git for Windows and is not endorsed by the Git or Git for Windows projects.
