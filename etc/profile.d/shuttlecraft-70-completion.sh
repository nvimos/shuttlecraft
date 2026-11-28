# Shuttlecraft: its bash completions (etc/bash_completion.d/shuttlecraft-*.bash), e.g. make
# targets.

[[ $- == *i* ]] || return 0

for __sc_f in /etc/bash_completion.d/shuttlecraft-*.bash; do
	[[ -r $__sc_f ]] && source "$__sc_f"
done
unset __sc_f
