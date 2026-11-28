# Shuttlecraft: listing, viewing and moving around files.

[[ $- == *i* ]] || return 0

if command -v eza &>/dev/null; then
	alias ls='eza -F --group-directories-first'
	alias ll='eza -lF --group-directories-first --git'
	alias l1='eza -1F'
	alias rt='eza -1 --sort=modified'          # oldest first, newest at the bottom
	alias lt='eza --tree --level=2'
else
	alias ls='ls -F --color=auto --show-control-chars'
	alias ll='ls -l'
	alias l1='ls -1'
	alias rt='ls -rt1'
fi
command -v bat &>/dev/null && alias cat='bat --paging=never'
alias can='\cat -n'
alias la='ls -a'
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'
alias rd=rmdir
alias ..='cd ..'
alias dus='du -sm * | sort -n'

md() { mkdir -p -- "$1" && cd -- "$1" && pwd; }    # make a dir and go there
# Go to a dir, or to the dir of a file (also of one that doesn't exist yet).
cf() { if [[ -d $1 ]]; then cd -- "$1"; else cd -- "$(dirname -- "$1")"; fi; }
cz() { local f; f=$(fzf) && cf "$f"; }             # go to the dir of a file picked with fzf
# Delete the empty dirs under a dir (default .), deepest first, printing each.
rmdirr() { find "${1:-.}" -mindepth 1 -type d -empty -print -delete; }
# Pick one of the files rg finds for a pattern and open it at the first match; again until
# an empty pick.
vim-rg() {
	local f
	select f in $(rg -l -e "$1"); do
		[[ -n $f ]] || break
		"${EDITOR:-nvim}" "$f" "+/$1"
	done
}
