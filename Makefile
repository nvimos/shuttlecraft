# Rebuild Git for Windows (git.exe, bash.exe, the MSYS2 runtime) from source with -march=native
# for this machine, inside the Git for Windows SDK. Recipes run in pwsh. Start with:  make help
#
# The SDK (H:/ws/git-sdk-64, a shallow clone of git-for-windows/git-sdk-64) is the whole
# toolchain: gcc, make, pacman, makepkg. No installer is needed; `make sdk` clones it if missing.

SHELL       := pwsh.exe
.SHELLFLAGS := -NoProfile -NoLogo -Command
.DEFAULT_GOAL := help

-include local.mk

SDK     ?= $(abspath $(CURDIR)/..)/git-sdk-64
SDK_URL ?= https://github.com/git-for-windows/git-sdk-64
OUT     ?= $(CURDIR)/out
# Flags for everything built here. -march=native ties the binaries to this CPU (i7-8550U).
# Release builds (CI) set CPU=x86-64-v3 (AVX2, Haswell 2013 and newer), so they run on other PCs.
CPU      ?= native
OPTFLAGS ?= -O2 -march=$(CPU) -mtune=$(if $(filter native,$(CPU)),native,generic) -pipe
# The git to build: the Git for Windows release tag in the patch's name
# (patches/mimalloc.<tag>.patch, one file). `make bump` moves both to the newest tag.
MIMALLOC_PATCH := $(firstword $(wildcard $(CURDIR)/patches/mimalloc.v*.patch))
GIT_REF  ?= $(patsubst $(CURDIR)/patches/mimalloc.%.patch,%,$(MIMALLOC_PATCH))
GIT_URL  ?= https://github.com/git-for-windows/git
# Release name, used by `package` (CI passes the tag).
VERSION  ?= dev
# Packages from MSYS2-packages that get rebuilt (the runtime is msys-2.0.dll, behind every fork/exec).
MSYS_PKGS ?= msys2-runtime bash
# Git's optional Rust parts need a windows-gnu Rust toolchain in the SDK; empty = build them.
NO_RUST ?= YesPlease
# English only: no translations, no libintl-8.dll at start-up. Empty = translated git.
NO_GETTEXT ?= YesPlease
# Packages added to Shuttlecraft on top of what release.sh puts in (with their dependencies),
# plus the man pages release.sh strips. See extras.sh.
EXTRA_PKGS ?= bc man-db mingw-w64-ucrt-x86_64-git-doc-man
# The user's tool list: names in the fenced code blocks, ucrt64 package preferred over msys.
PACKAGES_MD ?= $(CURDIR)/packages.md
# Tools not in pacman, built from source with the SDK's go and cargo (see extras-go-cargo.sh).
GO_CARGO_MD ?= $(CURDIR)/packages.go-cargo.md
# Build toolchains for GO_CARGO_MD. They go into the SDK only, never into Shuttlecraft.
GO_CARGO_PKGS ?= mingw-w64-ucrt-x86_64-go mingw-w64-ucrt-x86_64-rust

BASH := $(SDK)/usr/bin/bash.exe
SRC  := $(SDK)/usr/src

# H: records no file ownership, so git refuses the repos without this (passed to every child git).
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
# $(call mingw64,cmd): the same as a MINGW64 (msvcrt) shell, for git-mingw64-old only. MSYS2 is
# retiring MINGW64, hence the -old in the target names.
mingw64 = $$env:MSYSTEM = 'MINGW64'; & '$(BASH)' --noprofile --norc -c 'source /etc/profile && $(1)'

# `make help` prints the `##@` lines as section headers and `target: ## text` as entries.

##@ disk

# H: is exFAT (no hard links: git-gui's install and release.sh need them), C: is too small,
# so the SDK and this project live on a Dev Drive in a VHDX file on H:.
DEV    ?= D
VHDX   ?= H:/vhd/devdrive.vhdx
DEV_GB ?= 64
devdrive = pwsh.exe -NoProfile -File '$(CURDIR)/scripts/devdrive.ps1' -Path '$(VHDX)' -Letter $(DEV) -SizeGB $(DEV_GB)
ROBOCOPY = /E /COPY:DAT /DCOPY:DAT /MT:8 /R:1 /W:1 /NFL /NDL /NJH /NJS /NP

