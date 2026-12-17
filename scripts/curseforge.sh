#!/usr/bin/env bash
# Upload the already published GitHub release asset under its exact Forever version.
set -euo pipefail
tag=${1:?Usage: curseforge.sh TAG ZIP}
archive=${2:?Missing release ZIP}
name=$(basename "$archive")
project=${CURSEFORGE_PROJECT_ID:?Set the CurseForge project ID repository variable}
: "${CF_API_TOKEN:?Set the CF_API_TOKEN repository secret}"
: "${GITHUB_REPOSITORY:?Missing GitHub repository}"
[[ $project =~ ^[1-9][0-9]*$ && "$name" == "PocketArchivist-${tag#v}.zip" && -f "$archive" ]]
api=https://wow.curseforge.com/api
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT

asset=$(gh api "repos/$GITHUB_REPOSITORY/releases/tags/$tag" |
    jq -ce --arg name "$name" '.assets[] | select(.name == $name)')
asset_api="repos/$GITHUB_REPOSITORY/releases/assets/$(jq -er '.id' <<< "$asset")"
label=$(jq -r '.label // ""' <<< "$asset")
case "$label" in
    *"CurseForge file "[0-9]*) echo "This release already has a CurseForge file."; exit 0 ;;
    *"CurseForge upload pending"*) echo "An earlier upload has an unconfirmed result. See the release recovery instructions."; exit 1 ;;
esac

interface=$(sed -n 's/^## Interface: \([0-9]*\)$/\1/p' PocketArchivist/PocketArchivist.toc)
[[ $interface =~ ^[1-9][0-9]+$ ]]
patch="$((interface / 10000)).$((interface / 100 % 100)).$((interface % 100))"
curl --silent --show-error --fail --retry 2 --header "X-Api-Token: $CF_API_TOKEN" \
    "$api/game/wow/versions" --output "$temp/versions.json"
version=$(jq -er --arg patch "$patch" \
    '[.[] | select(.gameVersionTypeID == 88568 and .name == $patch) | .id] |
      if length == 1 then first else error("No unique CurseForge Forever version for " + $patch) end' "$temp/versions.json")
release_type=release
case "$tag" in *-alpha.*) release_type=alpha ;; *-beta.*) release_type=beta ;; esac
sed '/^## Pocket Archivist /,$d' CHANGELOG.md > "$temp/edition.md"
jq -n --arg title "$(sed -n '1s/^# Pocket Archivist /v/p' CHANGELOG.md)" --arg type "$release_type" \
    --argjson version "$version" --rawfile notes "$temp/edition.md" \
    '{displayName:$title, releaseType:$type, gameVersions:[$version],
      changelogType:"markdown", changelog:$notes,
      relations:{projects:[{slug:"questiedb",type:"requiredDependency"}]}}' > "$temp/metadata.json"

set_label() { gh api --method PATCH "$asset_api" -f "label=$1" --silent; }
# Record the attempt before POST. A lost response can otherwise duplicate a real upload on rerun.
set_label "$name · CurseForge upload pending"
code=$(curl --silent --show-error --write-out '%{http_code}' --output "$temp/response.json" \
    --header "X-Api-Token: $CF_API_TOKEN" -F "metadata=<$temp/metadata.json" \
    -F "file=@$archive;type=application/zip" "$api/projects/$project/upload-file")
if [[ $code == 4?? ]]; then
    set_label "$label"
    echo "CurseForge rejected the upload (HTTP $code). Check the project, token and file settings."
    exit 1
fi
if [[ $code != 2?? ]]; then
    echo "CurseForge returned HTTP $code. Check the project Files page before retrying."
    exit 1
fi
file_id=$(jq -er '.id | numbers | select(. > 0)' "$temp/response.json")
set_label "$name · CurseForge file $file_id"
echo "CurseForge accepted file $file_id for WoW Forever $patch."
