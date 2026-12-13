# Tools built with go and cargo

Not in pacman, so `make extras-go-cargo` builds them from source in the SDK and copies only the
programs into the PortableGit. Explanations are in `packages.readme.md`.

- go: one `go install` path per line (`module/path@version`).
- cargo: one crate name per line (the crate, not the command: `typos-cli` gives `typos`),
  `name@version` to pin one. `cargo-binstall` is pinned: 1.30.0 locks `socket2` 0.6.6, which does
  not build here (2026-12-13).

## go

```
  github.com/charmbracelet/glow/v2@latest
  github.com/charmbracelet/gum@latest
  github.com/antonmedv/fx@latest
  github.com/tomnomnom/gron@latest
  github.com/johnkerl/miller/v6/cmd/mlr@v6.23.0
  github.com/muesli/duf@latest
  github.com/mr-karan/doggo/cmd/doggo@latest
  github.com/fullstorydev/grpcurl/cmd/grpcurl@latest
  github.com/jesseduffield/lazydocker@latest
  github.com/direnv/direnv/v2@latest
  github.com/getsops/sops/v3/cmd/sops@latest
  filippo.io/mkcert@latest
  github.com/zricethezav/gitleaks/v8@latest
```

## cargo

```
  xh
  gping
  broot
  git-absorb
  git-cliff
  ast-grep
  typos-cli
  taplo-cli
  htmlq
  websocat
  cargo-binstall@1.29.0
```