devdrive: ## create the Dev Drive VHDX and mount it as DEV (one UAC prompt)
	$(devdrive) -Action create

mount: ## attach the Dev Drive again (needed after every reboot; one UAC prompt)
	$(devdrive) -Action mount

unmount: ## detach the Dev Drive
	$(devdrive) -Action unmount

move: ## copy the SDK and this project to DEV:/ws (then: cd DEV:/ws/git-rebuild)
	@if (-not (Test-Path '$(DEV):/')) { Write-Error 'no drive $(DEV):, run make devdrive or make mount'; exit 1 }
	@robocopy '$(SDK)' '$(DEV):/ws/git-sdk-64' $(ROBOCOPY) | Out-Null; if ($$LASTEXITCODE -ge 8) { exit 1 }; 'copied $(SDK) -> $(DEV):/ws/git-sdk-64'
	@robocopy '$(CURDIR)' '$(DEV):/ws/git-rebuild' $(ROBOCOPY) | Out-Null; if ($$LASTEXITCODE -ge 8) { exit 1 }; 'copied $(CURDIR) -> $(DEV):/ws/git-rebuild'

remove-old: ## delete the exFAT copies H:/ws/git-sdk-64 and H:/ws/git-rebuild (run on DEV:, asks first)
	@if ('$(CURDIR)' -like 'H:*') { Write-Error 'run this from $(DEV):/ws/git-rebuild'; exit 1 }
	@if ((Read-Host 'delete H:/ws/git-sdk-64 and H:/ws/git-rebuild? [y/N]') -eq 'y') { Remove-Item -Recurse -Force 'H:/ws/git-sdk-64', 'H:/ws/git-rebuild'; 'removed H:/ws/git-sdk-64'; 'removed H:/ws/git-rebuild' }

##@ fetch

fetch: sdk src deps ## all downloads: SDK, sources, build dependencies

sdk: ## shallow-clone the Git for Windows SDK to SDK (skipped if it is there)
	@if (-not (Test-Path '$(BASH)')) { git clone --depth 1 '$(SDK_URL)' '$(SDK)' }

# MSYS2-packages is only needed for msys-pkgs (CI leaves it out: SRC_REPOS='git build-extra').
SRC_REPOS ?= git build-extra MSYS2-packages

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

sdk-update: ## update the SDK's packages (pacman -Syu)
	$(call msys,pacman -Syu --noconfirm)

# The old MINGW64 (msvcrt) toolchain and git's libraries for it, for git-mingw64-old. The SDK moved
# to UCRT64 and has no /mingw64 anymore; MSYS2 is dropping MINGW64 packages, so this may stop working.
MINGW64_OLD_PKGS ?= gcc curl openssl zlib pcre2 expat libiconv
mingw64-old-deps: ## install the retiring MINGW64 toolchain and git's libraries for it into the SDK
	@New-Item -ItemType Directory -Force '$(SDK)/mingw64' | Out-Null  # else /mingw64 resolves to mingw64.exe and pacman sees a conflict
	$(call msys,pacman -S --needed --noconfirm $(addprefix mingw-w64-x86_64-,$(MINGW64_OLD_PKGS)))

go-cargo-deps: ## install the Go and Rust toolchains into the SDK, for extras-go-cargo (not into Shuttlecraft)
	$(call msys,pacman -Sy --needed --noconfirm $(GO_CARGO_PKGS))

shell: ## open an interactive SDK shell (UCRT64, with pacman, gcc, sdk) in a new window
	Start-Process '$(SDK)/git-bash.exe'

##@ build

build: flags git msys-pkgs ## everything: flags, git, MSYS_PKGS

