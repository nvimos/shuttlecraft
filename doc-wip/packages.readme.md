# What the packages in packages.md are

Explanations from the 2026-11-28 session, grouped like `packages.md`. Only the packages asked
about are here.

## Search and files

- `eza`: modern `ls` (maintained fork of the abandoned `exa`). Colours, icons, git status per
  file (`eza -l --git`), tree view (`eza --tree`), human-readable sizes and dates by default.
- `hexyl`: hex viewer, replaces `xxd`/`hexdump`. Colours bytes by kind (NUL, printable ASCII,
  whitespace, other): `hexyl file.bin | less -R`. Occasional use; `xxd` already ships with vim.
- `dust`: modern `du`. Sorted tree with bars of what takes the space, biggest at the bottom:
  `dust -d 2 /d/ws`. One-shot answer; `ncdu` is the interactive one (browse and delete).
- `file`: tells a file's type from its content. Not needed in `EXTRA_PKGS`: Git for Windows
  already ships it (`usr/bin/file.exe`, file 5.48, with its magic database).

## Git and code

- `delta`: pager for git diffs. Set it as `core.pager`; `git diff`, `log -p` and `show` get syntax
  highlighting, word-level change marks, line numbers and optional side-by-side view.
- `tig`: text-mode git browser. Scroll the log, open a commit's diff, stage hunks
  (`tig status`). Lighter than `lazygit`, which is a full UI for doing things (rebase, branches,
  push).
- `tokei`, `scc`, `cloc`: count lines of code per language (code, comments, blanks). One is
  enough.
  - `tokei` (Rust): fast, clean output.
  - `scc` (Go): as fast, also estimates complexity and COCOMO cost.
  - `cloc` (Perl): the old classic, slow, knows the most languages, can diff two versions.
- `hyperfine`: times commands properly. Warm-up runs, many repeats, mean ± spread, min/max and
  how much faster one command is: `hyperfine 'git status' './out/PortableGit/cmd/git status'`.
  Exports CSV and Markdown; could replace the hand-rolled timing loops in the bench targets.

## Shell and sessions

- `psmux`: ucrt64, 21 MB, no dependencies. tmux-like terminal multiplexer built for Windows
  (PowerShell, Windows Terminal), native. tmux is an msys build that only works inside mintty;
  psmux also works in Windows Terminal and with native programs. Try it alongside tmux.
  Package: `mingw-w64-ucrt-x86_64-psmux`.
- `tmate`: msys, 0.5 MB. tmux fork for sharing a terminal session over the internet (pair
  programming): start it, send the printed SSH link, the other side joins your session.
- `mosh`: msys, 0.7 MB. Mobile shell: SSH replacement that survives disconnects, sleep and
  network changes, with local echo on slow links. Needs mosh on the server too; usually paired
  with tmux there. Pulls in perl, protobuf and openssh.
- Not in pacman: `zellij` (modern Rust multiplexer, no native Windows build), `screen`, `dtach`,
  `abduco`. `wezterm` is (ucrt64, 155 MB, terminal emulator with a built-in multiplexer, 2024
  snapshot), but it's too heavy for the PortableGit; install it with winget if wanted.
- `starship`: shell prompt. One line in `.bashrc` (`eval "$(starship init bash)"`). Shows git
  branch and dirty state, the project's language or tool version, exit code, command duration.
  Same in bash, zsh and fish; config in `~/.config/starship.toml`. A few ms per prompt as a native
  binary, faster than Git Bash's own `__git_ps1`.
- `zoxide`: smarter `cd`. Ranks visited directories by how often and how recently you use them:
  `z rebuild` jumps to `D:\ws\git-rebuild` from anywhere, `zi` picks with fzf. One `eval` line in
  `.bashrc`. Modern `autojump`/`z.sh`. Saves the most typing of the two.
- `mc`: Midnight Commander, two-pane text-mode file manager (Norton Commander style). F-keys (F5
  copy, F6 move, F4 edit in `mcedit`), viewer, archive browsing, FTP/SFTP panels. msys build:
  works in mintty, but mouse and some key combos can be flaky.
- `rlwrap`: adds readline (history, line editing, Ctrl-R) to programs without it:
  `rlwrap sqlite3`, `rlwrap nc host 25`. Only useful with such bare REPLs.
- `tealdeer`: fast `tldr` client. Short example-first cheat sheets: `tldr tar`. Cached offline
  after `tldr --update`. Companion to `man`.
- `watchexec`: reruns a command when files change: `watchexec -e c,h make`,
  `watchexec -r -- node server.js` (`-r` restarts a long-running process). Stand-in for `entr`,
  which isn't in pacman.

## Network and data

- `socat`: connects any two data streams both ways (TCP, UDP, Unix sockets, files, serial
  ports, TLS, a program's stdin/stdout). Port forwarding
  (`socat TCP-LISTEN:8080,fork TCP:host:80`), protocol debugging, TLS wrapping. Powerful,
  cryptic syntax.
- `openbsd-netcat`: `nc`, the simple version of socat for raw TCP/UDP. Port check
  (`nc -zv host 443`), listen (`nc -l 9000`), pipe a file over the network. Take this one if
  only one; socat is for when it isn't enough.
- `aria2`: `aria2c`, command-line download manager for big files. Several connections per file
  (`-x 8`), resume (`-c`), several mirrors at once, BitTorrent and Metalink, URL lists
  (`-i urls.txt`), RPC mode for GUIs. For everyday fetches `wget` and `curl` are enough.
- `rclone`: rsync for cloud storage, 70+ backends (Google Drive, OneDrive, Dropbox, S3, B2,
  SFTP): `rclone sync ~/photos gdrive:photos`. Optional encryption; `rclone mount` shows a remote
  as a drive letter (needs WinFsp). Has `rclone selfupdate`, but the pacman build probably won't
  allow it.
- `yt-dlp`: video downloader. Drop it from the list: the pacman build can't update itself
  (`yt-dlp -U` refuses package-manager installs), the PortableGit has no pacman, so it stays at
  the build-time version until the next `make extras`, and it pulls in Python. yt-dlp needs
  frequent updates because sites change. Use the standalone `yt-dlp.exe` from GitHub in your own
  bin folder (e.g. `A:\bin.home`): no Python, `yt-dlp -U` updates in place,
  `yt-dlp --update-to nightly` for the faster channel.
- `xmlstarlet`: `jq` for XML. Query with XPath, edit, validate, reformat:
  `xmlstarlet sel -t -v '//version' pom.xml`. Handy for `.csproj`, `pom.xml`, config files.
- `tidy`: HTML Tidy. Cleans up and pretty-prints HTML and XML, fixes broken markup:
  `tidy -i -q page.html`. Useful when scraping or reading generated HTML.
- `age`: simple file encryption, modern replacement for `gpg -c`. Small keys (`age-keygen`), no
  keyrings or config, can encrypt to SSH keys: `age -r <pubkey> -o secret.age file`,
  `age -d -i key.txt secret.age`. Good for a backup or a `.env` file you commit.
- `pass`: the standard Unix password manager. One GPG-encrypted file per password in
  `~/.password-store`, which is a git repo (sync with git): `pass insert mail/gmail`,
  `pass -c mail/gmail` (copy to clipboard), `pass generate`. A bash script on `gpg`, which Git for
  Windows already ships. Only worth it instead of an existing password manager.
- `pwgen`: password generator: `pwgen 20 1` (one of 20 characters), `-s` fully random, `-y`
  symbols. `pass generate` and `openssl rand -base64 20` (already in Git Bash) cover the same.
