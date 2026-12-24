#!/bin/bash
# Add packages to a PortableGit that build-extra's release.sh leaves out, plus the man pages it
# strips (make-file-list.sh drops every path with /man/ in it).
#
#   extras.sh <portable-dir> [--list <file.md>] <package>...
#
# --list reads tool names from the fenced code blocks of a Markdown file (packages.md).
# A name resolves to the native ucrt64 package (mingw-w64-ucrt-x86_64-<name>) when there is one,
# else to the msys package <name>; names pacman doesn't know are reported and skipped.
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
# Next to the portable, not in /tmp: the SDK maps /tmp to %TEMP%, which can be unset (then
# /tmp is C:\Windows, not writable).
tmp=$(mktemp -p "${dest%/*}"); trap 'rm -f "$tmp"' EXIT
# Man dirs to leave out: man3* (library APIs), mann (Tcl/Tk) and every dir under share/man that
# is not a section dir (man1, man5, ...), i.e. the translations (de, pt_BR, da.UTF-8, ...).
drop='/share/man/(man3[^/]*|mann|[^m/][^/]*|m[^a/][^/]*)/'
# Files only needed to build software (there is no compiler in the PortableGit) and translations
# (English only): static libs, headers, pkg-config/cmake files, Python's test suite, locale, docs.
devdrop='^[^/]+/(include|lib/pkgconfig|lib/cmake|share/(locale|doc|info|gtk-doc))/|\.a$|/lib/python3\.[0-9]+/test/'
drop="$drop|$devdrop"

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
n=$(cd "$dest" && find ucrt64 usr -type f 2>/dev/null | { grep -E "$devdrop" || true; } | tee "$tmp" | wc -l)
test "$n" -eq 0 || { (cd "$dest" && tr '\n' '\0' <"$tmp" | xargs -0 rm -f); printf '%7s build-only files (%d: static libs, headers, locale, docs, python tests)\n' removed "$n"; }

# The SDK's package lists go stale and the mirror drops old versions (404 on download).
pacman -Sy >/dev/null

# --list <file.md>: add the names in its fenced code blocks, resolved to package names.
if test "${1:-}" = --list; then
	list_file=$2; shift 2
	for name in $(sed -n '/^```/,/^```/{/^```/d;p}' "$list_file"); do
		if pacman -Si "mingw-w64-ucrt-x86_64-$name" >/dev/null 2>&1; then
			set -- "$@" "mingw-w64-ucrt-x86_64-$name"
		elif pacman -Si "$name" >/dev/null 2>&1; then
			set -- "$@" "$name"
		else
			printf '%7s %s (not in pacman)\n' skipped "$name"
		fi
	done
fi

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
# Dependencies can name a provision (sh, perl=5.x) instead of a package: resolve them to the real
# package names first, or a provider the portable already has (bash for sh) is added again.
tree=$(for p in "$@"; do pactree -slu "$p"; done | sed 's/[<>=].*//' | sort -u)
tree=$(pacman -Sp -dd --print-format %n $tree | sort -u)
want=$(comm -23 <(echo "$tree") <(echo "$have"))

# GNU parallel must not come back as a dependency. Tcl/Tk are only for windows (sqlite's analyzer
# and Python's tkinter pull them in, both pruned by prune.ps1): leave them out.
if grep -qE '^(mingw-w64-ucrt-x86_64-)?parallel$' <<< "$want"; then echo 'failed parallel is in the dependency closure' >&2; exit 1; fi
# No Perl either (packages.perl.md): groff and man-db list it, but render without it.
want=$(grep -vE '^(mingw-w64-ucrt-x86_64-)?(tcl|tk|perl(-.*)?)$' <<< "$want" || true)

for f in $(archive $want); do
	n=$(extract "$f" .)
	p=$(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^pkgname = //p')
	v=$(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^pkgver = //p')
	echo "$p $v" >>"$dest/etc/package-versions.txt"
	printf '%7s %s (%d files)\n' added "$p" "$n"
done

# Dependencies the portable already has, but older or only in part: a new tool may need their
# DLLs under a new name (libgit2 wants OpenSSL 4's libcrypto-4-x64.dll, the portable has -3;
# rsync wants msys-crypto-4.dll, groff msys-stdc++-6.dll), and release.sh takes only part of
# some packages (util-linux without col, which man needs). So from each of them, add the files
# the portable lacks (minus $drop). Files that are there are never replaced, and no X.exe is
# added next to a script X (Cygwin would run the .exe instead of the script).
for f in $(archive $(comm -12 <(echo "$tree") <(echo "$have"))); do
	{ bsdtar -tf "$f" | grep -vE "$drop|/\$|^\.[A-Z]" || true; } | while read -r x; do
		test -e "$dest/$x" && continue
		[[ $x == *.exe ]] && test -e "$dest/${x%.exe}" && continue
		echo "$x"
	done >"$tmp"
	test -s "$tmp" || continue
	bsdtar -xf "$f" -C "$dest" -T "$tmp"
	p="$(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^pkgname = //p') $(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^pkgver = //p')"
	printf '%7s %s (%d missing files: %s)\n' added "$p" "$(grep -c . "$tmp")" "$(grep -E '/bin/[^/]+$' "$tmp" | sed 's,.*/,,' | head -5 | tr '\n' ' ')"
done

# Every program and DLL in ucrt64/bin and usr/bin must find its DLLs in its own folder or in
# System32 (api-ms-* and ext-ms-* are API sets, not files). Reports only; `make check-build` fails.
for x in "$dest"/ucrt64/bin/*.exe "$dest"/ucrt64/bin/*.dll "$dest"/usr/bin/*.exe "$dest"/usr/bin/*.dll; do
	for d in $(/ucrt64/bin/objdump -p "$x" 2>/dev/null | sed -n 's/^\s*DLL Name: //p'); do
		[[ ${d,,} == api-ms-* || ${d,,} == ext-ms-* ]] && continue
		if ! test -e "${x%/*}/$d" && ! test -e "/c/Windows/System32/$d"; then
			printf '%7s %s needs %s\n' missing "${x#"$dest"/}" "$d"
		fi
	done
done | sort -u

# Man pages of the packages that were in the portable already: only their share/man trees.
# pacman -Ql fails for packages the SDK hasn't installed (exit 123 from xargs): skip those.
owners=$(echo "$have" | { xargs pacman -Ql 2>/dev/null || true; } | grep '/share/man/.' | cut -d' ' -f1 | sort -u)
total=0
for f in $(archive $owners); do
	total=$((total + $(extract "$f" '^([^/]+|usr)/share/man/')))
done
printf '%7s man pages (%d files, %d packages)\n' added "$total" "$(echo "$owners" | grep -c .)"

git config -f "$dest/etc/gitconfig" help.format man
printf '%7s help.format=man\n' set
