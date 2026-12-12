# What the packages in packages.md are

Explanations from the 2026-11-28 session, grouped like `packages.md`. Only the packages asked
about are here.

## Used by my scripts

- `procps-ng` (msys, 2.6 MB): the usual Linux procps package, ported. Gives `free`, `top`,
  `watch`, `pgrep`, `pkill`, `pidof`, `pmap`, `uptime`, `vmstat` and `w`, reading the process
  list through the MSYS runtime's `/proc`. Its `ps` is installed as `procps`, because Git Bash
  already has its own simpler `ps` from the MSYS runtime. It only sees Windows processes as
  MSYS reports them; `watch` is the one used most.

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
- `tokei`, `scc`: count lines of code per language (code, comments, blanks). One is
  enough.
  - `tokei` (Rust): fast, clean output.
  - `scc` (Go): as fast, also estimates complexity and COCOMO cost.
- `hyperfine`: times commands properly. Warm-up runs, many repeats, mean ± spread, min/max and
  how much faster one command is: `hyperfine 'git status' './out/PortableGit/cmd/git status'`.
  Exports CSV and Markdown; could replace the hand-rolled timing loops in the bench targets.
- `github-cli` (Go, ucrt64): command `gh`, GitHub's official CLI. Pull requests
  (`gh pr create`, `gh pr checkout 123`, `gh pr view --web`), issues, Actions runs
  (`gh run watch`), releases, gists, cloning (`gh repo clone owner/repo`), and `gh api` for any
  REST/GraphQL call. `gh auth login` once; it can also act as git's credential helper. The
  GitLab counterpart is `glab`. Package: `mingw-w64-ucrt-x86_64-github-cli`.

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
- `fastfetch`: ucrt64, 3.9 MB, no dependencies. Prints OS, kernel, CPU, GPU, memory, disks,
  shell, terminal and uptime next to an ASCII logo. Fast C successor of the abandoned `neofetch`.
  Package: `mingw-w64-ucrt-x86_64-fastfetch`. Alternatives in pacman: `screenfetch` (old bash
  script, slow), `onefetch` (the same idea for a git repo: languages, authors, size).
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
- `ldns`: ucrt64, 2.4 MB, needs openssl. Gives `drill`, a dig clone from NLnet Labs with
  nearly the same syntax and output: `drill example.com MX`, `drill @1.1.1.1 example.com`,
  `drill -T` traces from the root, `-D` checks DNSSEC. pacman has no `dig`, `host` or bind
  utilities. Package: `mingw-w64-ucrt-x86_64-ldns`.
- `dnslookup`: ucrt64, 12.7 MB, no dependencies. AdGuard's DNS lookup tool (Go). Simpler output,
  but it speaks encrypted DNS: `dnslookup example.com https://1.1.1.1/dns-query`, also DoT, DoQ
  and DNSCrypt. Useful for testing resolvers. Package: `mingw-w64-ucrt-x86_64-dnslookup`.
- `age`: simple file encryption, modern replacement for `gpg -c`. Small keys (`age-keygen`), no
  keyrings or config, can encrypt to SSH keys: `age -r <pubkey> -o secret.age file`,
  `age -d -i key.txt secret.age`. Good for a backup or a `.env` file you commit.
- `pass`: the standard Unix password manager. One GPG-encrypted file per password in
  `~/.password-store`, which is a git repo (sync with git): `pass insert mail/gmail`,
  `pass -c mail/gmail` (copy to clipboard), `pass generate`. A bash script on `gpg`, which Git for
  Windows already ships. Only worth it instead of an existing password manager.
- `pwgen`: password generator: `pwgen 20 1` (one of 20 characters), `-s` fully random, `-y`
  symbols. `pass generate` and `openssl rand -base64 20` (already in Git Bash) cover the same.

## Even more

Popular tools from the Linux, Rust (cargo) and Go worlds of the last 5-15 years that pacman has.
All ucrt64 (prefix `mingw-w64-ucrt-x86_64-`) unless marked msys. Sizes are installed size.

Files and system:

