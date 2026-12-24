# Shuttlecraft: Git for Windows rebuilt from source (no gettext, mimalloc, -march=native) with
# extra tools, man pages and defaults, inside the Git for Windows SDK. Recipes run in pwsh.
# Start with:  make help
#
# The SDK (a shallow clone of git-for-windows/git-sdk-64) is the whole toolchain: gcc, make,
# pacman, makepkg. `make sdk` clones it if missing. Paths and settings: local.mk (see
# local.mk.example). More targets: mk/bench.mk, mk/experiments.mk, mk/disk.mk.

SHELL       := pwsh.exe
.SHELLFLAGS := -NoProfile -NoLogo -Command
.DEFAULT_GOAL := help

-include local.mk

SDK     ?= $(abspath $(CURDIR)/..)/git-sdk-64
SDK_URL ?= https://github.com/git-for-windows/git-sdk-64
OUT     ?= $(CURDIR)/out
# Flags for everything built here. -march=native ties the binaries to this CPU.
# Release builds (CI) set CPU=x86-64-v3 (AVX2, Haswell 2013 and newer), so they run on other PCs.
CPU      ?= native
OPTFLAGS ?= -O2 -march=$(CPU) -mtune=$(if $(filter native,$(CPU)),native,generic) -pipe
# The git to build: the Git for Windows release tag in the patch's name
# (patches/mimalloc.<tag>.patch, one file). `make bump` moves both to the newest tag.
MIMALLOC_PATCH := $(firstword $(wildcard $(CURDIR)/patches/mimalloc.v*.patch))
GIT_REF  ?= $(patsubst $(CURDIR)/patches/mimalloc.%.patch,%,$(MIMALLOC_PATCH))
GIT_URL  ?= https://github.com/git-for-windows/git
# The mimalloc patch fixed both start-up and the big-repo status time. Empty = git's allocator.
MIMALLOC ?= YesPlease
# Release name, used by `package` (CI passes the tag).
VERSION  ?= dev
# Packages from MSYS2-packages that `msys-pkgs` rebuilds (the runtime is msys-2.0.dll, behind
# every fork/exec); `shuttlecraft` uses them when they are built.
MSYS_PKGS ?= msys2-runtime bash
# Git's optional Rust parts need a windows-gnu Rust toolchain in the SDK; empty = build them.
NO_RUST ?= YesPlease
# English only: no translations, no libintl-8.dll at start-up. Empty = translated git.
NO_GETTEXT ?= YesPlease
# No GUI: no git gui or gitk, no Tcl/Tk (scripts/prune.ps1 removes what the PortableGit brings).
NO_TCLTK ?= YesPlease
# No Perl: git's Perl commands (send-email, svn, cvs*) are left out; see packages.perl.md.
NO_PERL ?= YesPlease
# Packages added to Shuttlecraft on top of what release.sh puts in (with their dependencies),
# plus the man pages release.sh strips. See scripts/extras.sh. util-linux: release.sh takes only
# part of it, and man needs its col.
EXTRA_PKGS ?= bc man-db util-linux mingw-w64-ucrt-x86_64-git-doc-man
# The tool list: names in the fenced code blocks, ucrt64 package preferred over msys.
PACKAGES_MD ?= $(CURDIR)/packages.md
# Tools not in pacman, built from source with the SDK's go and cargo.
GO_CARGO_MD ?= $(CURDIR)/packages.go-cargo.md
# Build toolchains for GO_CARGO_MD. They go into the SDK only, never into Shuttlecraft.
# make: mingw32-make, which crates with a C part built by make call (oha's jemalloc).
GO_CARGO_PKGS ?= mingw-w64-ucrt-x86_64-go mingw-w64-ucrt-x86_64-rust mingw-w64-ucrt-x86_64-make
# MSYS2-packages is only needed for msys-pkgs (CI leaves it out: SRC_REPOS='git build-extra').
SRC_REPOS ?= git build-extra MSYS2-packages
# Where `make install` puts Shuttlecraft. D=... is short for DEST=...
DEST ?= $(or $(D),A:/applications/Shuttlecraft)

