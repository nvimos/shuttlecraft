# Shuttlecraft override of build-extra's git-prompt.sh (see overrides/overrides.sha256).
# Difference: a slow git cannot keep slowing down the prompt.

# A prompt that takes SHUTTLECRAFT_GIT_TIMEOUT seconds or more, whatever the cause, says
# "slow git", and git is not called for the prompt again in this shell (git-prompt-on undoes it).
# Unpatched git also gets each call cut off at that limit (see below). A git with
# patches/safe-directory-unc.patch ("uncskip" in `git --version`) lacks the one known stall,
# network safe.directory entries (~20 s), and is called directly.
__sc_git_prompt()
{
	local status=$? limit=${SHUTTLECRAFT_GIT_TIMEOUT:-2} start
	[[ $PS1 == *__sc_git* ]] || return $status
	if test -z "$__sc_git_off"
	then
		start=${EPOCHREALTIME/[.,]/}
		__sc_git=$(__git_ps1)
		if ((${EPOCHREALTIME/[.,]/} - start >= limit * 1000000))
		then
			__sc_git_off=1
		fi
	fi
	test -z "$__sc_git_off" || __sc_git=' (slow git)'
	return $status
}
git-prompt-on() { __sc_git_off=; }

if test -f /etc/profile.d/git-sdk.sh
then
	TITLEPREFIX=SDK-${MSYSTEM#MINGW}
else
	TITLEPREFIX=$MSYSTEM
fi

if test -f ~/.config/git/git-prompt.sh
then
	. ~/.config/git/git-prompt.sh
else
	PS1='\[\033]0;$TITLEPREFIX:$PWD\007\]' # set window title
	PS1="$PS1"'\n'                 # new line
	PS1="$PS1"'\[\033[32m\]'       # change to green
	PS1="$PS1"'\u@\h '             # user@host<space>
	PS1="$PS1"'\[\033[35m\]'       # change to purple
	PS1="$PS1"'$MSYSTEM '          # show MSYSTEM
	PS1="$PS1"'\[\033[33m\]'       # change to brownish yellow
	PS1="$PS1"'\w'                 # current working directory
	if test -n "$BASH_VERSION" && test -z "$WINELOADERNOEXEC"
	then
		GIT_EXEC_PATH="$(git --exec-path 2>/dev/null)"
		COMPLETION_PATH="${GIT_EXEC_PATH%/libexec/git-core}"
		COMPLETION_PATH="${COMPLETION_PATH%/lib/git-core}"
		COMPLETION_PATH="$COMPLETION_PATH/share/git/completion"
		if test -f "$COMPLETION_PATH/git-prompt.sh"
		then
			. "$COMPLETION_PATH/git-completion.bash"
			. "$COMPLETION_PATH/git-prompt.sh"
			# Unpatched git: redefine the functions that run git, once, with every call cut
			# off. --foreground keeps git in the terminal's process group, so Ctrl-C reaches it.
			if [[ $(git --version 2>/dev/null) != *uncskip* ]]
			then
				eval "$(declare -f __git_ps1 __git_ps1_show_upstream |
					sed -E 's/(^|[ (])git ([a-z-])/\1command timeout --foreground -k 1 "${SHUTTLECRAFT_GIT_TIMEOUT:-2}" git \2/g')"
			fi
			PS1="$PS1"'\[\033[36m\]'  # change color to cyan
			PS1="$PS1"'$__sc_git'     # set by __sc_git_prompt
			[[ $PROMPT_COMMAND == *__sc_git_prompt* ]] ||
				PROMPT_COMMAND="__sc_git_prompt${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
		fi
	fi
	PS1="$PS1"'\[\033[0m\]'        # change color
	PS1="$PS1"'\n'                 # new line
	PS1="$PS1"'$ '                 # prompt: always $
fi

MSYS2_PS1="$PS1"               # for detection by MSYS2 SDK's bash.basrc

# Evaluate all user-specific Bash completion scripts (if any)
if test -n "$BASH_VERSION" && test -z "$WINELOADERNOEXEC"
then
	for c in "$HOME"/bash_completion.d/*.bash
	do
		# Handle absence of any scripts (or the folder) gracefully
		test ! -f "$c" ||
		. "$c"
	done
fi

# Prevents command completion if line is empty or only has whitespace
# Can be overriden by adding the following to your .bashrc file.
# shopt -u no_empty_cmd_completion
if test -n "$BASH_VERSION"
then
	shopt -s no_empty_cmd_completion
fi
