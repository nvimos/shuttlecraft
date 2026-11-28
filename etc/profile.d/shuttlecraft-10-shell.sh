# Shuttlecraft: history and the console code page. The etc/profile.d/shuttlecraft-*.sh files are
# independent; /etc/profile sources them before ~/.bash_profile and ~/.bashrc, so anything there
# wins (`unalias cat`, `unset -f math`, an alias of your own with the same name).

[[ $- == *i* ]] || return 0

HISTCONTROL=ignoreboth
HISTIGNORE=exit:quit
HISTSIZE=10000
HISTFILESIZE=100000
shopt -s histappend
# A runaway recursive function errors out instead of hanging the shell.
FUNCNEST=30

alias reload='source ~/.bash_profile'               # after changing a profile file
path() { tr : '\n' <<< "$PATH"; }                    # PATH, one entry per line
path-uniq() { PATH=$(tr : '\n' <<< "$PATH" | awk '!seen[$0]++' | paste -sd:); }
# Readline key bindings, macros and bind -x commands, in two columns.
binds() {
	{
		bind -p | grep -v -e 'not bound' -e self-insert -e 'do-.*case' -e of-line -e digit
		echo 'macro:-'; bind -s
		echo 'exec:-'; bind -X
	} | column -ts:
}

# UTF-8 console code page, so native Windows tools (bat, eza, ...) print UTF-8 correctly. Skipped
# when the console default already is UTF-8 (HKCU\Console CodePage = 65001 = 0xFDE9, first byte
# 233), read in-process: chcp.com costs ~80 ms.
__sc_b=
IFS= read -r -d "" -n 1 __sc_b 2>/dev/null < /proc/registry/HKEY_CURRENT_USER/Console/CodePage
printf -v __sc_b %d "'$__sc_b"
[[ $__sc_b == 233 ]] || { command -v chcp.com &>/dev/null && chcp.com 65001 >/dev/null; }
unset __sc_b