- `lsd` (Rust, 2.9 MB, libgit2): "LSDeluxe", a modern `ls` with colours by file type, icons
  (needs a Nerd Font), human sizes, `lsd --tree` and `lsd -l --git`. Takes the same flags as
  `ls`, so `alias ls=lsd` just works. Does the same job as `eza`; eza has more options and
  more active development, lsd is closer to plain `ls`.
- `gdu` (Go, 22 MB): fast interactive disk usage analyzer, the `ncdu` of the Go world, much
  faster on big trees (parallel scan). All three disk tools are kept: `dust` for a quick
  one-shot tree, `ncdu` and `gdu` to browse and delete, `gdu` when the tree is big.
- `procs` (Rust, 3.8 MB): modern `ps`. Coloured, searchable (`procs git`), tree view
  (`procs --tree`), shows ports and memory per process.
- `yazi` (Rust, 38 MB): fast terminal file manager in the `ranger` style: Miller columns
  (parent, current, preview), vim keys, previews of text with highlighting, images, PDFs and
  archives, async I/O so big folders don't block, bulk rename, tabs, Lua plugins. The most
  featureful of the three.
- `lf` ("list files", Go, 6 MB): small `ranger` clone in one binary. Same three-column layout
  and vim keys, but minimal: previews and actions come from shell scripts you configure in
  `lfrc`. Fast start, little to learn if you script.
- `nnn` (msys, 0.1 MB): tiny, very fast file manager, a single list instead of columns. Fewer
  built-in features, extended through plugins (preview, fzf jump, mount). Good on slow machines
  or over SSH.
- `micro` (Go, 13 MB): terminal text editor with normal keys: Ctrl-S save, Ctrl-Q quit,
  Ctrl-C/V copy and paste, Ctrl-Z undo, mouse selection, multiple cursors, syntax highlighting,
  plugins. The modern `nano` for when you don't want vim.

Git:

- `gitui` (Rust, 7.7 MB, libgit2): terminal UI for git, like `lazygit`: panels for status,
  log, stash and branches; stage hunks or lines, commit, push, checkout with single keys. Fast
  on big repos; lazygit has more features (interactive rebase, custom commands).
- `jj` (Rust, 36 MB): Jujutsu, a newer version control system that stores its data in a normal
  git repo, so it works with GitHub and colleagues using git (`jj git clone`, `jj git push`).
  - No staging area: the working copy is always a commit, and edits amend it automatically.
  - Edit any older commit directly; descendants are rebased for you.
  - Conflicts are recorded in commits instead of blocking you.
  - `jj undo` reverts any operation, `jj op log` shows them all.
  Popular since 2024, especially with people who rebase a lot.
- `glab` (Go, 54 MB): GitLab's official CLI, the `gh` for GitLab: merge requests
  (`glab mr create`, `glab mr list`), issues, CI pipelines (`glab ci view`), releases.
- `difftastic` (Rust, 84 MB): command `difft`, a structural diff. It parses both versions with
  tree-sitter (60+ languages) and compares syntax, not lines, so reformatting, moved braces and
  re-wrapping don't show as changes, and it shows the real edits side by side. Use it with
  `git -c diff.external=difft diff` or as `git difftool`. Big because of the grammars.
- `git-crypt` (msys, 0.2 MB, gnupg): encrypts chosen files in a git repo (picked in
  `.gitattributes`, e.g. `secrets.env filter=git-crypt`). They are stored encrypted in the repo
  and on the remote, and decrypted in the working copy for whoever has the key
  (`git-crypt unlock`). The rest of the repo stays normal.

Search and data:

- `ripgrep-all` (Rust, 17 MB): command `rga`, ripgrep that also searches inside files rg
  can't read: PDFs, e-books, Office documents, SQLite databases, and zip/tar/gz archives
  (recursively). It extracts the text through adapters and caches it, so repeat searches are
  fast: `rga 'invoice 2026' ~/Documents`. Some adapters need extra tools (pdftotext, pandoc).
- `atuin` (Rust, 47 MB, sqlite): replaces shell history with a SQLite database. Ctrl-R opens a
  full-screen search with fuzzy matching, and each entry keeps its directory, exit code,
  duration and host, so you can filter by "commands run in this folder" or "only ones that
  succeeded". Optional end-to-end encrypted sync of the history between machines. One `eval`
  line in `.bashrc`.
