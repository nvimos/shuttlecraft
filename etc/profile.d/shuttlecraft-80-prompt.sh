# Shuttlecraft: the prompt stays Git for Windows' unless SHUTTLECRAFT_PROMPT=starship is set in
# the Windows environment (setx SHUTTLECRAFT_PROMPT starship). Or put
# `eval "$(starship init bash)"` in ~/.bashrc.

[[ $- == *i* ]] || return 0

[[ $SHUTTLECRAFT_PROMPT == starship ]] && command -v starship &>/dev/null && eval "$(starship init bash)"
