#!/bin/bash
# Build Go and Rust (cargo) tools from source and copy only their executables into a PortableGit.
#
#   extras-go-cargo.sh <portable-dir> <list.md> <work-dir>
#
# <list.md> (packages.go-cargo.md) has a "## go" section whose fenced code block lists
# `go install` paths (module/path@version) and a "## cargo" section whose block lists crate names,
# one per line (the first word counts).
#
# Runs in the SDK's UCRT64 shell with the SDK's go and rust (`make go-cargo-deps`), so the tools
# are native ucrt64 programs. The toolchains stay in the SDK. Sources, module and build caches and
# build output stay in <work-dir> (out/go-cargo), so reruns are fast; only the .exe files land in
# <portable-dir>/ucrt64/bin, and their versions go to <portable-dir>/etc/go-cargo-versions.txt.
set -euo pipefail

dest=$1 list=$2 work=$3
test -d "$dest/ucrt64/bin" || { echo "failed not a PortableGit: $dest" >&2; exit 1; }
mkdir -p "$work"
versions=$dest/etc/go-cargo-versions.txt
: >"$versions"

# block <heading>: the first word of each line in the fenced block under "## <heading>".
block() {
	sed -n "/^## $1\$/,/^## /{/^\`\`\`/,/^\`\`\`/{/^\`\`\`/d;p}}" "$list" | awk 'NF { print $1 }'
}

# put <exe> <version>: copy one built program into the portable and report DLLs it can't find.
put() {
	cp -f "$1" "$dest/ucrt64/bin/"
	local name=${1##*/}
	echo "${name%.exe} $2" >>"$versions"
	printf '%7s %s %s\n' added "${name%.exe}" "$2"
	for dll in $(objdump -p "$1" | sed -n 's/^\s*DLL Name: //p'); do
		# api-ms-win-* and ext-ms-* are Windows API sets: resolved by the loader, not files.
		[[ ${dll,,} == api-ms-* || ${dll,,} == ext-ms-* ]] && continue
		test -e "$dest/ucrt64/bin/$dll" || test -e "/c/Windows/System32/$dll" ||
			printf '%7s %s needs %s\n' missing "${name%.exe}" "$dll"
	done
}

# pinned <module[/vN]/cmd/name@version> <exe>: build from a throwaway module. `go install` also asks
# about the module's newest version, and fails when the proxy cannot pack that one (miller 6.24.0).
# The pinned version is still verified against the checksum database.
pinned() {
	local pkg=${1%@*} version=${1#*@} module dir=$work/go/pinned
	[[ $version != latest && $pkg =~ ^(.*/v[0-9]+)/ ]] || return 1
	module=${BASH_REMATCH[1]}
	rm -rf "$dir" && mkdir -p "$dir" || return 1
	(cd "$dir" && go mod init pinned && go mod edit -require="$module@$version" &&
		go build -mod=mod -ldflags='-s -w' -o "$(cygpath -m "$2")" "$pkg")
}

# Go: static (no cgo), stripped, for this CPU's level (i7-8550U = x86-64-v3). GOTOOLCHAIN=local:
# never download another Go; a module that needs a newer one fails instead.
go_list=$(block go)
if test -n "$go_list" && ! command -v go >/dev/null; then
	printf '%7s go tools (no go in the SDK: make go-cargo-deps)\n' skipped
elif test -n "$go_list"; then
	export GOPATH=$work/go GOMODCACHE=$work/go/mod GOCACHE=$work/go/cache GOBIN=$work/go/bin
	export GOTOOLCHAIN=local GOAMD64=v3 CGO_ENABLED=0 GOFLAGS='-trimpath -modcacherw'
	for path in $go_list; do
		# The program is named after the last path element, skipping a /vN major-version suffix.
		name=${path%@*}
		[[ ${name##*/} =~ ^v[0-9]+$ ]] && name=${name%/*}
		name=${name##*/}
		if go install -ldflags='-s -w' "$path"; then
			put "$GOBIN/$name.exe" "$(go version -m "$GOBIN/$name.exe" | awk '$1 == "mod" { print $3; exit }')"
		elif pinned "$path" "$GOBIN/$name.exe"; then
			put "$GOBIN/$name.exe" "${path#*@}"
		else
			printf '%7s %s\n' failed "$path"
		fi
	done
fi

# Cargo: release build for this CPU, stripped, with the crates' lock files. cargo skips a crate
# that is already installed at the newest version.
cargo_list=$(block cargo)
if test -n "$cargo_list" && ! command -v cargo >/dev/null; then
	printf '%7s cargo tools (no cargo in the SDK: make go-cargo-deps)\n' skipped
elif test -n "$cargo_list"; then
	export CARGO_HOME=$work/cargo CARGO_TARGET_DIR=$work/cargo/target
	# CPU: native locally, x86-64-v3 for releases (exported by the Makefile).
	export RUSTFLAGS="-C target-cpu=${CPU:-native}" CARGO_PROFILE_RELEASE_STRIP=true
	for crate in $cargo_list; do
		cargo install --locked --quiet --root "$work/cargo" "$crate" && continue
		# A published lock file can hold a dependency that does not build here (cargo-binstall
		# 1.30.0, socket2 0.6.6): try the newest versions instead.
		printf '%7s %s\n' unlocked "$crate"
		cargo install --quiet --root "$work/cargo" "$crate" || printf '%7s %s\n' failed "$crate"
	done
	# `cargo install --list`: "crate v1.2.3:" lines, each followed by its indented programs.
	cargo install --list --root "$work/cargo" | while read -r first second; do
		case $first in
			*.exe) for c in $cargo_list; do if test "$c" = "$crate"; then put "$work/cargo/bin/$first" "$version"; fi; done ;;
			*) crate=$first version=${second%:} ;;
		esac
	done
fi
