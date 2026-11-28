# Shuttlecraft: dates.

[[ $- == *i* ]] || return 0

ymd() { date +%Y-%m-%d; }                            # 2026-11-28
ydh() { date +%Y.%j.%H%M; }                          # 2026.332.1530 (day of year)
date-unix() { date +%s "$@"; }                       # seconds since 1970
date-8601s() { date --iso-8601=seconds; }            # 2026-11-28T15:30:00+01:00
date-week() { date +%Y.w%W; }                        # 2026.w47
# 2611-28_1530; with any argument 2611-28 1530.
date-compact() { if (($#)); then date '+%y%m-%d %H%M'; else date +%y%m-%d_%H%M; fi; }

# date-diff [-s] a [b]: the time between two dates (b: today); -s: seconds only.
date-diff() {
	local s=0 from to d
	[[ $1 == -s ]] && { s=1; shift; }
	from=$(date -d "${1:?date-diff [-s] date [date]}" +%s) && to=$(date -d "${2:-$(date +%F)}" +%s) || return 2
	d=$(( to > from ? to - from : from - to ))
	if ((s)); then
		echo "$d"
	else
		echo "$d seconds"
		echo "$(( d / 3600 )) hours $(( d % 3600 / 60 )) mins"
		echo "$(( d / 86400 )) days"
	fi
}

# days [year] | days from to: one line per day, "<day of year> <date> <month> <ISO week>
# <weekday>"; to is not included, a bare year means its 1 January. Cached in ~/.cache.
days() (
	day() { [[ $1 =~ ^[0-9]{4}$ ]] && echo "$1-01-01" || date -d "$1" +%F 2>/dev/null; }
	case $# in
		0) printf -v Y '%(%Y)T' -1; from=$Y-01-01; to=$((Y + 1))-01-01 ;;
		1) [[ $1 =~ ^[0-9]{4}$ ]] || { echo 'usage: days [year] | days from to' >&2; exit 2; }
		   from=$1-01-01; to=$(($1 + 1))-01-01 ;;
		2) from=$(day "$1") && to=$(day "$2") || { echo 'usage: days [year] | days from to' >&2; exit 2; } ;;
		*) echo 'usage: days [year] | days from to' >&2; exit 2 ;;
	esac
	cache=~/.cache/days.$from.$to
	[[ -s $cache ]] && exec cat "$cache"
	mkdir -p ~/.cache
	# Day count from UTC epochs, so DST can't skip or repeat a day; one date call for all days.
	n=$(( ($(date -u -d "$to" +%s) - $(date -u -d "$from" +%s)) / 86400 ))
	(( n > 0 )) || exit 0
	for ((i = 0; i < n; i++)); do echo "$from + $i days"; done |
		date -f - '+%j %Y-%m-%d %B %V %A' | tee "$cache.tmp" && mv "$cache.tmp" "$cache"
)

# weeks [year]: one line per week (%W, Monday first): first - last day, month. Week 00 (the days
# before the first Monday) shows as 52. Cached in ~/.cache.
weeks() (
	if [[ $1 ]]; then
		[[ $1 =~ ^[0-9]{4}$ ]] || { echo 'usage: weeks [year]' >&2; exit 2; }
		Y=$1
	else
		printf -v Y '%(%Y)T' -1
	fi
	cache=~/.cache/weeks.$Y
	[[ -s $cache ]] && exec cat "$cache"
	mkdir -p ~/.cache
	for i in {0..365}; do echo "$Y-01-01 + $i days"; done |
	date -f - '+%Y %W %m %d' |
	awk -v Y="$Y" '
		$1 != Y { next }                      # day 366 in a non-leap year
		!($2 in first) { first[$2] = $4; mon[$2] = $3; order[++n] = $2 }
		{ last[$2] = $4 }
		END {
			split("january february march april may june july august september october november december", name)
			for (k = 1; k <= n; k++) {
				w = order[k]; m = mon[w]
				printf "%s-%s w %s : %s - %s %s\n", Y, m, (w == "00" ? 52 : w), first[w], last[w], name[m + 0]
			}
		}' | tee "$cache.tmp" && mv "$cache.tmp" "$cache"
)
week() { weeks | awk -v w="$(date +%W)" '$3 == w'; }   # this week

# days-since [date]: the days from a date (or a year; default 1987-12-28) to today, numbered.
days-since() {
	local from=${1:-1987-12-28}
	[[ $from =~ ^[0-9]{4}$ ]] && from=$from-01-01
	days "$from" "$(date -d tomorrow +%F)" | command cat -n
}
