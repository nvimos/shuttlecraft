#!/bin/bash
# Add packages to a PortableGit that build-extra's release.sh leaves out, plus the man pages it
# strips (make-file-list.sh drops every path with /man/ in it).
#
#   extras.sh <portable-dir> <package>...
#
# Runs in the SDK's MSYS shell. Files come from the package archives (pacman -Sw, into the SDK's
# package cache), not from the SDK's disk: the git-sdk-64 repo strips man pages, so pacman lists
# files the SDK does not have. Nothing is installed into the SDK. Copies into <portable-dir>:
#   - every file of each package and of its dependencies the portable does not have yet
#   - the man pages of all packages the portable already has (etc/package-versions.txt)
# and sets help.format=man in the portable's system gitconfig, so `git <cmd> --help` uses man.
# Man sections 3 (C and Perl library APIs, ~40 MB) and n (Tcl/Tk) and translated pages are left out, and removed
# if an earlier run put them there.
set -euo pipefail

dest=$1; shift
test -d "$dest/usr/bin" || { echo "failed not a PortableGit: $dest" >&2; exit 1; }
cache=/var/cache/pacman/pkg
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
# Man dirs to leave out: man3* (library APIs), mann (Tcl/Tk) and every dir under share/man that
# is not a section dir (man1, man5, ...), i.e. the translations (de, pt_BR, da.UTF-8, ...).
drop='/share/man/(man3[^/]*|mann|[^m/][^/]*|m[^a/][^/]*)/'

# extract <archive> <egrep>: extract the archive's files that match <egrep>, minus $drop and the
# package metadata. Prints the number of files.
extract() {
	{ bsdtar -tf "$1" | grep -E "$2" | grep -vE "$drop|/\$|^\.[A-Z]" || true; } >"$tmp"  # this bsdtar can't read -T from stdin
	test -s "$tmp" && bsdtar -xf "$1" -C "$dest" -T "$tmp"
	grep -c . "$tmp" || true
}

# Remove what earlier runs added before these rules existed.
removed=0
for d in "$dest"/usr/share/man/* "$dest"/ucrt64/share/man/*; do
	test -d "$d" && [[ "$d/" =~ $drop ]] || continue
	rm -rf "$d"; removed=$((removed + 1))
done
test "$removed" -eq 0 || printf '%7s man3, mann and translation dirs (%d)\n' removed "$removed"

# The SDK's package lists go stale and the mirror drops old versions (404 on download).
pacman -Sy >/dev/null

# Packages the portable already holds, one name per line.
have=$(cut -d' ' -f1 "$dest/etc/package-versions.txt" | sort -u)

# archive <pkg>...: print the cached archive path of each package (download what is missing).
archive() {
	test $# -gt 0 || return 0
	# -dd: no dependency checks; we only download, and a stale SDK can conflict (zlib vs zlib-devel).
	pacman -Sw -dd --noconfirm "$@" >/dev/null
	for url in $(pacman -Sp -dd --print-format %l "$@"); do echo "$cache/${url##*/}"; done
}

# The packages asked for plus their whole dependency tree, minus what the portable has.
# pactree -s reads the sync database, so it works for packages the SDK has not installed.
want=$(for p in "$@"; do pactree -slu "$p"; done | sed 's/[<>=].*//' | sort -u | comm -23 - <(echo "$have"))

for f in $(archive $want); do
	n=$(extract "$f" .)
	p=$(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^pkgname = //p')
	v=$(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^pkgver = //p')
	echo "$p $v" >>"$dest/etc/package-versions.txt"
	printf '%7s %s (%d files)\n' added "$p" "$n"
done

# Man pages of the packages that were in the portable already: only their share/man trees.
owners=$(echo "$have" | xargs pacman -Ql 2>/dev/null | grep '/share/man/.' | cut -d' ' -f1 | sort -u)
total=0
for f in $(archive $owners); do
	total=$((total + $(extract "$f" '^([^/]+|usr)/share/man/')))
done
printf '%7s man pages (%d files, %d packages)\n' added "$total" "$(echo "$owners" | grep -c .)"

git config -f "$dest/etc/gitconfig" help.format man
printf '%7s help.format=man\n' set
