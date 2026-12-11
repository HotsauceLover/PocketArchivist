#!/usr/bin/env bash
# Exercise the real release script with local stand-ins for the two HTTP services.
set -euo pipefail
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
export PA_TEST_STATE="$temp"
mkdir -p "$temp/bin"
cat > "$temp/bin/gh" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
if [[ "$*" == *"--method PATCH"* ]]; then
    for arg in "$@"; do
        if [[ "$arg" == label=* ]]; then echo "${arg#label=}" > "$PA_TEST_STATE/label"; exit 0; fi
    done
    exit 1
fi
jq -n --arg label "$(cat "$PA_TEST_STATE/label")" --arg name "$PA_TEST_NAME" \
    '{assets:[{name:$name,id:42,label:$label}]}'
MOCK
cat > "$temp/bin/curl" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
while [[ $# -gt 0 ]]; do
    case "$1" in
        --output) outfile=$2; shift ;;
        -F) case "$2" in
                metadata=*) cp "${2#metadata=<}" "$PA_TEST_STATE/metadata" ;;
                file=*) file=${2#file=@}; cmp "${file%;*}" "$PA_TEST_STATE/$PA_TEST_NAME" ;;
            esac; shift ;;
        https://*) url=$1 ;;
    esac
    shift
done
case "$url" in
    */game/wow/versions) printf '%s' "$PA_TEST_VERSIONS" > "$outfile" ;;
    */projects/765/upload-file)
        echo attempt >> "$PA_TEST_STATE/posts"
        echo '{"id":321}' > "$outfile"
        printf '%s' "${PA_TEST_HTTP:-200}" ;;
    *) exit 2 ;;
esac
MOCK
chmod +x "$temp/bin/gh" "$temp/bin/curl"
export PATH="$temp/bin:$PATH" GITHUB_REPOSITORY=test/PocketArchivist CF_API_TOKEN=dummy CURSEFORGE_PROJECT_ID=765
archive=$(python3 scripts/build.py --out "$temp")
unzip -p "$archive" PocketArchivist/LICENSE | cmp - LICENSE
export PA_TEST_NAME
PA_TEST_NAME=$(basename "$archive")
version=${PA_TEST_NAME#PocketArchivist-}
tag=v${version%.zip}
interface=$(sed -n 's/^## Interface: //p' PocketArchivist/PocketArchivist.toc)
patch="$((interface / 10000)).$((interface / 100 % 100)).$((interface % 100))"
export PA_TEST_VERSIONS
PA_TEST_VERSIONS=$(jq -cn --arg patch "$patch" '[{id:99, name:$patch, gameVersionTypeID:517}, {id:101, name:$patch, gameVersionTypeID:88568}]')
touch "$temp/label"
publish() { bash scripts/curseforge.sh "$tag" "$archive"; }
publish
grep -q 'CurseForge file 321$' "$temp/label"
jq -e '.gameVersions == [101] and .relations.projects == [{slug:"questiedb",type:"requiredDependency"}]' "$temp/metadata" >/dev/null
publish
[[ $(wc -l < "$temp/posts") == 1 ]]
: > "$temp/label"
if PA_TEST_VERSIONS='[]' publish; then exit 1; fi
[[ ! -s "$temp/label" && $(wc -l < "$temp/posts") == 1 ]]
if PA_TEST_HTTP=403 publish; then exit 1; fi
[[ $(tr -d '\n' < "$temp/label") == "" ]]
if PA_TEST_HTTP=504 publish; then exit 1; fi
grep -q 'upload pending' "$temp/label"
if publish; then exit 1; fi
[[ $(wc -l < "$temp/posts") == 3 ]]
if python3 scripts/build.py --tag v-invalid --out "$temp" >/dev/null 2>&1; then exit 1; fi
echo "Packaging, Forever selection, dependency and upload retries passed."
