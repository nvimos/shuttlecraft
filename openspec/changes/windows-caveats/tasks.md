# Tasks

## 1. Default

- [x] 1.1 `etc/shuttlecraft.gitconfig`: `[core] longpaths = true`, with a comment
- [x] 1.2 Check: clone a repo with a 300-character path into a temp dir (314 characters, installed Shuttlecraft git 2.56.1: missing with `core.longpaths=false`, checked out with `true`)

## 2. README "Windows notes"

- [x] 2.1 Defender: the cause, the two `Add-MpPreference` lines (path, processes), the trade-off
- [x] 2.2 Long paths: what `core.longpaths` covers, the `LongPathsEnabled` registry value for the rest
- [x] 2.3 WSL: two gits, which to use where, `\\wsl$` repos, autocrlf on each side
