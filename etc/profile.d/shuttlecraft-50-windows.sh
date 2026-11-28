# Shuttlecraft: Windows helpers: paths, clipboard, winget, Everything search.

[[ $- == *i* ]] || return 0

# Run a command without MSYS turning /x args into C:\... paths.
no-win-path() { MSYS_NO_PATHCONV=1 "$@"; }
robocopy() { MSYS_NO_PATHCONV=1 robocopy.exe "$@"; }

# Clipboard: xclip -i (stdin to clipboard), xclip -o (clipboard to stdout).
clip-i() { "$(command -v pwsh || echo powershell)" -NoProfile -Command '$in = @($input); if ($in.Count) { $in | Out-String -Stream | Set-Clipboard }'; }
clip-o() { "$(command -v pwsh || echo powershell)" -NoProfile -Command 'Get-Clipboard'; }
xclip() {
	case $1 in
		-i) clip-i ;;
		-o) clip-o ;;
		*) echo 'usage: xclip -i (stdin to clipboard) | xclip -o (clipboard to stdout)' >&2; return 2 ;;
	esac
}

if command -v winget.exe &>/dev/null; then
	alias ai='winget install'
	alias as='winget search'
fi

# Everything search (es.exe), with / paths.
if command -v es.exe &>/dev/null; then
	es() { es.exe "$@" | sed -e 's:\\:/:g; s,^\([A-Z]\):,/\l\1,'; }
	alias locate=es
fi