flags: ## write OPTFLAGS into the SDK's makepkg drop-ins and usr/src/git/config.mak
	@New-Item -ItemType Directory -Force '$(SDK)/etc/makepkg.conf.d', '$(SDK)/etc/makepkg_mingw.conf.d' | Out-Null
	@Set-Content -Path '$(SDK)/etc/makepkg.conf.d/native.conf' -Value 'CFLAGS=''$(OPTFLAGS)''', 'CXXFLAGS=''$(OPTFLAGS)'''
	@Set-Content -Path '$(SDK)/etc/makepkg_mingw.conf.d/native.conf' -Value 'CFLAGS+='' $(OPTFLAGS)''', 'CXXFLAGS+='' $(OPTFLAGS)'''
	@Set-Content -Path '$(SRC)/git/config.mak' -Value 'CFLAGS = $(OPTFLAGS)', 'DEVELOPER =', 'SKIP_DASHED_BUILT_INS = YesPlease', 'NO_RUST = $(NO_RUST)', 'NO_GETTEXT = $(NO_GETTEXT)'
	@Write-Output 'wrote $(SDK)/etc/makepkg.conf.d/native.conf' 'wrote $(SDK)/etc/makepkg_mingw.conf.d/native.conf' 'wrote $(SRC)/git/config.mak'

# MIMALLOC=YesPlease applies mimalloc.patch to usr/src/git first (see git-mi below); it fixed both
# start-up and the big-repo status time. Empty = git's default allocator.
MIMALLOC ?= YesPlease
git: ## build git.exe in usr/src/git (UCRT64, config.mak; mimalloc.patch unless MIMALLOC is empty)
	$(if $(MIMALLOC),$(call ucrt,cd /usr/src/git && { test -d compat/mimalloc || git apply --index $$(cygpath -u $(MIMALLOC_PATCH)); }))
	$(call ucrt,make -C /usr/src/git -j$$(nproc))

# A second git version (a tag) built the same way, for A/B against the current one: is a
# difference the toolchain or the git code? Worktree usr/src/git-ref, runnable copy in out/git-ref.
REF ?= v2.46.2.windows.1
# Tags before UCRT64 support (2.46) treat an unknown MSYSTEM as 32-bit (-D_USE_32BIT_TIME_T,
# --large-address-aware): undo that and set what newer config.mak.uname sets for UCRT64.
# No-ops for a tag that already knows UCRT64.
git-ref-ucrt64 = 'COMPAT_CFLAGS := $$(filter-out -D_USE_32BIT_TIME_T,$$(COMPAT_CFLAGS))', 'BASIC_LDFLAGS := $$(filter-out -Wl$$(comma)--large-address-aware,$$(BASIC_LDFLAGS))', 'BASIC_LDFLAGS += -Wl,--pic-executable,-e,mainCRTStartup', 'prefix = /ucrt64', 'HOST_CPU = x86_64', 'ETC_GITCONFIG = ../etc/gitconfig', 'ETC_GITATTRIBUTES = ../etc/gitattributes'
git-ref: ## build REF (default v2.46.2.windows.1) in usr/src/git-ref, copy git.exe and its DLLs to out/git-ref
	$(call ucrt,cd /usr/src/git && { git rev-parse -q --verify $(REF)^{commit} >/dev/null || git fetch origin tag $(REF); } && if test -e /usr/src/git-ref/.git; then git -C /usr/src/git-ref checkout -q --detach $(REF); else git worktree add -f --detach /usr/src/git-ref $(REF); fi)
	@Set-Content -Path '$(SRC)/git-ref/config.mak' -Value 'CFLAGS = $(OPTFLAGS)', 'DEVELOPER =', 'SKIP_DASHED_BUILT_INS = YesPlease', 'NO_RUST = $(NO_RUST)', $(git-ref-ucrt64)
	$(call ucrt,make -C /usr/src/git-ref -j$$(nproc))
	@$(call ucrt,d=$$(cygpath -u $(OUT))/git-ref && mkdir -p $$d && cp /usr/src/git-ref/git.exe $$d/ && set -o pipefail && ldd /usr/src/git-ref/git.exe | grep -oE /ucrt64/bin/[[:alnum:]_.+-]+ | xargs -r cp -t $$d/ && echo built $(OUT)/git-ref/git.exe)