- `jaq` (Rust, 5.9 MB): a `jq` clone. The same filter language (`jaq '.items[].name'`), but it
  starts faster, is often several times faster on big files, and fixes some of jq's odd corner
  cases. Nearly all jq filters run unchanged. Useful next to `jq` for big JSON; keep `jq` for
  scripts and examples written for it.

Network and web:

- `hurl` (Rust, 7 MB, curl): runs HTTP requests written in plain-text `.hurl` files and checks
  the answers. A file holds a chain of requests (`GET https://api.example.com/users`) each
  followed by assertions (`HTTP 200`, `jsonpath "$.count" > 0`); values can be captured from one
  response and used in the next, e.g. log in, then call with the token. `hurl --test *.hurl` for
  API tests in CI. Like Postman collections, but text files you keep in git.
- `trippy` (Rust, 7.5 MB): command `trip`, a modern `mtr`: traceroute and ping combined in a
  live TUI. For every hop to a host it shows loss, latency (avg, best, worst, jitter) and a
  chart, updating continuously, so you see where a connection gets slow or drops packets:
  `trip example.com`. Also shows the route on a world map and supports ICMP, UDP and TCP probes.
  Needs raw sockets, so run it from an admin shell on Windows.
- `iperf3` (msys, 0.5 MB): measures the real network throughput between two machines. Run
  `iperf3 -s` on one, `iperf3 -c <host>` on the other; it reports Mbit/s per second for TCP, or
  loss and jitter for UDP (`-u`). Tells you whether Wi-Fi, a cable or a VPN is the bottleneck.
  Needs iperf3 on both ends.
- `croc` (Go, 23 MB): sends a file or folder to another computer. `croc send report.pdf`
  prints a code phrase like `7-alpha-bravo-delta`; the other side runs `croc 7-alpha-bravo-delta`
  and gets the file. End-to-end encrypted, works through NAT and firewalls via a public relay,
  resumes broken transfers, any OS. No accounts, no shared folders.
- `miniserve` (Rust, 6.8 MB): serves a folder over HTTP with one command: `miniserve .` and
  open the printed URL from any device on the network. Directory listing, optional upload
  (`-u`), download a folder as zip or tar, password protection, QR code for phones. A better
  `python -m http.server`.

Backup and crypto:

- `restic` (Go, 70 MB): backup program. `restic init` creates a repository (local disk, SFTP,
  S3, B2, or any rclone backend), `restic backup ~/docs` adds a snapshot. Data is split into
  chunks and deduplicated, so each new snapshot only stores what changed, and everything is
  encrypted. `restic snapshots`, `restic restore`, `restic mount` (browse a snapshot), and
  `restic forget --keep-daily 7` to prune.
- `b3sum` (Rust, 1.8 MB): checksums with BLAKE3, a modern hash that is many times faster than
  SHA-256 and uses all cores. Same usage as `sha256sum`: `b3sum file`, `b3sum --check sums.txt`.
  For checking big downloads or copies quickly.
- `minisign` (C, 0.1 MB): signs and verifies files with small Ed25519 keys, the simple
  alternative to `gpg --sign`. `minisign -G` makes a key pair, `minisign -Sm file` signs,
  `minisign -Vm file -P <pubkey>` verifies. Used by some projects for release signatures. The
  signing counterpart of `age`.

Dev:

- `typst` (Rust, 46 MB): a modern replacement for LaTeX. You write markup (`= Heading`,
  `*bold*`, `$x^2$` for maths) with a real scripting language for templates, and
  `typst compile doc.typ` makes a PDF in milliseconds; `typst watch` recompiles on save. Clear
  error messages, no package mess, one binary. For papers, letters, CVs, reports.
