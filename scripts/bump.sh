#!/usr/bin/env bash
# Move the mimalloc patch to a newer Git for Windows release tag (run by `make bump`, in the SDK).
#
#   bump.sh <patches-dir> [<tag>]
#
# <patches-dir> holds one patches/mimalloc.<tag>.patch; its <tag> is the git that gets built.
# Without <tag>, the newest v*.windows.* release tag (no -rc). The patch is applied 3-way in a
# worktree at the new tag, written out as mimalloc.<new-tag>.patch, and the old one is removed.
# On conflicts the worktree stays for fixing by hand; the script prints the steps.
# Exit 0: bumped or already current (the patch file name says which); 20: conflicts, with a
# last line `conflict <tag>` (.github/workflows/bump.yml reads it); anything else: an error.
set -eu

dir=$1 want=${2:-}
src=/usr/src/git
wt=/usr/src/git-bump
url=https://github.com/git-for-windows/git

old=$(ls "$dir"/mimalloc.v*.patch)
oldtag=${old##*/mimalloc.}
oldtag=${oldtag%.patch}

git -C "$src" fetch -q --tags "$url"
tag=${want:-$(git -C "$src" tag -l 'v*.windows.*' --sort=-v:refname | grep -v -- '-rc' | head -1)}
if [ "$tag" = "$oldtag" ]; then
	printf '%7s %s\n' current "$tag"
	exit 0
fi

git -C "$src" worktree remove -f "$wt" 2>/dev/null || rm -rf "$wt"
git -C "$src" worktree prune
git -C "$src" worktree add -q -f --detach "$wt" "$tag"

new=$dir/mimalloc.$tag.patch
if ! git -C "$wt" apply -3 --index --whitespace=nowarn "$old"; then
	cat >&2 <<-EOF
	conflicts carrying $oldtag's patch to $tag, in $wt. Fix them, then:
	  git -C $wt add -A
	  git -C $wt diff --cached --binary $tag > $new
	  rm $old
	EOF
	printf '%7s %s\n' conflict "$tag"
	exit 20
fi
git -C "$wt" diff --cached --binary "$tag" > "$new.tmp"

# The other patches keep their names; each is refreshed on its own, on a clean tree.
for p in "$dir"/*.patch; do
	case $p in */mimalloc.*) continue ;; esac
	git -C "$wt" reset -q --hard
	if ! git -C "$wt" apply -3 --index --whitespace=nowarn "$p"; then
		rm "$new.tmp"
		cat >&2 <<-EOF
		conflicts carrying ${p##*/} to $tag, in $wt. Fix them, then:
		  git -C $wt add -A
		  git -C $wt diff --cached --binary $tag > $p
		and run the bump again.
		EOF
		printf '%7s %s\n' conflict "$tag"
		exit 20
	fi
	git -C "$wt" diff --cached --binary "$tag" > "$p"
done
mv "$new.tmp" "$new"
rm "$old"
git -C "$src" worktree remove -f "$wt"
printf '%7s %s\n' bumped "$oldtag -> $tag"
