# bash completion for make                                     -*- shell-script -*-
#
# - targets read from the make database (make -npq), honouring -f/--file and -C/--directory
# - path completion for -f/--file, -C/--directory, -I/--include-dir, -o, -W
# - path completion for the value of a file variable: `make file=<TAB>`, `make f=src/<TAB>`
#   (names in MAKE_COMP_FILE_VARS, space separated)

: "${MAKE_COMP_FILE_VARS:=file f}"

# targets from the make database; args are the -f/-C options of the command line
__comp_make_targets() {
    command make -npq "$@" .DEFAULT 2>/dev/null | awk -F: '
        /^# Not a target/        { skip = 1; next }
        /^# (Files|Finished)/    { files = /Files/; next }
        !files                   { next }
        /^[^#\t%=.][^#\t%=]*:([^=]|$)/ {
            if (skip) { skip = 0; next }
            n = split($1, t, " ")
            for (i = 1; i <= n; i++) print t[i]
            next
        }
        { skip = 0 }
    ' | sort -u
}

_comp_make() {
    local cword=$COMP_CWORD cur=${COMP_WORDS[COMP_CWORD]}
    local prev=${COMP_WORDS[cword-1]} var="" val=""
    local -a mkopts=()
    COMPREPLY=()

    # VAR=value: bash splits at '=' when it is in COMP_WORDBREAKS (the default)
    if [[ $cur == "=" ]]; then
        var=${COMP_WORDS[cword-1]} val=""
    elif [[ $prev == "=" ]] && (( cword >= 2 )); then
        var=${COMP_WORDS[cword-2]} val=$cur
    elif [[ $cur == [A-Za-z_]*=* ]]; then
        var=${cur%%=*} val=${cur#*=}
    fi
    if [[ -n $var ]]; then
        local kind=""
        case $var in
            --directory|--include-dir) kind=d ;;
            --file|--makefile|--old-file|--assume-old|--what-if|--new-file|--assume-new) kind=f ;;
            -*) ;;
            *) [[ " $MAKE_COMP_FILE_VARS " == *" $var "* ]] && kind=f ;;
        esac
        if [[ -n $kind ]]; then
            compopt -o filenames 2>/dev/null
            local IFS=$'\n'
            COMPREPLY=($(compgen -$kind -- "$val"))
            # '=' not a word break: the word still holds "var=", put it back
            [[ $cur == *=* && $cur != "=" ]] && COMPREPLY=("${COMPREPLY[@]/#/$var=}")
        fi
        return
    fi

    case $prev in
        -f|--file|--makefile|-o|--old-file|--assume-old|-W|--what-if|--new-file|--assume-new)
            compopt -o filenames 2>/dev/null
            local IFS=$'\n'; COMPREPLY=($(compgen -f -- "$cur")); return ;;
        -C|--directory|-I|--include-dir)
            compopt -o filenames 2>/dev/null
            local IFS=$'\n'; COMPREPLY=($(compgen -d -- "$cur")); return ;;
        -j|--jobs|-l|--load-average|--max-load|-O|--output-sync|--debug|--eval|--jobserver-style|--shuffle)
            return ;;
    esac

    if [[ $cur == -* ]]; then
        COMPREPLY=($(compgen -W '-B -C -d -e -f -i -I -j -k -l -L -n -o -O -p -q -r -R -s -S -t -v -w -W
            --always-make --directory= --debug --environment-overrides --eval= --file= --help
            --ignore-errors --include-dir= --jobs --keep-going --load-average --dry-run
            --old-file= --output-sync --print-data-base --question --no-builtin-rules
            --no-builtin-variables --silent --stop --touch --trace --version --print-directory
            --no-print-directory --what-if= --warn-undefined-variables' -- "$cur"))
        return
    fi

    # collect -f/-C from the line so the database is read from the right makefile
    local i w
    for (( i = 1; i < ${#COMP_WORDS[@]}; i++ )); do
        (( i == cword )) && continue
        w=${COMP_WORDS[i]}
        case $w in
            -f|--file|--makefile|-C|--directory)
                (( i + 1 < ${#COMP_WORDS[@]} && i + 1 != cword )) || continue
                mkopts+=("$w" "${COMP_WORDS[i+1]/#\~/$HOME}"); (( i++ )) ;;
            -f?*|-C?*) mkopts+=("$w") ;;
        esac
    done

    local IFS=$'\n'
    COMPREPLY=($(compgen -W "$(__comp_make_targets "${mkopts[@]}")" -- "$cur"))
}

complete -F _comp_make make gmake gnumake mingw32-make
