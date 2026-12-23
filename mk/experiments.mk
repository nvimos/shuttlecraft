# Experiments from finding out why 2.56 was slower (gettext at start-up, no mimalloc on big
# repos): other git builds next to the main one, each copied runnable to out/<name> for bench
# runs. Not part of a Shuttlecraft build.

##@ experiments

# $(call runnable,shell,worktree,name,bindir): copy usr/src/<worktree>/git.exe and the DLLs it
# loads from <bindir> to out/<name>.
runnable = $(call $(1),d=$$(cygpath -u $(OUT))/$(3) && mkdir -p $$d && cp /usr/src/$(2)/git.exe $$d/ && set -o pipefail && ldd /usr/src/$(2)/git.exe | grep -oE $(4)/[[:alnum:]_.+-]+ | xargs -r cp -t $$d/ && echo built $(OUT)/$(3)/git.exe)
# $(call mingw64,cmd): run a bash command in the SDK as a MINGW64 (msvcrt) shell.
mingw64 = $$env:MSYSTEM = 'MINGW64'; & '$(BASH)' --noprofile --norc -c 'source /etc/profile && $(1)'

# An older git tag built the same way (with gettext, like the official build), for A/B against
# the current one: is a difference the toolchain or the git code?
REF ?= v2.46.2.windows.1
# Tags before UCRT64 support (2.46) treat an unknown MSYSTEM as 32-bit (-D_USE_32BIT_TIME_T,
# --large-address-aware): undo that and set what newer config.mak.uname sets for UCRT64.
# No-ops for a tag that already knows UCRT64.
git-ref-ucrt64 = 'COMPAT_CFLAGS := $$(filter-out -D_USE_32BIT_TIME_T,$$(COMPAT_CFLAGS))', 'BASIC_LDFLAGS := $$(filter-out -Wl$$(comma)--large-address-aware,$$(BASIC_LDFLAGS))', 'BASIC_LDFLAGS += -Wl,--pic-executable,-e,mainCRTStartup', 'prefix = /ucrt64', 'HOST_CPU = x86_64', 'ETC_GITCONFIG = ../etc/gitconfig', 'ETC_GITATTRIBUTES = ../etc/gitattributes'
git-ref: ## build REF (default v2.46.2.windows.1) in usr/src/git-ref, copy it to out/git-ref
	$(call ucrt,cd /usr/src/git && { git rev-parse -q --verify $(REF)^{commit} >/dev/null || git fetch origin tag $(REF); } && if test -e /usr/src/git-ref/.git; then git -C /usr/src/git-ref checkout -q --detach $(REF); else git worktree add -f --detach /usr/src/git-ref $(REF); fi)
	@Set-Content -Path '$(SRC)/git-ref/config.mak' -Value 'CFLAGS = $(OPTFLAGS)', 'DEVELOPER =', 'SKIP_DASHED_BUILT_INS = YesPlease', 'NO_RUST = $(NO_RUST)', $(git-ref-ucrt64)
	$(call ucrt,make -C /usr/src/git-ref -j$$(nproc))
	@$(call runnable,ucrt,git-ref,git-ref,/ucrt64/bin)

# The current git with the mimalloc patch, in its own worktree. Git for Windows dropped mimalloc
# in 37bff807b3 ("Drop mimalloc", 2026-05) after finding no gain in repack; the patch reverts
# that (minus nedmalloc). Check with: MIMALLOC_SHOW_STATS=1 out/git-mi/git.exe version
git-mi: ## build the current git with the mimalloc patch in usr/src/git-mi, copy it to out/git-mi
	$(call ucrt,if test ! -e /usr/src/git-mi/.git; then git -C /usr/src/git worktree add -f --detach /usr/src/git-mi HEAD && git -C /usr/src/git-mi apply --index $$(cygpath -u $(MIMALLOC_PATCH)); fi)
	@Set-Content -Path '$(SRC)/git-mi/config.mak' -Value $(config-mak)
	$(call ucrt,make -C /usr/src/git-mi -j$$(nproc))
	@$(call runnable,ucrt,git-mi,git-mi,/ucrt64/bin)

# The old MINGW64 (msvcrt) toolchain and git's libraries for it. The SDK moved to UCRT64 and has
# no /mingw64 anymore; MSYS2 is retiring MINGW64 (hence -old), so this will stop working one day.
MINGW64_OLD_PKGS ?= gcc curl openssl zlib pcre2 expat libiconv
mingw64-old-deps: ## install the retiring MINGW64 toolchain and git's libraries for it into the SDK
	@New-Item -ItemType Directory -Force '$(SDK)/mingw64' | Out-Null  # else /mingw64 resolves to mingw64.exe and pacman sees a conflict
	$(call msys,pacman -S --needed --noconfirm $(addprefix mingw-w64-x86_64-,$(MINGW64_OLD_PKGS)))

# git-mi on MINGW64: is the slower start-up of 2.56 the UCRT runtime? (No: it was gettext.)
git-mingw64-old: ## build git like git-mi on the retiring MINGW64 toolchain (needs mingw64-old-deps), copy it to out/git-mingw64-old
	$(call mingw64,if test ! -e /usr/src/git-mingw64/.git; then git -C /usr/src/git worktree add -f --detach /usr/src/git-mingw64 HEAD; fi && cd /usr/src/git-mingw64 && p=$$(cygpath -u $(MIMALLOC_PATCH)) && { git apply --reverse --check $$p 2>/dev/null || git apply --index $$p; })
	@Set-Content -Path '$(SRC)/git-mingw64/config.mak' -Value $(config-mak)
	$(call mingw64,make -C /usr/src/git-mingw64 -j$$(nproc))
	@$(call runnable,mingw64,git-mingw64,git-mingw64-old,/mingw64/bin)

.PHONY: git-ref git-mi mingw64-old-deps git-mingw64-old
