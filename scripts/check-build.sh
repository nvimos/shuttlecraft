#!/usr/bin/env bash
# Check a built or installed Shuttlecraft. Runs inside Shuttlecraft's own login shell,
# so / is the Shuttlecraft folder (make check-build, .github/workflows/check-release.yml):
#
#   <Shuttlecraft>\bin\bash.exe -l scripts/check-build.sh [git-version]
#
# git-version (2.56.1.windows.1) is what `git version` must print; empty = not checked.
# CHECK_SHELL_MS: start-up budget of an interactive login shell (default 3000).
# Prints one line per check, `passed <check>` or `failed <check> <detail>`; exit 1 if any failed.
set -u
here=$(cd "$(dirname "$0")" && pwd)
want=${1:-}
budget=${CHECK_SHELL_MS:-3000}
failed=0
pass() { printf '%7s %s\n' passed "$*"; }
fail() { printf '%7s %s\n' failed "$*"; failed=$((failed + 1)); }
work=$(mktemp -d 2>/dev/null || mktemp -d -p "$HOME")
trap 'rm -rf "$work"' EXIT

# Test Shuttlecraft, not the settings of whoever runs this: an empty home folder, no git overrides.
mkdir "$work/home" && export HOME=$work/home
unset GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_NOSYSTEM GIT_CONFIG_COUNT GIT_PAGER PAGER BASH_ENV XDG_CONFIG_HOME

# DLLs: every program and DLL in ucrt64/bin and usr/bin finds what it imports.
ps=$(command -v pwsh || command -v powershell)
if out=$("$ps" -NoProfile -File "$(cygpath -w "$here/dll-check.ps1")" -Root "$(cygpath -w /)" \
	-Allow "$(cygpath -w "$here/check-build-dll-allow.txt")" 2>&1); then
	pass dlls
else
	while IFS= read -r l; do fail "dlls ${l#missing }"; done <<< "$out"
fi

# Tools: each line of check-build-tools.txt runs and exits 0.
n=0 before=$failed
while read -r cmd args; do
	[[ -z $cmd || $cmd == '#'* ]] && continue
	n=$((n + 1))
	# shellcheck disable=SC2086
	timeout 20 "$cmd" $args </dev/null >/dev/null 2>&1 || fail "tool $cmd $args (exit $?)"
done < "$here/check-build-tools.txt"
(( failed == before )) && pass "tools ($n)"

# git: version, mimalloc, a commit round trip, delta as the pager.
if [[ -n $want ]]; then
	v=$(git version)
	# The build applies the mimalloc patch on top of the tag, so git may call itself <tag>.dirty.
	[[ $v == "git version $want" || $v == "git version $want".* ]] && pass "git version $want" || fail "git version: $v, want $want"
fi
MIMALLOC_SHOW_STATS=1 git version 2>&1 >/dev/null | grep -q 'heap stats' && pass 'git mimalloc' || fail 'git mimalloc (no heap stats)'
(
	cd "$work" && git -c init.defaultBranch=main init -q repo && cd repo &&
	git config user.name check && git config user.email check@example.invalid && git config core.autocrlf false &&
	printf 'one\n' > a.txt && git add a.txt && git commit -qm one &&
	printf 'two\n' >> a.txt && git commit -qam two &&
	test -z "$(git status --porcelain)" &&
	test "$(git rev-list --count HEAD)" = 2 &&
	git log -p -1 | delta --paging=never | grep -q two
) && pass 'git round trip' || fail 'git round trip (init, commit, status, log -p | delta)'
[[ $(git config core.pager) == delta ]] && pass 'git core.pager delta' || fail "git core.pager: $(git config core.pager)"

# No GUI: none of these programs, and no package that was left out (scripts/prune.ps1).
gui=$(cd / && ls -d git-bash.exe cmd/git-gui.exe cmd/gitk.exe usr/bin/mintty.exe {usr,ucrt64}/bin/{wish,tclsh}*.exe \
	{usr,ucrt64}/bin/gitk {usr/lib,ucrt64/libexec}/git-core/git-gui* usr/bin/parallel.exe \
	ucrt64/bin/git-{askpass,askyesno,credential-manager}.exe 2>/dev/null)
[[ -z $gui ]] && pass 'no GUI files' || fail "GUI files: $(tr '\n' ' ' <<< "$gui")"

# What is left out says so, instead of failing on a missing DLL. Only Shuttlecraft's own folders are
# searched: git also runs a `git-gui` it finds on PATH, and an installed Git for Windows has one.
# If git-gui is shipped after all, it opens a window and waits: hence the timeout.
own=/usr/local/bin:/ucrt64/bin:/usr/bin:/cmd
gui=$(PATH=$own timeout --foreground 15 git -c help.autocorrect=0 gui 2>&1 | head -1)
[[ $gui == *"'gui' is not a git command"* ]] && pass 'git gui not included' || fail "git gui: $gui"
gitk=$(PATH=$own; command -v gitk) && fail "gitk found: $gitk" || pass 'gitk not included'