# The current git with mimalloc linked in again. Git for Windows dropped it in 37bff807b3 ("Drop
# mimalloc", 2026-05) after finding no gain in repack. mimalloc.patch reverts that drop (minus
# nedmalloc, which is gone too) and applies to the commit usr/src/git is on. Worktree usr/src/git-mi,
# runnable copy in out/git-mi. Check with: MIMALLOC_SHOW_STATS=1 out/git-mi/git.exe version
git-mi: ## build the current git with mimalloc (mimalloc.patch) in usr/src/git-mi, copy git.exe and its DLLs to out/git-mi
	$(call ucrt,if test ! -e /usr/src/git-mi/.git; then git -C /usr/src/git worktree add -f --detach /usr/src/git-mi HEAD && git -C /usr/src/git-mi apply --index $$(cygpath -u $(MIMALLOC_PATCH)); fi)
	@Set-Content -Path '$(SRC)/git-mi/config.mak' -Value 'CFLAGS = $(OPTFLAGS)', 'DEVELOPER =', 'SKIP_DASHED_BUILT_INS = YesPlease', 'NO_RUST = $(NO_RUST)', 'NO_GETTEXT = $(NO_GETTEXT)'
	$(call ucrt,make -C /usr/src/git-mi -j$$(nproc))
	@$(call ucrt,d=$$(cygpath -u $(OUT))/git-mi && mkdir -p $$d && cp /usr/src/git-mi/git.exe $$d/ && set -o pipefail && ldd /usr/src/git-mi/git.exe | grep -oE /ucrt64/bin/[[:alnum:]_.+-]+ | xargs -r cp -t $$d/ && echo built $(OUT)/git-mi/git.exe)

# The current git like git-mi (mimalloc.patch, no gettext), but on the old MINGW64 (msvcrt)
# toolchain: is the slower start-up of 2.56 the UCRT runtime? -old because MSYS2 is retiring
# MINGW64 (no new packages, leaf packages being dropped): this target will stop working one day.
# Needs mingw64-old-deps. Worktree usr/src/git-mingw64, runnable copy in out/git-mingw64-old.
git-mingw64-old: ## build git like git-mi on the retiring MINGW64 (msvcrt) toolchain, copy it to out/git-mingw64-old
	$(call mingw64,if test ! -e /usr/src/git-mingw64/.git; then git -C /usr/src/git worktree add -f --detach /usr/src/git-mingw64 HEAD; fi && cd /usr/src/git-mingw64 && { test -d compat/mimalloc || git apply --index $$(cygpath -u $(MIMALLOC_PATCH)); })
	@Set-Content -Path '$(SRC)/git-mingw64/config.mak' -Value 'CFLAGS = $(OPTFLAGS)', 'DEVELOPER =', 'SKIP_DASHED_BUILT_INS = YesPlease', 'NO_RUST = $(NO_RUST)', 'NO_GETTEXT = $(NO_GETTEXT)'
	$(call mingw64,make -C /usr/src/git-mingw64 -j$$(nproc))
	@$(call mingw64,d=$$(cygpath -u $(OUT))/git-mingw64-old && mkdir -p $$d && cp /usr/src/git-mingw64/git.exe $$d/ && set -o pipefail && ldd /usr/src/git-mingw64/git.exe | grep -oE /mingw64/bin/[[:alnum:]_.+-]+ | xargs -r cp -t $$d/ && echo built $(OUT)/git-mingw64-old/git.exe)

msys-pkgs: ## build the MSYS_PKGS packages (*.pkg.tar.xz next to each PKGBUILD)
	$(foreach p,$(MSYS_PKGS),$(call msys,cd /usr/src/MSYS2-packages/$(p) && sdk makepkg -f)$(nl))

test: ## run git's own test suite on the build (slow: an hour or more)
	$(call ucrt,make -C /usr/src/git -j$$(nproc) test)

##@ try

# Shuttlecraft: this project's Git for Windows distribution. It starts as build-extra's
# PortableGit and gets the native git, the extra tools and the man pages on top.
SHUTTLE   := $(OUT)/Shuttlecraft
MSYS_PKG  := $(SRC)/MSYS2-packages
# Git for Windows to compare against, and the repo and run count for `bench`.
INSTALLED  ?= C:/Program Files/Git
BENCH_REPO ?= $(SRC)/git
# N=5 is short for BENCH_RUNS=5.
BENCH_RUNS ?= $(or $(N),20)

# $(call overlay,file,dir): copy a built file into Shuttlecraft if it was built.
overlay = if (Test-Path '$(1)') { Copy-Item -Force '$(1)' '$(2)'; Write-Output 'copied $(notdir $(1))' }
# Bench results: every case is appended to results.csv (history), every run gets a report-*.md.
# Not in out/, so `make clean` keeps them.
BENCH_DIR ?= $(CURDIR)/bench
BENCH_CSV := $(BENCH_DIR)/results.csv
# One id per make invocation, the same for all cases of a run (evaluated once, on first use).
RUN_ID = $(eval RUN_ID := $(shell Get-Date -Format yyyy-MM-dd_HHmmss))$(RUN_ID)

