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

# GitHub Actions runs; the run id defaults to the newest.
gh-runs() { gh run list "$@"; }
gh-log() { gh run view "${1:-$(gh run list --limit 1 --json databaseId --jq '.[0].databaseId')}" --log; }
gh-watch() { gh run watch "${1:-$(gh run list --limit 1 --json databaseId --jq '.[0].databaseId')}"; }