# Our git from its other names: the same version, a real merge, hard links.
# Without Perl there is no MSYS git package, so usr/bin may hold no git at all.
[[ ! -e /usr/bin/git.exe || $(/usr/bin/git.exe version) == "$(/ucrt64/bin/git.exe version)" ]] &&
	pass 'usr/bin git version' || fail "usr/bin git version: $(/usr/bin/git.exe version 2>&1 | head -1)"
(
	cd "$work/repo" && git switch -qc side && echo b > b.txt && git add b.txt && git commit -qm side &&
	git switch -q main && echo c > c.txt && git add c.txt && git commit -qm main &&
	git merge -q -s recursive --no-edit side && test -f b.txt
) && pass 'git merge' || fail 'git merge -s recursive'
links=$(stat -c %h /ucrt64/bin/git.exe)
(( links > 1 )) && pass "git.exe hard links ($links)" || fail 'git.exe is not hard linked'

# No Perl (packages.perl.md).
[[ ! -e /usr/bin/perl.exe && ! -e /usr/bin/ack && ! -e /usr/bin/vendor_perl/ack && ! -d /usr/lib/perl5 && ! -d /usr/share/perl5 ]] && pass 'no Perl' || fail 'Perl is shipped'
listed=$(grep -E '^(mingw-w64-ucrt-x86_64-)?(tcl|tk|expect|parallel|cloc|tig|git-crypt|ack|mosh) ' /etc/package-versions.txt)
[[ -z $listed ]] && pass 'no left-out packages' || fail "left-out package listed: $(tr '\n' ' ' <<< "$listed")"

# Only our git: no git.exe in the tree may be the SDK's (scripts/replace-stock-git.ps1).
ours=$(sha256sum < /ucrt64/bin/git.exe)
stock=$(for f in $(find /usr /ucrt64 -name git.exe; ls /usr/lib/git-core/git-add.exe 2>/dev/null); do [[ $(sha256sum < "$f") == "$ours" ]] || echo "$f"; done)
[[ -z $stock ]] && pass 'every git.exe is ours' || fail "not our git: $(tr '\n' ' ' <<< "$stock")"

# man: pages render, git help uses them, no section 3.
MANPAGER=cat man git 2>&1 | grep -q 'git - the stupid content tracker' && pass 'man git' || fail "man git: $(MANPAGER=cat man git 2>&1 | head -1)"
# git help puts a Windows path in MANPATH; man.shuttlecraft.cmd (etc/shuttlecraft.gitconfig)
# drops it. Without that viewer, or without col, this says "No manual entry" or nothing.
if MANPAGER=cat PAGER=cat git status --help 2>&1 | grep -q 'git-status - Show the working tree status'; then
	pass 'git status --help'
else
	fail "git status --help: $(MANPAGER=cat PAGER=cat git status --help 2>&1 | head -1)"
fi
if [[ -d /usr/share/man/man3 || -d /ucrt64/share/man/man3 ]]; then fail 'man section 3 is shipped'; else pass 'no man section 3'; fi

# Login shell: quiet, the profile functions defined, within the budget.
t0=$(date +%s%N)
types=$(bash -l -i -c 'type -t aa ymd giti cd xa' 2>"$work/err")
ms=$(( ($(date +%s%N) - t0) / 1000000 ))
# Without a terminal bash says it has no job control; that is not the profile.
err=$(grep -vE 'cannot set terminal process group|no job control in this shell' "$work/err")
[[ -z $err ]] && pass 'login shell stderr empty' || fail "login shell stderr: $(head -1 <<< "$err")"
[[ $(tr '\n' ' ' <<< "$types") == 'function function function function function ' ]] && pass 'profile functions' ||
	fail "profile functions: $(tr '\n' ' ' <<< "$types")"
(( ms <= budget )) && pass "login shell ${ms} ms" || fail "login shell ${ms} ms, budget ${budget} ms"

# The update command installs beside this Shuttlecraft, not inside it (curl is faked: no network).
update=$(bash -l -i -c 'curl() { echo "{\"tag_name\":\"v0\"}"; }; shuttlecraft-update-check' 2>/dev/null)
dest=${update##*-Dest } dest=${dest//\'/}
root=$(cygpath -m /) root=${root%/}
[[ -n $update && -d ${dest%/}/${root##*/}/ucrt64/bin ]] && pass 'update command' || fail "update command: -Dest $dest"

(( failed == 0 ))