# $(call time,label,exe,args): one warm-up run, then run exe BENCH_RUNS times, print the total and
# the time per run, and append a row to BENCH_CSV.
time = New-Item -ItemType Directory -Force '$(BENCH_DIR)' | Out-Null; & '$(2)' $(3) | Out-Null; $$t = Measure-Command { 1..$(BENCH_RUNS) | ForEach-Object { & '$(2)' $(3) | Out-Null } }; $$ms = $$t.TotalMilliseconds; '{0,7:N0} ms {1,6:N1} ms/run {2}' -f $$ms, ($$ms / $(BENCH_RUNS)), '$(1)'; [pscustomobject]@{ run = '$(RUN_ID)'; target = '$@'; case = '$(1)'.Trim() -replace '\s+', ' '; runs = $(BENCH_RUNS); total_ms = [int]$$ms; ms_per_run = [math]::Round($$ms / $(BENCH_RUNS), 1); version = (& '$(2)' --version | Select-Object -First 1); repo = '$(BENCH_REPO)'; exe = '$(2)' } | Export-Csv -Append -NoTypeInformation -Path '$(BENCH_CSV)'
# Write the report of this run and print where the data went.
bench-report = & '$(CURDIR)/scripts/bench-report.ps1' -Csv '$(BENCH_CSV)' -Run '$(RUN_ID)' -Target '$@' -Baseline '$(INSTALLED)'
# Render the newest report in the terminal.
GLOW_WIDTH ?= $(or $(W),115)

bench-show = glow (Get-ChildItem '$(BENCH_DIR)/report-*.md' | Sort-Object LastWriteTime | Select-Object -Last 1).FullName -w $(GLOW_WIDTH)

stage: ## make install the built git into out/stage-git (prefix /ucrt64, nothing is rebuilt)
	$(call ucrt,make -C /usr/src/git install DESTDIR=$$(cygpath -u $(OUT))/stage-git)

shuttlecraft: stage ## build Shuttlecraft in out/Shuttlecraft: build-extra's PortableGit plus the native git, extras and man pages
	$(call ucrt,/usr/src/build-extra/portable/release.sh --output=$$(cygpath -u $(OUT)) native)
	@if (Test-Path '$(SHUTTLE)') { Remove-Item -Recurse -Force '$(SHUTTLE)' }
	& '$(SDK)/ucrt64/bin/7z.exe' x -y -bso0 -o'$(SHUTTLE)' '$(OUT)/PortableGit-native-64-bit.7z.exe'
	@Copy-Item -Recurse -Force '$(OUT)/stage-git/ucrt64/*' '$(SHUTTLE)/ucrt64/'; Write-Output 'copied git (stage-git/ucrt64)'
	@$(call overlay,$(MSYS_PKG)/msys2-runtime/pkg/msys2-runtime/usr/bin/msys-2.0.dll,$(SHUTTLE)/usr/bin/)
	@$(call overlay,$(MSYS_PKG)/bash/pkg/bash/usr/bin/bash.exe,$(SHUTTLE)/usr/bin/)
	@$(call overlay,$(MSYS_PKG)/bash/pkg/bash/usr/bin/sh.exe,$(SHUTTLE)/usr/bin/)
	@$(MAKE) --no-print-directory extras
	@$(MAKE) --no-print-directory extras-go-cargo
	@$(MAKE) --no-print-directory defaults
	$$env:PATH = '$(subst /,\,$(SHUTTLE))\ucrt64\bin;C:\Windows\System32;C:\Windows'; Start-Process cmd.exe -ArgumentList '/d', '/c', '.\post-install.bat' -WorkingDirectory '$(SHUTTLE)' -NoNewWindow -Wait

extras: ## add the tools in PACKAGES_MD and EXTRA_PKGS (bc, man) and the man pages to out/Shuttlecraft (run by shuttlecraft)
	$(call msys,bash $$(cygpath -u $(CURDIR))/scripts/extras.sh $$(cygpath -u $(SHUTTLE)) --list $$(cygpath -u $(PACKAGES_MD)) $(EXTRA_PKGS))

