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
alias rm='rm -i'
alias cp='cp -i'
alias ..='cd ..'
alias dus='du -sm * | sort -n'

md() { mkdir -p -- "$1" && cd -- "$1" && pwd; }    # make a dir and go there
cf() { cd -- "$(dirname -- "$1")"; }               # go to the dir of a file
