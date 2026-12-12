# Shuttlecraft: ssh-agent. The Windows OpenSSH agent when its service starts automatically (keys
# shared with Windows ssh, VS Code, ...), else one Git Bash agent per user on ~/.ssh/agent.sock.
# Skipped when SSH_AUTH_SOCK is already set.

# /etc/profile.d/env.sh points SSH_ASKPASS at a dialog that is not shipped (no GUI).
[[ -z $SSH_ASKPASS || -e $SSH_ASKPASS ]] || unset SSH_ASKPASS

[[ $- == *i* ]] || return 0
[[ -z $SSH_AUTH_SOCK ]] || return 0

# Service start type, read in-process (sc.exe query costs ~70 ms): 2 = automatic.
__sc_b=
IFS= read -r -d "" -n 1 __sc_b 2>/dev/null < /proc/registry/HKEY_LOCAL_MACHINE/SYSTEM/CurrentControlSet/Services/ssh-agent/Start
printf -v __sc_b %d "'$__sc_b"

if [[ $__sc_b == 2 && -x /c/Windows/System32/OpenSSH/ssh-add.exe ]]; then
	# Its agent is a named pipe that only the Windows ssh binaries reach.
	PATH=/c/Windows/System32/OpenSSH:$PATH
	export GIT_SSH=/c/Windows/System32/OpenSSH/ssh.exe
elif command -v ssh-agent &>/dev/null; then
	mkdir -p ~/.ssh
	export SSH_AUTH_SOCK=~/.ssh/agent.sock
	ssh-add -l &>/dev/null
	if [[ $? == 2 ]]; then                         # 2: no agent on the socket
		rm -f "$SSH_AUTH_SOCK"
		eval "$(ssh-agent -a "$SSH_AUTH_SOCK")" >/dev/null
	fi
fi
unset __sc_b
