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
OPTFLAGS ?= -O2 -march=native -mtune=native -pipe
# Packages from MSYS2-packages that get rebuilt (the runtime is msys-2.0.dll, behind every fork/exec).
MSYS_PKGS ?= msys2-runtime bash
# Git's optional Rust parts need a windows-gnu Rust toolchain in the SDK; empty = build them.
NO_RUST ?= YesPlease

BASH := $(SDK)/usr/bin/bash.exe
SRC  := $(SDK)/usr/src

# H: records no file ownership, so git refuses the repos without this (passed to every child git).
export GIT_CONFIG_COUNT   := 1
export GIT_CONFIG_KEY_0   := safe.directory
export GIT_CONFIG_VALUE_0 := *
# Keep the SDK shell in the current directory and off the user's ~/.bash_profile.
export CHERE_INVOKING := 1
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

# `make help` prints the `##@` lines as section headers and `target: ## text` as entries.

##@ disk

# H: is exFAT (no hard links: git-gui's install and release.sh need them), C: is too small,
# so the SDK and this project live on a Dev Drive in a VHDX file on H:.
DEV    ?= D
VHDX   ?= H:/vhd/devdrive.vhdx
DEV_GB ?= 64
devdrive = pwsh.exe -NoProfile -File '$(CURDIR)/devdrive.ps1' -Path '$(VHDX)' -Letter $(DEV) -SizeGB $(DEV_GB)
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

SRC_REPOS := git build-extra MSYS2-packages

