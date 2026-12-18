#!/usr/bin/env bash
# A stable release and the two scheduled candidates go to CurseForge.
set -euo pipefail
tag=${1:?Missing release tag}
requested=${2:-false}
if [[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ || $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+-beta\.[89]$ ||
      ( "$requested" == true && $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+-beta\.[1-9][0-9]+$ ) ]]; then
    echo true
else
    echo false
fi