extras-go-cargo: ## build the tools in GO_CARGO_MD and copy only their .exe files to out/Shuttlecraft (caches in out/go-cargo; run by shuttlecraft)
	$(call ucrt,bash $$(cygpath -u $(CURDIR))/scripts/extras-go-cargo.sh $$(cygpath -u $(SHUTTLE)) $$(cygpath -u $(GO_CARGO_MD)) $$(cygpath -u $(OUT))/go-cargo)

defaults: ## copy etc/ (git defaults, bash profile, completions) to out/Shuttlecraft/etc and include shuttlecraft.gitconfig from the system gitconfig (run by shuttlecraft)
	@Get-ChildItem -Recurse -File '$(CURDIR)/etc' | ForEach-Object { $$rel = [IO.Path]::GetRelativePath('$(CURDIR)/etc', $$_.FullName); $$to = Join-Path '$(SHUTTLE)/etc' $$rel; New-Item -ItemType Directory -Force (Split-Path $$to) | Out-Null; Copy-Item -Force $$_.FullName $$to; Write-Output ('copied etc/' + ($$rel -replace '\\', '/')) }
	@& '$(SHUTTLE)/cmd/git.exe' config -f '$(SHUTTLE)/etc/gitconfig' include.path shuttlecraft.gitconfig; Write-Output '   set include.path=shuttlecraft.gitconfig'
	@New-Item -ItemType Directory -Force '$(SHUTTLE)/etc/shuttlecraft' | Out-Null; & '$(SHUTTLE)/ucrt64/bin/zoxide.exe' init bash --cmd cd | Set-Content -NoNewline:$$false '$(SHUTTLE)/etc/shuttlecraft/zoxide.bash'; Write-Output 'wrote etc/shuttlecraft/zoxide.bash'

bench: ## time bash -c true and git status (BENCH_RUNS each) in the installed Git and Shuttlecraft
	@$(call time,official     bash -c true,$(INSTALLED)/usr/bin/bash.exe,-c true)
	@$(call time,shuttlecraft bash -c true,$(SHUTTLE)/usr/bin/bash.exe,-c true)
	@$(call time,official     git status,$(INSTALLED)/cmd/git.exe,-C '$(BENCH_REPO)' status)
	@$(call time,shuttlecraft git status,$(SHUTTLE)/cmd/git.exe,-C '$(BENCH_REPO)' status)
	@$(bench-report)
	@$(bench-show)

