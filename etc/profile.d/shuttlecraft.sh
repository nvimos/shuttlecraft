# Shuttlecraft's bash defaults: aliases and helpers that use the shipped tools.
# /etc/profile sources this before ~/.bash_profile and ~/.bashrc, so anything there wins:
# `unalias cat`, `unset -f math`, your own alias with the same name.
# Prompt: the Git for Windows one. For starship, set SHUTTLECRAFT_PROMPT=starship in the Windows
# environment (setx SHUTTLECRAFT_PROMPT starship) or put `eval "$(starship init bash)"` in ~/.bashrc.

[[ $- == *i* ]] || return 0

have() { command -v "$1" &>/dev/null; }
# A REG_DWORD's first byte, read in-process (no reg.exe: every Windows process costs ~80 ms).
regbyte() { local b=; IFS= read -r -d "" -n 1 b < "/proc/registry/$1" 2>/dev/null; printf -v REPLY %d "'$b"; }   # sets REPLY, no subshell

# UTF-8 console code page, so native Windows tools (bat, eza, ...) print UTF-8 correctly.
# Skipped when the console default already is UTF-8 (HKCU\Console CodePage = 65001 = 0xFDE9).
regbyte HKEY_CURRENT_USER/Console/CodePage; [[ $REPLY == 233 ]] || { have chcp.com && chcp.com 65001 >/dev/null; }

HISTCONTROL=ignoreboth
HISTIGNORE=exit:quit
HISTSIZE=10000
HISTFILESIZE=100000
shopt -s histappend

## files
if have eza; then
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
have bat && alias cat='bat --paging=never'
alias can='\cat -n'
alias rm='rm -i'
alias cp='cp -i'
alias ..='cd ..'
alias dus='du -sm * | sort -n'

md() { mkdir -p -- "$1" && cd -- "$1" && pwd; }    # make a dir and go there
cf() { cd -- "$(dirname -- "$1")"; }               # go to the dir of a file

## git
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

if have gh; then
	__gh_last_run() { gh run list --limit 1 --json databaseId --jq '.[0].databaseId'; }
	gh-runs() { gh run list "$@"; }
	gh-log() { gh run view "${1:-$(__gh_last_run)}" --log; }
	gh-watch() { gh run watch "${1:-$(__gh_last_run)}"; }
fi

## math: integer shell arithmetic, x for *, ^ for **, [ ] for ( ). bc for decimals.
math() { local e=$*; e=${e//x/*}; e=${e//^/**}; e=${e//[/(}; e=${e//]/)}; echo $(( e )); }
sum() { local e=$*; math "${e// /+}"; }
alias m=math

## Windows
# Run a command without MSYS turning /x args into C:\... paths.
no-win-path() { MSYS_NO_PATHCONV=1 "$@"; }
robocopy() { MSYS_NO_PATHCONV=1 robocopy.exe "$@"; }

if have pwsh; then __sc_ps=pwsh; else __sc_ps=powershell; fi
clip-i() { "$__sc_ps" -NoProfile -Command '$in = @($input); if ($in.Count) { $in | Out-String -Stream | Set-Clipboard }'; }
clip-o() { "$__sc_ps" -NoProfile -Command 'Get-Clipboard'; }
xclip() {
	case $1 in
		-i) clip-i ;;
		-o) clip-o ;;
		*) echo 'usage: xclip -i (stdin to clipboard) | xclip -o (clipboard to stdout)' >&2; return 2 ;;
	esac
}

if have winget.exe; then
	alias ai='winget install'
	alias as='winget search'
fi

# Everything search, with / paths.
if have es.exe; then
	es() { es.exe "$@" | sed -e 's:\\:/:g; s,^\([A-Z]\):,/\l\1,'; }
	alias locate=es
fi

## ssh-agent: the Windows OpenSSH agent when its service runs (keys shared with Windows ssh,
## VS Code, ...), else one Git Bash agent per user on ~/.ssh/agent.sock. Skipped when
## SSH_AUTH_SOCK is already set.
if [[ -z $SSH_AUTH_SOCK ]]; then
	__sc_winssh=/c/Windows/System32/OpenSSH
	# Service start type 2 = automatic (read from the registry; sc.exe query costs ~70 ms).
	if [[ -x $__sc_winssh/ssh-add.exe ]] &&
		regbyte HKEY_LOCAL_MACHINE/SYSTEM/CurrentControlSet/Services/ssh-agent/Start && [[ $REPLY == 2 ]]; then
		PATH=$__sc_winssh:$PATH                 # its agent is a named pipe only these reach
		export GIT_SSH=$__sc_winssh/ssh.exe
	elif have ssh-agent; then
		mkdir -p ~/.ssh
		export SSH_AUTH_SOCK=~/.ssh/agent.sock
		ssh-add -l &>/dev/null
		if [[ $? == 2 ]]; then                  # 2: no agent on the socket
			rm -f "$SSH_AUTH_SOCK"
			eval "$(ssh-agent -a "$SSH_AUTH_SOCK")" >/dev/null
		fi
	fi
	unset __sc_winssh
fi

## completion
for __sc_f in /etc/bash_completion.d/shuttlecraft-*.bash; do
	[[ -r $__sc_f ]] && source "$__sc_f"
done
unset __sc_f

## prompt
[[ $SHUTTLECRAFT_PROMPT == starship ]] && have starship && eval "$(starship init bash)"

## cd is zoxide: `cd foo` jumps to the most used dir matching foo, `cdi` picks with fzf; a real
## path works like plain cd. Last, so it wraps the final cd. The init script is generated at
## build time (make defaults); running `zoxide init` here would cost ~100 ms per shell.
if have zoxide; then
	if [[ -r /etc/shuttlecraft/zoxide.bash ]]; then source /etc/shuttlecraft/zoxide.bash
	else eval "$(zoxide init bash --cmd cd)"; fi
fi

unset -f have regbyte
