# Shuttlecraft: small helpers that fit nowhere else.

[[ $- == *i* ]] || return 0

while-true() { while :; do eval "$@"; sleep 0.3; done; }   # rerun a command until ctrl-c

# c2k / k2c: Celsius to Kelvin and back, from the args or stdin.
c2k() { if (($#)); then printf '%s\n' "$@"; else command cat; fi | awk '{ printf "%.2f\n", $1 + 273.15 }'; }
k2c() { if (($#)); then printf '%s\n' "$@"; else command cat; fi | awk '{ printf "%.2f\n", $1 - 273.15 }'; }

# generate-pass-openssl [n]: a random password of n printable characters (default 64), no quotes.
generate-pass-openssl() { openssl rand 4096 | tr -cd '[:graph:]' | tr -d "\"'" | head -c "${1:-64}"; echo; }

# errno n: what exit code or errno n means. errno cmd...: run it and explain its exit code.
# errno trap: the signal list.
errno() {
	case $1 in
		'') echo 'usage: errno n | errno cmd... | errno trap' >&2; return 2 ;;
		trap) kill -l; return ;;
		*[!0-9]*) "$@"; errno $?; return ;;
	esac
	local s=$1
	case $s in
		0) echo 'exit 0: success' ;;
		1) echo 'exit 1: general error' ;;
		2) echo 'exit 2: misuse of a shell builtin (or errno 2, ENOENT)' ;;
		126) echo 'exit 126: found but not executable (often EACCES)' ;;
		127) echo 'exit 127: command not found (often ENOENT)' ;;
		128) echo 'exit 128: invalid exit argument' ;;
		*)
			if ((s > 128)); then
				echo "exit $s: killed by signal $((s - 128)) (SIG$(kill -l $((s - 128))))"
			else
				echo "exit $s: program-defined; as errno: $(command errno "$s" 2>&1)"
			fi ;;
	esac
}

# is-binary file: says binary or text on stderr; exit 0 for binary, 1 for text, 2 if missing.
# Looks at the first 32 KB for characters that are not printable or space.
is-binary() {
	local count
	[[ -e $1 ]] || { echo "$1: file not found" >&2; return 2; }
	count=$(head -c 32768 "$1" | tr -d '[:graph:][:space:]«»✓✗✓…' | wc -c)
	if [[ $count -gt 0 ]]; then echo "$1: binary" >&2; return 0; fi
	echo "$1: text" >&2
	return 1
}

# base64-file file: prints commands that recreate the file (gzip + base64), to paste elsewhere.
base64-file() {
	local b
	b=$(gzip -c -- "$1" | base64 -w 0) || return
	printf 'echo %q | base64 -d | zcat > %q\nchmod +x %q\n' "$b" "$1" "$1"
}

# sman page: a man page as plain ASCII text (no formatting, straight quotes).
sman() { man "$@" | col -bx | sed -e 's/\x1B\[[0-9;]*[mGKHF]//g' -e 's/[“”]/"/g' -e "s/[‘’]/'/g"; }

# shuttlecraft-version: which Shuttlecraft release this is (etc/shuttlecraft-release, written by
# make package; a local build has none) and the git in it.
shuttlecraft-version() {
	if [[ -r /etc/shuttlecraft-release ]]; then command cat /etc/shuttlecraft-release; else echo 'release (a local build, not a release)'; fi
	git version
}
# shuttlecraft-update-check: the newest release on GitHub, and how to get it when it is newer.
shuttlecraft-update-check() {
	local have want root dest
	root=$(cygpath -m /); root=${root%/}
	dest=${root%/*}/          # the folder above; not `cygpath /..`, which is / again
	have=$(sed -n 's/^release //p' /etc/shuttlecraft-release 2>/dev/null)
	want=$(curl -fsS https://api.github.com/repos/nvimos/shuttlecraft/releases/latest | jq -r .tag_name) || return
	if [[ $have == "$want" ]]; then
		echo "current $have"
	else
		echo "  newer $want (this is ${have:-a local build})"
		echo "    get pwsh '$root/get-release.ps1' -Tag $want -Dest '$dest'"
	fi
}
