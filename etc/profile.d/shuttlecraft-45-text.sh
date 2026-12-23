# Shuttlecraft: text in pipes, columns, json.

[[ $- == *i* ]] || return 0

alias g='grep -iE'
alias less='less -iSR'                              # smart case, no wrapping, colours
alias bc='bc -q'
alias sort-log='sort -k1,1M -k2,2n -k3.2,3.9'       # syslog lines: month, day, hh:mm:ss
wcl() { wc -l | tr -d ' \t'; }                       # line count, no padding
xa() { xargs "$@"; }
cutt() { cut -c "1-$(( ${COLUMNS:-$(tput cols)} - ${1:-0} ))"; }     # cut lines to the terminal width; cutt 5: 5 columns less

## grep by several patterns (from stdin; -A/-B/-C pass through to any)
# all a b c: lines matching every pattern (-i first: ignore case).
all() {
	[[ -t 0 ]] && { echo 'all: wants input on stdin' >&2; return 2; }
	local i=
	[[ $1 == -i ]] && { i=i; shift; }
	if (($#)); then
		local p=$1; shift
		grep -aE${i}e "$p" | all ${i:+-i} "$@"
	else
		command cat
	fi
}
# any a b c: lines matching any pattern, ignoring case.
any() {
	[[ -t 0 ]] && { echo 'any: wants input on stdin' >&2; return 2; }
	local p o=()
	for p; do if [[ $p =~ ^-[ABC][0-9]+$ ]]; then o+=("$p"); else o+=(-e "$p"); fi; done
	grep -iaE "${o[@]}"
}
# sans a b c: lines matching none of the patterns, ignoring case.
sans() {
	[[ -t 0 ]] && { echo 'sans: wants input on stdin' >&2; return 2; }
	local p o=()
	for p; do o+=(-e "$p"); done
	grep -viaE "${o[@]}"
}

## columns with awk: number args are columns, other args go to awk (-F, ...)
# aa 3 4 / aa 1,5 / aa -1: print those columns (-1 is the last), default 1 2. Empty columns
# are skipped.
aa() {
	local a c=() o=()
	for a; do if [[ $a =~ ^-*[0-9,]+$ ]]; then c+=("${a//,/ }"); else o+=("$a"); fi; done
	awk "${o[@]}" -v argnum="${c[*]:-1 2}" '
		BEGIN { split(argnum, cols, " "); len = length(cols) }
		{
			for (i in cols) {
				field = cols[i]
				if (field < 0) field = NF + field + 1
				if ($(field) != "") {
					if (NF == cols[i] || len == 1 || i == len) printf "%s", $(field)
					else printf "%s%s", $(field), OFS
				}
			}
			printf "%s", ORS
		}'
}
# awk-sum [col], awk-Avg [col]: sum or average of a column (default 1).
awk-sum() {
	local a c=1 o=()
	for a; do if [[ $a =~ ^[0-9]+$ ]]; then c=$a; else o+=("$a"); fi; done
	awk "${o[@]}" -v c="$c" '{ s += $c } END { print s }'
}
awk-Avg() {
	local a c=1 o=()
	for a; do if [[ $a =~ ^[0-9]+$ ]]; then c=$a; else o+=("$a"); fi; done
	awk "${o[@]}" -v c="$c" '{ s += $c } END { if (NR) printf "%.2f\n", s / NR }'
}
# awk-Avg-all: the average of every column.
awk-Avg-all() {
	awk '{ for (i = 1; i <= NF; i++) s[i] += $i; if (NF > n) n = NF }
		END { for (i = 1; i <= n; i++) printf "%s%s", s[i] / NR, (i < n ? " " : "\n") }' "$@"
}
# awk-round [col]: a column rounded half away from zero.
awk-round() {
	local a c=1 o=()
	for a; do if [[ $a =~ ^[0-9]+$ ]]; then c=$a; else o+=("$a"); fi; done
	awk "${o[@]}" -v c="$c" '{ x = $c; print (x < 0 ? -int(-x + .5) : int(x + .5)) }'
}
# awk-range from [to]: columns from to (default: to the last).
awk-range() {
	local a f= t= o=()
	for a; do
		if [[ $a =~ ^[0-9]+$ ]]; then if [[ -z $f ]]; then f=$a; else t=$a; fi; else o+=("$a"); fi
	done
	awk "${o[@]}" -v f="${f:-1}" -v t="${t:-0}" '
		{ e = t ? t : NF; s = ""; for (i = f; i <= e && i <= NF; i++) s = s (s == "" ? "" : OFS) $i; print s }'
}
awk-uniq() { awk '!seen[$0]++' "$@"; }                                  # drop repeats, keep the order
# awk-count-dupes [report=N]: count of each line; report=N also prints the counts every N lines.
awk-count-dupes() {
	awk 'BEGIN { for (i = 1; i < ARGC; i++) if (ARGV[i] ~ /report=[0-9]+/) { split(ARGV[i], parts, "="); report = parts[2] } }
		{ if (report && NR % report == 0) for (i in _) print _[i], i }
		{ _[$0]++ } END { for (i in _) print _[i], i }' "$@"
}
dupes() { awk-count-dupes "$@" | sort -n; }                             # most frequent last
awk-arg-last() { awk '{ print $NF }' "$@"; }                            # the last column
alias awk-last=awk-arg-last
awk-strip-1() { awk '{ $1 = ""; sub(/^[ \t]+/, ""); print }' "$@"; }    # drop the first column
awk-length() { awk '{ print length($0), $0 }' "$@"; }                   # each line's length first

## sed
thousands() { sed -E ':a; s/([0-9])([0-9]{3})($|[^0-9])/\1,\2\3/; ta' "$@"; }   # 1234567 -> 1,234,567
strip-ansi-colors() { sed 's/\x1b\[[0-9;]*m//g' "$@"; }
sed-strip-bom() { sed 's/^\xEF\xBB\xBF//' "$@"; }
sed-strip-blank-lines() { sed '/^$/d' "$@"; }
sed-squash-blank-lines() { command cat -s "$@"; }                          # runs of blank lines to one
sed-tab24space() { sed 's/\t/    /g' "$@"; }
# sub a b [flags] [file...]: sed -E 's^a^b^flags', no slashes to escape.
sub() { local a=$1 b=$2 c=$3; shift $(( $# < 3 ? $# : 3 )); sed -E "s^$a^$b^$c" "$@"; }

## json
jq-keys() { jq keys "$@"; }                                             # top-level keys
jq-path() { jq -c 'path(..)' "$@"; }                                    # every path
# jq-table: an array of objects as a text table, one column per key.
jq-table() {
	jq -r '[.[] | with_entries(.key |= ascii_downcase)] | (.[0] | keys_unsorted | @tsv), (.[] | map(.) | @tsv)' "$@" |
		column -ts $'\t'
}
# jq-truncate [n]: every string cut to n characters (default 15).
jq-truncate() {
	local n=15
	[[ $1 =~ ^[0-9]+$ ]] && { n=$1; shift; }
	jq --argjson n "$n" '.. |= (if type == "string" then .[0:$n] else . end)' "$@"
}
