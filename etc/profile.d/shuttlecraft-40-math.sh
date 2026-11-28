# Shuttlecraft: integer arithmetic on the command line, x for *, ^ for **, [ ] for ( ).
# `math 3x[2+5]^2` prints 147, `sum 1 2 3` prints 6. bc is there for decimals.

[[ $- == *i* ]] || return 0

math() { local e=$*; e=${e//x/*}; e=${e//^/**}; e=${e//[/(}; e=${e//]/)}; echo $(( e )); }
sum() { local e=$*; math "${e// /+}"; }
alias m=math