BASH     := $(SDK)/usr/bin/bash.exe
SRC      := $(SDK)/usr/src
MSYS_PKG := $(SRC)/MSYS2-packages
SHUTTLE  := $(OUT)/Shuttlecraft
PACKAGE  := $(OUT)/Shuttlecraft-$(VERSION).7z

# exFAT drives record no file owners, so git refuses the repos without this (every child git).
export GIT_CONFIG_COUNT   := 1
export GIT_CONFIG_KEY_0   := safe.directory
export GIT_CONFIG_VALUE_0 := *
# Keep the SDK shell in the current directory and off the user's ~/.bash_profile.
export CHERE_INVOKING := 1
# The CPU level for cargo builds in extras-go-cargo.sh.
export CPU
# Don't inherit the Windows PATH into the SDK shell: rustup, other gccs etc. must not leak into builds.
export MSYS2_PATH_TYPE := minimal
# release.sh finds the system gitconfig with `git -c core.editor=echo config --system -e`;
# an inherited GIT_EDITOR would win over core.editor.
unexport GIT_EDITOR

# $(call ucrt,cmd) / $(call msys,cmd): run a bash command in the SDK, as a UCRT64 (native Windows
# programs like git.exe) or MSYS (POSIX programs like bash.exe) shell. The command must not hold
# single quotes.
ucrt = $$env:MSYSTEM = 'UCRT64'; & '$(BASH)' --noprofile --norc -c 'source /etc/profile && $(1)'
msys = $$env:MSYSTEM = 'MSYS';   & '$(BASH)' --noprofile --norc -c 'source /etc/profile && $(1)'
# git's config.mak, for usr/src/git and the experiment worktrees.
config-mak = 'CFLAGS = $(OPTFLAGS)', 'DEVELOPER =', 'SKIP_DASHED_BUILT_INS = YesPlease', 'NO_RUST = $(NO_RUST)', 'NO_GETTEXT = $(NO_GETTEXT)', 'NO_TCLTK = $(NO_TCLTK)', 'NO_PERL = $(NO_PERL)'
# $(call overlay,file,dir): copy a built file into Shuttlecraft if it was built.
overlay = if (Test-Path '$(1)') { Copy-Item -Force '$(1)' '$(2)'; Write-Output 'copied $(notdir $(1))' }
define nl


endef

# `make help` prints the `##@` lines as section headers and `target: ## text` as entries.

##@ fetch

fetch: sdk src deps ## all downloads: SDK, sources, build dependencies

sdk: ## shallow-clone the Git for Windows SDK to SDK (skipped if it is there)
	@if (-not (Test-Path '$(BASH)')) { git clone --depth 1 '$(SDK_URL)' '$(SDK)' }