# The SDK ships usr/src/<repo> as empty repos, some without a remote; add origin before `sdk init`.
src: ## clone git, build-extra and MSYS2-packages into the SDK (usr/src)
	$(foreach r,$(SRC_REPOS),$(call ucrt,cd /usr/src/$(r) && { git remote get-url origin >/dev/null 2>&1 || git remote add origin https://github.com/git-for-windows/$(r); } && sdk init $(r))$(nl))

deps: ## install makedepends and download and patch the sources of MSYS_PKGS (makepkg --nobuild)
	$(foreach p,$(MSYS_PKGS),$(call msys,cd /usr/src/MSYS2-packages/$(p) && sdk makepkg --nobuild)$(nl))

sdk-update: ## update the SDK's packages (pacman -Syu)
	$(call msys,pacman -Syu --noconfirm)

##@ build

build: flags git msys-pkgs ## everything: flags, git, MSYS_PKGS

flags: ## write OPTFLAGS into the SDK's makepkg drop-ins and usr/src/git/config.mak
	@New-Item -ItemType Directory -Force '$(SDK)/etc/makepkg.conf.d', '$(SDK)/etc/makepkg_mingw.conf.d' | Out-Null
	@Set-Content -Path '$(SDK)/etc/makepkg.conf.d/native.conf' -Value 'CFLAGS=''$(OPTFLAGS)''', 'CXXFLAGS=''$(OPTFLAGS)'''
	@Set-Content -Path '$(SDK)/etc/makepkg_mingw.conf.d/native.conf' -Value 'CFLAGS+='' $(OPTFLAGS)''', 'CXXFLAGS+='' $(OPTFLAGS)'''
	@Set-Content -Path '$(SRC)/git/config.mak' -Value 'CFLAGS = $(OPTFLAGS)', 'DEVELOPER =', 'SKIP_DASHED_BUILT_INS = YesPlease', 'NO_RUST = $(NO_RUST)'
	@Write-Output 'wrote $(SDK)/etc/makepkg.conf.d/native.conf' 'wrote $(SDK)/etc/makepkg_mingw.conf.d/native.conf' 'wrote $(SRC)/git/config.mak'

git: ## build git.exe in usr/src/git (UCRT64, config.mak)
	$(call ucrt,make -C /usr/src/git -j$$(nproc))

msys-pkgs: ## build the MSYS_PKGS packages (*.pkg.tar.xz next to each PKGBUILD)
	$(foreach p,$(MSYS_PKGS),$(call msys,cd /usr/src/MSYS2-packages/$(p) && sdk makepkg -f)$(nl))

test: ## run git's own test suite on the build (slow: an hour or more)
	$(call ucrt,make -C /usr/src/git -j$$(nproc) test)

##@ try

PORTABLE  := $(OUT)/PortableGit
MSYS_PKG  := $(SRC)/MSYS2-packages
# Git for Windows to compare against, and the repo and run count for `bench`.
INSTALLED  ?= C:/Program Files/Git
BENCH_REPO ?= $(SRC)/git
BENCH_RUNS ?= 20

# $(call overlay,file,dir): copy a built file into the portable Git if it was built.
overlay = if (Test-Path '$(1)') { Copy-Item -Force '$(1)' '$(2)'; Write-Output 'copied $(notdir $(1))' }
# $(call time,label,exe,args): run exe BENCH_RUNS times and print the total.
time = $$t = Measure-Command { 1..$(BENCH_RUNS) | ForEach-Object { & '$(2)' $(3) | Out-Null } }; '{0,7:N0} ms {1}' -f $$t.TotalMilliseconds, '$(1)'

stage: ## make install the built git into out/stage-git (prefix /ucrt64, nothing is rebuilt)
	$(call ucrt,make -C /usr/src/git install DESTDIR=$$(cygpath -u $(OUT))/stage-git)

portable: stage ## build-extra's PortableGit from the SDK, unpacked to out/PortableGit with the built files over it
	$(call ucrt,/usr/src/build-extra/portable/release.sh --output=$$(cygpath -u $(OUT)) native)
	@if (Test-Path '$(PORTABLE)') { Remove-Item -Recurse -Force '$(PORTABLE)' }
	& '$(SDK)/ucrt64/bin/7z.exe' x -y -bso0 -o'$(PORTABLE)' '$(OUT)/PortableGit-native-64-bit.7z.exe'
	@Copy-Item -Recurse -Force '$(OUT)/stage-git/ucrt64/*' '$(PORTABLE)/ucrt64/'; Write-Output 'copied git (stage-git/ucrt64)'
	@$(call overlay,$(MSYS_PKG)/msys2-runtime/pkg/msys2-runtime/usr/bin/msys-2.0.dll,$(PORTABLE)/usr/bin/)
	@$(call overlay,$(MSYS_PKG)/bash/pkg/bash/usr/bin/bash.exe,$(PORTABLE)/usr/bin/)
	@$(call overlay,$(MSYS_PKG)/bash/pkg/bash/usr/bin/sh.exe,$(PORTABLE)/usr/bin/)
	$$env:PATH = 'C:\Windows\System32;C:\Windows'; Start-Process cmd.exe -ArgumentList '/d', '/c', '.\post-install.bat' -WorkingDirectory '$(PORTABLE)' -NoNewWindow -Wait

bench: ## time bash -c true and git status (BENCH_RUNS each) in the installed and the portable Git
	@$(call time,installed bash -c true,$(INSTALLED)/usr/bin/bash.exe,-c true)
	@$(call time,portable  bash -c true,$(PORTABLE)/usr/bin/bash.exe,-c true)
	@$(call time,installed git status,$(INSTALLED)/cmd/git.exe,-C '$(BENCH_REPO)' status)
	@$(call time,portable  git status,$(PORTABLE)/cmd/git.exe,-C '$(BENCH_REPO)' status)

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
	@Select-String -Path Makefile -Pattern '^##@ (.*)', '^([a-z-]+):.*## (.*)' | ForEach-Object { $$g = $$_.Matches[0].Groups; if ($$_.Line.StartsWith('##@')) { ''; $$g[1].Value } else { '  {0,-12} {1}' -f $$g[1].Value, $$g[2].Value } }

status: ## versions of the installed git, the built git and the SDK sources
	@git --version
	@if (Test-Path '$(SRC)/git/git.exe') { & '$(SRC)/git/git.exe' --version } else { 'built git: none' }
	@Get-ChildItem '$(SRC)' -Directory | ForEach-Object { '{0,-16} {1}' -f $$_.Name, (git -C $$_.FullName log -1 --format='%h %cs' 2>$$null) }

.PHONY: devdrive mount unmount move remove-old fetch sdk src deps sdk-update build flags git msys-pkgs test stage portable bench clean clean-flags clean-sdk help status

define nl


endef