# The real git.exe of each (not the cmd/ wrapper): installed (mingw64), the SDK's stock build and
# the native build (both ucrt64), so a difference is the build or the git version, not the wrapper.
# Each reads its own etc/gitconfig, and the SDK's has no core.fscache: set it for all of them.
BENCH_GITOPTS ?= -c core.fscache=true
bench-git: ## time git status (BENCH_RUNS each) for installed, SDK stock and native git, fsmonitor off and on
	@$(call time,official,$(INSTALLED)/mingw64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
	@$(call time,sdk     ,$(SDK)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
	@$(call time,native  ,$(SHUTTLE)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
	@$(call time,fsmonitor official,$(INSTALLED)/mingw64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
	@$(call time,fsmonitor sdk     ,$(SDK)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
	@$(call time,fsmonitor native  ,$(SHUTTLE)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
	@$(bench-report)
	@$(bench-show)

# The same cases as bench-git on a big real repo (UnrealEngine: ~204k tracked files, on exFAT).
STATUS_REPO ?= H:/ws/UnrealEngine
bench-status: BENCH_REPO = $(STATUS_REPO)
bench-status: ## time git status (BENCH_RUNS each) like bench-git, on the big repo STATUS_REPO
	@$(call time,official,$(INSTALLED)/mingw64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
	@$(call time,sdk     ,$(SDK)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
	@$(call time,native  ,$(SHUTTLE)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=false status)
	@$(call time,fsmonitor official,$(INSTALLED)/mingw64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
	@$(call time,fsmonitor sdk     ,$(SDK)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
	@$(call time,fsmonitor native  ,$(SHUTTLE)/ucrt64/bin/git.exe,-C '$(BENCH_REPO)' $(BENCH_GITOPTS) -c core.fsmonitor=true status)
	@$(bench-report)
	@$(bench-show)

##@ install

# Where Shuttlecraft is installed. D=... is short for DEST=... Not C: (nearly full), not the Dev
# Drive (gone until `make mount`), not exFAT H: (no file owners: git's dubious-ownership checks).
DEST ?= $(or $(D),A:/applications/Shuttlecraft)

install: ## mirror out/Shuttlecraft to DEST (D= for short; default A:/applications/Shuttlecraft; asks first)
	@if (-not (Test-Path '$(SHUTTLE)/cmd/git.exe')) { Write-Error 'no $(SHUTTLE), run make shuttlecraft'; exit 1 }
	@$$busy = @(Get-Process | Where-Object { $$_.Path -like '$(subst /,\,$(DEST))\*' }); if ($$busy) { Write-Error ('close what runs from $(DEST) first: ' + (($$busy.Name | Sort-Object -Unique) -join ', ')); exit 1 }
	@if ((Read-Host 'mirror $(SHUTTLE) to $(DEST)? files there that are not in the build are deleted [y/N]') -ne 'y') { exit 1 }
	@robocopy '$(SHUTTLE)' '$(DEST)' /MIR /COPY:DAT /DCOPY:DAT /MT:8 /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null; if ($$LASTEXITCODE -ge 8) { exit 1 }; 'mirrored $(SHUTTLE) -> $(DEST)'

install-setup: ## add DEST/cmd to the user PATH and a Windows Terminal profile for DEST (WHATIF=1: dry run)
	pwsh.exe -NoProfile -File '$(CURDIR)/scripts/install-setup.ps1' -Dest '$(DEST)' $(if $(WHATIF),-WhatIf)

# The release archive: out/Shuttlecraft-VERSION.7z plus a .sha256 next to it. It unpacks into a
# Shuttlecraft/ folder. install-setup.ps1 and the license notes ride along at the top.
PACKAGE := $(OUT)/Shuttlecraft-$(VERSION).7z
package: ## pack out/Shuttlecraft into out/Shuttlecraft-VERSION.7z (+ .sha256) for a release
	@Copy-Item -Force '$(CURDIR)/scripts/install-setup.ps1', '$(CURDIR)/LICENSE', '$(CURDIR)/THIRD-PARTY.md' '$(SHUTTLE)/'
	@if (Test-Path '$(PACKAGE)') { Remove-Item '$(PACKAGE)' }
	@& '$(SDK)/ucrt64/bin/7z.exe' a -t7z -mx=7 -mmt=on -bso0 -bsp0 '$(PACKAGE)' '$(SHUTTLE)'; if ($$LASTEXITCODE) { exit 1 }
	@$$h = (Get-FileHash -Algorithm SHA256 '$(PACKAGE)').Hash.ToLower(); Set-Content -NoNewline '$(PACKAGE).sha256' ('{0}  {1}' -f $$h, (Split-Path -Leaf '$(PACKAGE)')); '  packed {0} ({1:N0} MB)' -f '$(PACKAGE)', ((Get-Item '$(PACKAGE)').Length / 1MB)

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

help: ## this list
	@Select-String -Path Makefile -Pattern '^##@ (.*)', '^([a-z-]+):.*## (.*)' | ForEach-Object { $$g = $$_.Matches[0].Groups; if ($$_.Line.StartsWith('##@')) { ''; $$g[1].Value } else { '  {0,-16} {1}' -f $$g[1].Value, $$g[2].Value } }

status: ## versions of the installed git, the built git and the SDK sources
	@git --version
	@if (Test-Path '$(SRC)/git/git.exe') { & '$(SRC)/git/git.exe' --version } else { 'built git: none' }
	@Get-ChildItem '$(SRC)' -Directory | ForEach-Object { '{0,-16} {1}' -f $$_.Name, (git -C $$_.FullName log -1 --format='%h %cs' 2>$$null) }

.PHONY: devdrive mount unmount move remove-old fetch sdk src bump update deps sdk-update mingw64-old-deps go-cargo-deps shell build flags git git-ref git-mi git-mingw64-old msys-pkgs test stage shuttlecraft extras extras-go-cargo defaults bench bench-git bench-status install install-setup package clean clean-flags clean-sdk help status

define nl


endef