# Some SDKs have usr/src/<repo> as empty repos without a remote (add origin before `sdk init`);
# a fresh clone has none, and `sdk init` creates them.
src: ## clone git, build-extra and MSYS2-packages into the SDK (usr/src); git is checked out at GIT_REF
	$(foreach r,$(SRC_REPOS),$(call ucrt,if test -d /usr/src/$(r)/.git; then git -C /usr/src/$(r) remote get-url origin >/dev/null 2>&1 || git -C /usr/src/$(r) remote add origin https://github.com/git-for-windows/$(r); fi && sdk init $(r))$(nl))
	$(if $(GIT_REF),$(call ucrt,cd /usr/src/git && { git rev-parse -q --verify $(GIT_REF)^{commit} >/dev/null || git fetch -q $(GIT_URL) tag $(GIT_REF); } && if test $$(git rev-parse HEAD) != $$(git rev-parse $(GIT_REF)^{commit}); then git reset -q --hard && git checkout -q --detach $(GIT_REF) && echo checked out $(GIT_REF); fi))

# Not run by a build: releases build the pinned tag, so a bump is a commit you can review.
bump: ## move GIT_REF to the newest Git for Windows release tag (TAG= for another): carry the mimalloc patch over (3-way) and rename it
	$(call ucrt,bash $$(cygpath -u $(CURDIR))/scripts/bump.sh $$(cygpath -u $(CURDIR))/patches $(TAG))

update: ## bump, then src, flags, git and shuttlecraft at the new tag
	@$(MAKE) --no-print-directory bump
	@$(MAKE) --no-print-directory src flags git shuttlecraft

deps: ## install makedepends and download and patch the sources of MSYS_PKGS (makepkg --nobuild)
	$(foreach p,$(MSYS_PKGS),$(call msys,cd /usr/src/MSYS2-packages/$(p) && sdk makepkg --nobuild)$(nl))

go-cargo-deps: ## install the Go and Rust toolchains into the SDK, for extras-go-cargo (not into Shuttlecraft)
	$(call msys,pacman -Sy --needed --noconfirm $(GO_CARGO_PKGS))

sdk-update: ## update the SDK's packages (pacman -Syu)
	$(call msys,pacman -Syu --noconfirm)

##@ build

build: flags git msys-pkgs ## everything: flags, git, MSYS_PKGS

flags: ## write OPTFLAGS into the SDK's makepkg drop-ins and usr/src/git/config.mak
	@New-Item -ItemType Directory -Force '$(SDK)/etc/makepkg.conf.d', '$(SDK)/etc/makepkg_mingw.conf.d' | Out-Null
	@Set-Content -Path '$(SDK)/etc/makepkg.conf.d/native.conf' -Value 'CFLAGS=''$(OPTFLAGS)''', 'CXXFLAGS=''$(OPTFLAGS)'''
	@Set-Content -Path '$(SDK)/etc/makepkg_mingw.conf.d/native.conf' -Value 'CFLAGS+='' $(OPTFLAGS)''', 'CXXFLAGS+='' $(OPTFLAGS)'''
	@Set-Content -Path '$(SRC)/git/config.mak' -Value $(config-mak)
	@Write-Output 'wrote $(SDK)/etc/makepkg.conf.d/native.conf' 'wrote $(SDK)/etc/makepkg_mingw.conf.d/native.conf' 'wrote $(SRC)/git/config.mak'

git: ## build git.exe in usr/src/git (UCRT64, config.mak; patches/, mimalloc unless MIMALLOC is empty)
	$(call ucrt,cd /usr/src/git && for p in $$(cygpath -u $(CURDIR))/patches/*.patch; do [[ $$p == */mimalloc.* ]] && continue; git apply --reverse --check $$p 2>/dev/null || git apply --index $$p || exit 1; done)
	$(if $(MIMALLOC),$(call ucrt,cd /usr/src/git && p=$$(cygpath -u $(MIMALLOC_PATCH)) && { git apply --reverse --check $$p 2>/dev/null || git apply --index $$p; }))
	$(call ucrt,make -C /usr/src/git -j$$(nproc))

msys-pkgs: ## build the MSYS_PKGS packages (*.pkg.tar.xz next to each PKGBUILD)
	$(foreach p,$(MSYS_PKGS),$(call msys,cd /usr/src/MSYS2-packages/$(p) && sdk makepkg -f)$(nl))

test: ## run git's own test suite on the build (slow: an hour or more)
	$(call ucrt,make -C /usr/src/git -j$$(nproc) test)

##@ shuttlecraft

# Shuttlecraft starts as build-extra's PortableGit and gets the native git, the extra tools, the
# man pages and the defaults from etc/ on top.
stage: ## make install the built git into out/stage-git (prefix /ucrt64, nothing is rebuilt)
	$(call ucrt,make -C /usr/src/git install DESTDIR=$$(cygpath -u $(OUT))/stage-git)

