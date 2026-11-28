# Proposal

## Why

The usual Git Bash friction on Windows isn't covered: Defender scanning every `fork` makes the
shell and builds slow; deep `node_modules` or monorepo paths hit the 260-character limit; and
people with WSL mix up which git, which ssh-agent and which line endings apply where. Some of it
Shuttlecraft can just fix by default; the rest needs a short, honest section.

## What Changes

- Defaults (in `etc/shuttlecraft.gitconfig`):
  - `core.longpaths = true`: git handles paths over 260 characters (the Git for Windows
    installer offers this; PortableGit leaves it off)
- README "Windows notes":
  - Defender: why a Git Bash feels slow (every process start is scanned), the two exclusions
    that help (the Shuttlecraft folder as a path, `bash.exe`/`git.exe` as processes), the
    one-line `Add-MpPreference` commands, and the trade-off of excluding. Not automated:
    it needs admin and is a security decision.
  - Long paths: `core.longpaths` is on; Windows' own `LongPathsEnabled` (admin, one registry
    value) helps other programs too.
  - WSL: Shuttlecraft's git and WSL's git are separate installs with separate configs; use the
    one that owns the files (repos under `\\wsl$` from Windows git are slow and confuse
    file modes); `core.autocrlf` stays Git for Windows' default (true), WSL's git should use
    `input`.
- Branding goes into `readme-fast-path` (what it is / isn't).

## Capabilities

### Modified Capabilities
- `git-defaults`: adds `core.longpaths`.

## Impact

- `etc/shuttlecraft.gitconfig`: one setting.
- `README.md`: a "Windows notes" section.