- `uv` (Rust, 40 MB): Python package and project manager from Astral (the makers of `ruff`).
  One tool for what pip, venv, pipx, pyenv and poetry each did, 10-100x faster:
  - `uv python install 3.14` downloads a Python, so no pacman python is needed.
  - `uv init`, `uv add requests`, `uv run app.py`: project with a lock file and its own venv.
  - `uvx ruff check` / `uv tool install httpie`: run or install Python CLI tools in isolation
    (like pipx).
  - `uv pip install ...`: a drop-in faster pip.
  - Scripts can declare their dependencies inline, and `uv run script.py` installs them.
- `ruff` (Rust, 24 MB): Python linter and formatter from Astral. `ruff check` (with `--fix`)
  covers the rules of flake8, isort, pyupgrade and many plugins; `ruff format` is a drop-in for
  black. 10-100x faster than those tools, configured in `pyproject.toml`.
- `upx` (C, 3.5 MB): the Ultimate Packer for eXecutables. Compresses an `.exe` or `.dll` (also
  Linux and macOS binaries) to often 30-60% of its size; it unpacks itself in memory when run.
  `upx --best app.exe`. Costs a little start-up time, and antivirus tools sometimes flag packed
  files.
- `chafa` (C, 2.9 MB, cairo, glib2): shows images and animated GIFs in the terminal, as
  coloured Unicode block characters, or as real pixels on terminals with sixel or kitty graphics
  support: `chafa photo.jpg`. Handy for previews over SSH, and `yazi`/`lf` can use it for image
  previews.

In pacman but left out (too heavy or a poor fit for the PortableGit):