shuttlecraft: stage ## build Shuttlecraft in out/Shuttlecraft: build-extra's PortableGit plus the native git, extras, man pages and defaults
	$$env:PWSH_DIR = $$PSHOME; $(call ucrt,PATH="$$PATH:$$(cygpath -u "$$PWSH_DIR")" /usr/src/build-extra/portable/release.sh --output=$$(cygpath -u $(OUT)) native)
	@if (Test-Path '$(SHUTTLE)') { Remove-Item -Recurse -Force '$(SHUTTLE)' }
	& '$(SDK)/ucrt64/bin/7z.exe' x -y -bso0 -o'$(SHUTTLE)' '$(OUT)/PortableGit-native-64-bit.7z.exe'
	@Copy-Item -Recurse -Force '$(OUT)/stage-git/ucrt64/*' '$(SHUTTLE)/ucrt64/'; Write-Output 'copied git (stage-git/ucrt64)'
	@$(call overlay,$(MSYS_PKG)/msys2-runtime/pkg/msys2-runtime/usr/bin/msys-2.0.dll,$(SHUTTLE)/usr/bin/)
	@$(call overlay,$(MSYS_PKG)/bash/pkg/bash/usr/bin/bash.exe,$(SHUTTLE)/usr/bin/)
	@$(call overlay,$(MSYS_PKG)/bash/pkg/bash/usr/bin/sh.exe,$(SHUTTLE)/usr/bin/)
	@$(MAKE) --no-print-directory extras
	@$(MAKE) --no-print-directory extras-go-cargo
	@$(MAKE) --no-print-directory defaults
	@& '$(CURDIR)/scripts/prune.ps1' '$(SHUTTLE)'
	$$env:PATH = '$(subst /,\,$(SHUTTLE))\ucrt64\bin;C:\Windows\System32;C:\Windows'; Start-Process cmd.exe -ArgumentList '/d', '/c', '.\post-install.bat' -WorkingDirectory '$(SHUTTLE)' -NoNewWindow -Wait
	@& '$(CURDIR)/scripts/replace-stock-git.ps1' '$(SHUTTLE)'
	@& '$(CURDIR)/scripts/link-duplicates.ps1' '$(SHUTTLE)'

extras: ## add the tools in PACKAGES_MD and EXTRA_PKGS (bc, man) and the man pages to out/Shuttlecraft (run by shuttlecraft)
	@& '$(CURDIR)/scripts/link-duplicates.ps1' '$(SHUTTLE)' -Unlink
	$(call msys,bash $$(cygpath -u $(CURDIR))/scripts/extras.sh $$(cygpath -u $(SHUTTLE)) --list $$(cygpath -u $(PACKAGES_MD)) $(EXTRA_PKGS))

extras-go-cargo: ## build the tools in GO_CARGO_MD and copy only their .exe files to out/Shuttlecraft (caches in out/go-cargo; run by shuttlecraft)
	@& '$(CURDIR)/scripts/link-duplicates.ps1' '$(SHUTTLE)' -Unlink
	$(call ucrt,bash $$(cygpath -u $(CURDIR))/scripts/extras-go-cargo.sh $$(cygpath -u $(SHUTTLE)) $$(cygpath -u $(GO_CARGO_MD)) $$(cygpath -u $(OUT))/go-cargo)

