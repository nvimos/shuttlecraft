# Shuttlecraft: text in pipes.

[[ $- == *i* ]] || return 0

alias g='grep -iE'
alias less='less -iSR'                              # smart case, no wrapping, colours
alias bc='bc -q'
wcl() { wc -l | tr -d ' \t'; }                       # line count, no padding
alias sort-log='sort -k1,1M -k2,2n -k3.2,3.9'       # syslog lines: month, day, hh:mm:ss
