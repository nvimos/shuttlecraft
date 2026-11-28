# Shuttlecraft: cd is zoxide. `cd foo` jumps to the most used dir matching foo, `cdi` picks one
# with fzf; a real path works like plain cd. The init script is generated at build time
# (make defaults): running `zoxide init` here would cost ~100 ms per shell.

[[ $- == *i* ]] || return 0
command -v zoxide &>/dev/null || return 0

if [[ -r /etc/shuttlecraft/zoxide.bash ]]; then
	source /etc/shuttlecraft/zoxide.bash
else
	eval "$(zoxide init bash --cmd cd)"
fi