defaults: ## copy etc/ (git defaults, bash profile, completions) to out/Shuttlecraft/etc and include shuttlecraft.gitconfig from the system gitconfig (run by shuttlecraft)
	@Get-ChildItem -Recurse -File '$(CURDIR)/etc' | ForEach-Object { $$rel = [IO.Path]::GetRelativePath('$(CURDIR)/etc', $$_.FullName); $$to = Join-Path '$(SHUTTLE)/etc' $$rel; New-Item -ItemType Directory -Force (Split-Path $$to) | Out-Null; Copy-Item -Force $$_.FullName $$to; Write-Output ('copied etc/' + ($$rel -replace '\\', '/')) }
	@& '$(SHUTTLE)/cmd/git.exe' config -f '$(SHUTTLE)/etc/gitconfig' include.path shuttlecraft.gitconfig; Write-Output '   set include.path=shuttlecraft.gitconfig'
	@New-Item -ItemType Directory -Force '$(SHUTTLE)/etc/shuttlecraft' | Out-Null; & '$(SHUTTLE)/ucrt64/bin/zoxide.exe' init bash --cmd cd | Set-Content -NoNewline:$$false '$(SHUTTLE)/etc/shuttlecraft/zoxide.bash'; Write-Output 'wrote etc/shuttlecraft/zoxide.bash'
	@& '$(CURDIR)/scripts/overrides.ps1' '$(SHUTTLE)'

# The Shuttlecraft `check-build` checks (an installed one too: check_dir=C:/Tools/Shuttlecraft), and
# the git version it must report (the tag without its v; empty = not checked).
check_dir     ?= $(SHUTTLE)
check_version ?= $(patsubst v%,%,$(GIT_REF))
check-build: ## check out/Shuttlecraft (check_dir= for another): DLLs, tools, git, man pages, login shell
	& '$(check_dir)/bin/bash.exe' -l '$(CURDIR)/scripts/check-build.sh' $(check_version)

verify: ## checks that need a real machine, in throwaway folders (case=name); keeps a report in results/verify/
	pwsh.exe -NoProfile -File '$(CURDIR)/scripts/verify.ps1' -Case '$(or $(case),*)' -Tree '$(SHUTTLE)'

##@ install

install: ## copy out/Shuttlecraft to DEST-<time> and point the DEST junction at it (D= for short; default A:/applications/Shuttlecraft)
	@if (-not (Test-Path '$(SHUTTLE)/cmd/git.exe')) { Write-Error 'no $(SHUTTLE), run make shuttlecraft'; exit 1 }
	@$$v = '$(DEST)-' + (Get-Date -Format yyyy-MM-dd_HHmmss); robocopy '$(SHUTTLE)' $$v /E /COPY:DAT /DCOPY:DAT /MT:8 /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null; if ($$LASTEXITCODE -ge 8) { exit 1 }; '   copied ' + $$v; & '$(CURDIR)/scripts/link-duplicates.ps1' $$v; & '$(CURDIR)/scripts/use-version.ps1' -Link '$(DEST)' -Target $$v

install-setup: ## add DEST/cmd to the user PATH and a Windows Terminal profile for DEST (DEFENDER=1: exclusions, elevated; WHATIF=1: dry run)
	pwsh.exe -NoProfile -File '$(CURDIR)/scripts/install-setup.ps1' -Dest '$(DEST)' $(if $(DEFENDER),-Defender) $(if $(WHATIF),-WhatIf)

uninstall-setup: ## undo install-setup: PATH entry, Terminal profile and (if elevated) Defender exclusions (WHATIF=1: dry run)
	pwsh.exe -NoProfile -File '$(CURDIR)/scripts/install-setup.ps1' -Dest '$(DEST)' -Uninstall $(if $(WHATIF),-WhatIf)

