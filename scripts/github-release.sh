#!/usr/bin/env bash
# Publish a tested archive against its original commit.
set -euo pipefail
tag=${1:?Missing release tag}
target=${2:?Missing source commit}
archive=${3:?Missing release ZIP}
changelog=${4:-CHANGELOG.md}
name=$(basename "$archive")
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta)\.[0-9]+)?$ ]]
[[ $target =~ ^[0-9a-f]{40}$ && "$name" == "PocketArchivist-${tag#v}.zip" && -f "$archive" ]]
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT

# Historical releases can be found below the first heading.
awk -v version="${tag#v}" '
    /^##? Pocket Archivist / {
        if (found) exit
        heading = $0
        sub(/^##? Pocket Archivist /, "", heading)
        if (index(heading, version " — ") == 1) {
            found = 1
            print "# Pocket Archivist " heading
        }
        next
    }
    found { print }
    END { if (!found) exit 1 }
' "$changelog" > "$temp/notes.md"
title=$(sed -n '1s/^# Pocket Archivist /v/p' "$temp/notes.md")

sed -i '1,2d' "$temp/notes.md"
grep -q '[^[:space:]]' "$temp/notes.md"

if gh api "repos/$GITHUB_REPOSITORY/git/ref/tags/$tag" >/dev/null 2>&1; then
    existing=$(gh api "repos/$GITHUB_REPOSITORY/commits/$tag" --jq .sha)
    [[ "$existing" == "$target" ]] || { echo "$tag already points to a different commit."; exit 1; }
else
    gh api "repos/$GITHUB_REPOSITORY/git/refs" -f ref="refs/tags/$tag" -f sha="$target" --silent
fi

if gh release view "$tag" --json assets > "$temp/release.json" 2>/dev/null; then
    if jq -e --arg name "$name" 'any(.assets[]; .name == $name)' "$temp/release.json" >/dev/null; then
        gh release download "$tag" --pattern "$name" --dir "$temp"
        cmp "$archive" "$temp/$name"
    else
        gh release upload "$tag" "$archive"
    fi
else
    flags=()
    if [[ "$tag" == *-* ]]; then flags+=(--prerelease); fi
    gh release create "$tag" "$archive" --verify-tag --title "$title" --notes-file "$temp/notes.md" "${flags[@]}"
fi
