# Shuttlecraft: listing, viewing and moving around files.

[[ $- == *i* ]] || return 0

if command -v eza &>/dev/null; then
	alias ls='eza -F --group-directories-first'
	alias ll='eza -lF --group-directories-first --git'
	alias l1='eza -1F'
	alias rt='eza -1 --sort=modified'          # oldest first, newest at the bottom
	alias lt='eza --tree --level=2'
else
	alias ls='ls -F --color=auto --show-control-chars'
	alias ll='ls -l'
	alias l1='ls -1'
	alias rt='ls -rt1'
fi
command -v bat &>/dev/null && alias cat='bat --paging=never'
alias can='\cat -n'
alias la='ls -a'
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'
alias rd=rmdir
alias ..='cd ..'
alias dus='du -sm * | sort -n'

md() { mkdir -p -- "$1" && cd -- "$1" && pwd; }    # make a dir and go there
# Go to a dir, or to the dir of a file (also of one that doesn't exist yet).
cf() { if [[ -d $1 ]]; then cd -- "$1"; else cd -- "$(dirname -- "$1")"; fi; }
cz() { local f; f=$(fzf) && cf "$f"; }             # go to the dir of a file picked with fzf
# Delete the empty dirs under a dir (default .), deepest first, printing each.
rmdirr() { find "${1:-.}" -mindepth 1 -type d -empty -print -delete; }
# Pick one of the files rg finds for a pattern and open it at the first match; again until
# an empty pick.
vim-rg() {
	local f
	select f in $(rg -l -e "$1"); do
		[[ -n $f ]] || break
		"${EDITOR:-nvim}" "$f" "+/$1"
	done
}

# find-latest [dir]: files under a dir, newest last (.git left out).
find-latest() { find "${1:-.}" -not -path '*/.git/*' -type f -printf '%T@ %p\n' | sort -n | cut -d' ' -f2-; }
alias rtl=find-latest
ls-sizes-dirs() { find . -mindepth 1 -maxdepth 1 -type d -print0 | xargs -0r du -smc | sort -n; }   # MB, sorted, total
ls-sizes-files() { find . -mindepth 1 -maxdepth 1 -type f -print0 | xargs -0r du -smc | sort -n; }
ls-longest() { find . -mindepth 1 -maxdepth 1 -type f -printf '%f\n' | awk '{ print length($0), $0 }' | sort -n; }
# ls-reverse-ext [glob]: matching paths with their parts reversed, in columns (default *.js).
ls-reverse-ext() { find . -name "${1:-*.js}" | sort | awk -F/ '{ for (i = NF; i > 0; i--) printf "%s/", $i; print "" }' | column -ts/; }
perms() { stat -c '%A %4a %-8U %-8G %u:%g %n' "$@"; }  # mode, octal, owner, group
rsync-progress() { rsync -a --info=progress2,stats1 --no-i-r -h "$@"; }   # one overall progress line

# archive-dir dir...: replace each dir with a tarball next to it (zstd, else pigz, else gzip).
# The dir is removed only when tar succeeded and the tarball exists. Prints per dir: seconds,
# MB before, MB after, ratio, MB/s, files/s, name.
archive-dir() {
	local ext=gz comp=gzip d tar t files before after
	command -v pigz &>/dev/null && comp='pigz -T0'
	command -v zstd &>/dev/null && { ext=zst; comp='zstd -T0'; }
	for d; do
		[[ -d $d ]] || { echo "skipped $d (not a dir)" >&2; continue; }
		d=${d%/} tar=${d%/}.tar.$ext t=$SECONDS
		if tar -c -f "$tar" --use-compress-program="$comp" "$d" && [[ -f $tar ]]; then
			t=$(( SECONDS - t )); (( t < 1 )) && t=1
			files=$(tar tf "$tar" | wc -l)
			before=$(du -sm "$d" | cut -f1) after=$(du -sm "$tar" | cut -f1)
			printf '%ds %d 100%% %d %.0f%% %.0fmb/s %.0ffiles/s %s\n' "$t" "$before" "$after" \
				"$(( before ? 100 * after / before : 0 ))" "$(( before / t ))" "$(( files / t ))" "$d"
			command rm -rf -- "$d"
		fi
	done
}

# mv-pv from to: copy one big file with a pv progress bar (to may be a dir).
mv-pv() {
	local from=$1 to=$2
	[[ -f $from && -d $to ]] && to=$to/${from##*/}
	pv -t -pear -s "$(stat -c %s -- "$from")" < "$from" > "$to"
}