- `helix` (205 MB), `duckdb` (304 MB), `podman` (84 MB), `grype` (89 MB, vulnerability scanner),
  `vhs` (needs ffmpeg), `go-task` (58 MB, `just` covers it), `git-filter-repo` (needs msys python),
  `binwalk`, `uutils-coreutils` (Rust coreutils; Git Bash's own coreutils already work).

## Not in pacman

Split by how they are installed. Those marked "(list)" are in `packages.go-cargo.md`, built from
source, and only the programs are copied into the PortableGit.

### cargo (Rust)

- `xh` (list): fast `httpie` clone: `xh post api.example.com/users name=jo` sends JSON, and
  the answer comes back coloured and pretty-printed. One binary, no Python.
- `gping` (list): ping with a live graph in the terminal, several hosts at once:
  `gping 1.1.1.1 8.8.8.8`.
- `broot` (list): tree view you navigate by typing: fuzzy search over the whole tree, sizes,
  open, move and delete from the tree. Also a `cd` helper (`br`).
- `git-absorb` (list): `git absorb` turns your staged fixes into `fixup!` commits for the
  commits they belong to, found automatically; then `git rebase -i --autosquash`. Upstream's
  "absorb" from Mercurial.
- `git-cliff` (list): writes a CHANGELOG from the git history, grouped by conventional commit
  types (feat, fix, ...), template in `cliff.toml`.
- `ast-grep` (list): command `sg`, search and rewrite code by syntax tree instead of text:
  `sg -p 'console.log($A)' -r 'logger.debug($A)'`. Many languages via tree-sitter.
- `typos-cli` (list): command `typos`, a fast spell checker for source code. Knows identifiers
  (camelCase, snake_case), few false positives, `typos -w` fixes.
- `taplo-cli` (list): command `taplo`, formatter, linter and validator for TOML files
  (`Cargo.toml`, `pyproject.toml`).
- `htmlq` (list): `jq` for HTML, with CSS selectors: `curl -s site | htmlq 'a' --attribute href`.
- `oha` (list): HTTP load generator with a live TUI: `oha -n 1000 -c 50 https://localhost:8080`
  shows requests per second and the latency histogram.
- `websocat` (list): `netcat` for WebSockets: connect, listen, bridge to TCP:
  `websocat wss://echo.example.com`.
- `cargo-binstall` (list): installs cargo tools from their published builds instead of compiling
  them: `cargo-binstall ripgrep`. Without a Rust toolchain only tools with a published build work,
  and they land in `~/.cargo/bin`, outside Shuttlecraft.
- `navi`: interactive cheat sheets: pick a command from a searchable list and fill in its
  arguments. Overlaps with `tealdeer`.
- `mcfly`: neural-network-ranked Ctrl-R history search. Overlaps with `atuin`, which is in pacman.
- `mise`: one tool to install and switch versions of node, python, go, java and more per project
  (`mise use node@22`), plus env vars and tasks. Replaces asdf, nvm, pyenv. Big build.
- `qsv`: fast CSV toolkit (select, filter, join, stats, index) for files of any size. Big build.
- `bandwhich`: shows which process uses how much network bandwidth, live. Needs Npcap and admin
  on Windows.
- `zellij`: modern multiplexer (tmux alternative) with discoverable keys and layouts. No Windows
  support.
- `jless`: interactive JSON viewer with folding and vim keys. No Windows support.

### go install (Go)

- `glow` (list): renders Markdown in the terminal with colours and wrapping, also as a file
  browser (`glow` in a folder). Used by `bench-show`.
- `gum` (list): building blocks for nice shell scripts: `gum choose`, `gum input`, `gum confirm`,
  `gum spin`, styled boxes.
- `fx` (list): interactive JSON viewer (fold, search, navigate) and processor with JavaScript
  expressions: `curl ... | fx`. The Windows-capable alternative to `jless`.
- `gron` (list): flattens JSON into one `path = value;` line each, so you can `grep` it, and
  `gron -u` turns it back into JSON.
- `miller` (list): command `mlr`, like `awk`, `sed`, `cut` and `sort` for CSV, TSV and JSON with
  named fields: `mlr --icsv --opprint sort -nr size then head -n 5 file.csv`.
- `duf` (list): modern `df`: disks and free space as a coloured table.
- `doggo` (list): modern `dig` with coloured output, JSON output and DoH/DoT/DoQ:
  `doggo example.com MX @1.1.1.1`.
- `grpcurl` (list): `curl` for gRPC: list services and call methods from the command line.
- `lazydocker` (list): terminal UI for Docker and docker-compose: containers, logs, stats,
  restart. Needs Docker Desktop (or another engine).
- `direnv` (list): loads and unloads environment variables per directory from an `.envrc` when
  you `cd` in and out. One hook line in `.bashrc`.
- `sops` (list): edits encrypted YAML, JSON, .env and INI files, encrypting only the values;
  keys from age, PGP or cloud KMS. Secrets you can commit.
- `mkcert` (list): makes locally trusted HTTPS certificates for development (`mkcert localhost`),
  installing its own CA into the Windows store.
- `gitleaks` (list): scans a repo and its history for secrets (API keys, tokens, passwords);
  works as a pre-commit hook.
- `k9s`: terminal UI for Kubernetes clusters. Big; only if you use Kubernetes.
- `kubectl`, `helm`: the Kubernetes CLI and its package manager. Usually installed with winget
  so they match the cluster version.
- `terraform`: infrastructure as code (HashiCorp, BSL licence). Usually winget; `opentofu` is
  the open fork.

### Other (winget, scoop, uv)

- `btop`: resource monitor with graphs for CPU, memory, disks, network and processes. C++,
  Linux-only; on Windows use `btop4win` (winget, scoop) or `bottom`, which is in pacman.
- `httpie`: friendly HTTP client (`http`), the original that `xh` copies. Python:
  `uv tool install httpie`.
- `visidata`: spreadsheet-like terminal viewer for CSV, JSON, Excel and SQLite: sort, filter,
  pivot, plot. Python: `uv tool install visidata`.

## Not included

- No GUI: `git gui`, `gitk`, gitweb, Tcl/Tk, `git-bash.exe` with mintty (use Windows Terminal),
  Git Credential Manager and the askpass dialogs. git asks for passwords in the terminal and
  stores them with `wincred`; for GitHub, `gh auth setup-git` also works.
- `parallel` (and moreutils' `parallel`): not wanted. `xargs -P` covers it.
- `expect`: needs Tcl, and nothing in this repo uses it.
- `cloc`: pulls `perl-parallel-forkmanager`; `tokei` and `scc` do the job.
- Perl stays: `ack`, `tig`, `git-crypt`, `fish` and `mosh` are used from the terminal, and
  `NO_PERL` would cost `git send-email` and `git svn`.