# The release archive unpacks into a Shuttlecraft/ folder; install-setup.ps1, get-release.ps1
# (for the next update) and the license notes ride along at the top.
package: ## pack out/Shuttlecraft into out/Shuttlecraft-VERSION.7z (+ .sha256) for a release
	@Copy-Item -Force '$(CURDIR)/scripts/install-setup.ps1', '$(CURDIR)/scripts/get-release.ps1', '$(CURDIR)/scripts/link-duplicates.ps1', '$(CURDIR)/scripts/use-version.ps1', '$(CURDIR)/LICENSE', '$(CURDIR)/THIRD-PARTY.md' '$(SHUTTLE)/'
	@Set-Content -Path '$(SHUTTLE)/etc/shuttlecraft-release' -Value ('release $(VERSION)'), ('commit ' + (git -C '$(CURDIR)' rev-parse --short HEAD)), ('built ' + (Get-Date -Format yyyy-MM-dd)), ('cpu $(CPU)'); Write-Output '   wrote etc/shuttlecraft-release'
	@if (Test-Path '$(PACKAGE)') { Remove-Item '$(PACKAGE)' }
	@& '$(SDK)/ucrt64/bin/7z.exe' a -t7z -mx=7 -mmt=on -bso0 -bsp0 '$(PACKAGE)' '$(SHUTTLE)'; if ($$LASTEXITCODE) { exit 1 }
	@$$h = (Get-FileHash -Algorithm SHA256 '$(PACKAGE)').Hash.ToLower(); Set-Content -NoNewline -LiteralPath '$(PACKAGE).sha256' -Value ('{0}  {1}' -f $$h, (Split-Path -Leaf '$(PACKAGE)')); if (-not (Test-Path -LiteralPath '$(PACKAGE).sha256')) { Write-Error 'no $(PACKAGE).sha256'; exit 1 }; '  packed {0} ({1:N0} MB)' -f '$(PACKAGE)', ((Get-Item '$(PACKAGE)').Length / 1MB)

##@ clean

clean: ## remove build output: git objects, makepkg src/pkg dirs and packages, out/
	$(call ucrt,make -C /usr/src/git clean)
	$(foreach p,$(MSYS_PKGS),$(call msys,cd /usr/src/MSYS2-packages/$(p) && rm -rf src pkg *.pkg.tar.*)$(nl))
	@if (Test-Path '$(OUT)') { Remove-Item -Recurse -Force '$(OUT)'; Write-Output 'removed $(OUT)' }

clean-flags: ## remove the makepkg drop-ins and config.mak that `flags` wrote
	@Remove-Item -ErrorAction Ignore '$(SDK)/etc/makepkg.conf.d/native.conf', '$(SDK)/etc/makepkg_mingw.conf.d/native.conf', '$(SRC)/git/config.mak'

clean-sdk: ## delete the whole SDK (asks first; `make sdk` downloads it again, ~1.3 GB)
	@if ((Read-Host 'delete $(SDK)? [y/N]') -eq 'y') { Remove-Item -Recurse -Force '$(SDK)'; Write-Output 'removed $(SDK)' }

##@ other

shell: ## open an interactive SDK shell (UCRT64, with pacman, gcc, sdk) in a new window
	Start-Process '$(SDK)/git-bash.exe'

status: ## versions of the installed git, the built git and the SDK sources
	@git --version
	@if (Test-Path '$(SRC)/git/git.exe') { & '$(SRC)/git/git.exe' --version } else { 'built git: none' }
	@Get-ChildItem '$(SRC)' -Directory | ForEach-Object { '{0,-16} {1}' -f $$_.Name, (git -C $$_.FullName log -1 --format='%h %cs' 2>$$null) }

help: ## this list (the main workflow first, then bench, experiments and disk)
	@Select-String -Path Makefile, mk/bench.mk, mk/experiments.mk, mk/disk.mk -Pattern '^##@ (.*)', '^([a-z0-9-]+):.*## (.*)' | ForEach-Object { $$g = $$_.Matches[0].Groups; if ($$_.Line.StartsWith('##@')) { ''; $$g[1].Value } else { '  {0,-16} {1}' -f $$g[1].Value, $$g[2].Value } }

.PHONY: fetch sdk src bump update deps go-cargo-deps sdk-update build flags git msys-pkgs test stage shuttlecraft extras extras-go-cargo defaults check-build install install-setup uninstall-setup package clean clean-flags clean-sdk shell status help

include mk/bench.mk mk/experiments.mk mk/disk.mk
