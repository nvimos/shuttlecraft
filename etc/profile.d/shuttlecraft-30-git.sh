# Shuttlecraft: git and gh shortcuts.

[[ $- == *i* ]] || return 0

alias gs='git status'
alias gl='git log --oneline'
alias gd='git diff'
alias ga='git add'
alias gP='git push'
alias remotes='git remote -vv'
gcm() { git commit -m "$*"; }                      # gcm fix the thing (no quotes needed)
gii() { printf '%s\n' "$@" >> .gitignore; }        # add patterns to .gitignore

# One unstaged file at a time: gl1 names the first, gd1 diffs it, ga1 stages it, so the next
# gd1 shows the next file. Byte-sorted, repo-root relative.
gl1() { git diff --name-only -z | LC_ALL=C sort -z | { IFS= read -r -d '' f && printf '%s\n' "$f"; }; }
gd1() { local f; f=$(gl1) || { echo 'no unstaged changes' >&2; return 1; }; git diff "$@" -- ":(top)$f"; }
ga1() { local f; f=$(gl1) || { echo 'no unstaged changes' >&2; return 1; }; git add -- ":(top)$f" && echo "added $f"; }

git-log-subject() { git log --format='%C(auto)%cd %C(yellow)%h%C(reset) %s' --date=iso "$@"; }

# git-of [path]: the .git dir of the repo a path is in (a worktree's real one too).
git-of() (
	z=${1:-$PWD}; z=${z//\\//}
	while [[ -n $z ]]; do
		if [[ -d $z/.git ]]; then echo "$z/.git"; exit; fi
		if [[ -f $z/.git ]]; then sed -n 's/^gitdir: //p' "$z/.git"; exit; fi
		[[ $z == */* ]] || break
		z=${z%/*}
	done
	exit 1
)

# git-gc-all [dir]: git gc in every repo under a dir. A repo git refuses (exit 128: dubious
# ownership) is added to safe.directory in ~/.gitconfig and gc'd again.
git-gc-all() {
	local g d
	find "${1:-.}" -name .git -prune -print | while IFS= read -r g; do
		d=$(realpath -- "$(dirname -- "$g")")
		echo "$d"
		git -C "$d" gc 2>/dev/null
		if [[ $? -eq 128 ]]; then
			echo "added 'safe' $d"
			git config --global --add safe.directory "$d"
			git -C "$d" gc
			echo
		fi
	done
}

# giti [dir]: go through the untracked files one at a time (binaries and links skipped) and
# add, ignore or delete each.
giti() {
	local files f repl
	mapfile -d '' files < <(git ls-files --others --exclude-standard -z -- "${1:-.}")
	for f in "${files[@]}"; do
		[[ -L $f ]] && { echo "skipped $f (link)"; continue; }
		[[ ! -s $f ]] || grep -qI . "$f" || { echo "skipped $f (binary)"; continue; }
		printf '\n%s: %s lines, %s bytes\n' "$f" "$(wc -l < "$f")" "$(wc -c < "$f")"
		while read -rp 'a add, i ignore, d delete, c cat, h head, l less, e edit, q quit, enter next: ' repl; do
			case $repl in
				a) git add -- "$f"; break ;;
				i) printf '%s\n' "$f" >> .gitignore; break ;;
				d) command rm -i -- "$f"; break ;;
				c) command cat -n -- "$f" ;;
				h) head -n 20 -- "$f" ;;
				l) command less -S -- "$f" ;;
				e) "${EDITOR:-nvim}" "$f" ;;
				q) return ;;
				'') break ;;
			esac
		done
	done
}

# GitHub Actions runs; the run id defaults to the newest.
gh-runs() { gh run list "$@"; }
gh-log() { gh run view "${1:-$(gh run list --limit 1 --json databaseId --jq '.[0].databaseId')}" --log; }
gh-watch() { gh run watch "${1:-$(gh run list --limit 1 --json databaseId --jq '.[0].databaseId')}"; }
