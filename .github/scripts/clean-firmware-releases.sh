#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# One latest public release for each of the four ZWRT groups, two BCM releases.
set -euo pipefail
repo="${GITHUB_REPOSITORY:?}"
[[ "$repo" == zhoufla/OpenWRT-CI ]]
releases=$(gh api --paginate "repos/$repo/releases?per_page=100" | jq -s 'add // []')
# Only known firmware tag families and completed public releases; leave all
# other releases, drafts, prereleases and unrelated tags untouched.
plan=$(jq -r '
  map(select(.draft == false and .prerelease == false and .published_at != null)) as $r
  | (["ZX279133-WIFI","ZX279133-NOWIFI","ZX279132-WIFI","ZX279132-NOWIFI"][] as $g
     | $r | map(select(.tag_name | startswith("ZWRT-" + $g + "-")))
     | sort_by(.published_at) | reverse | .[1:][] | .tag_name),
    ($r | map(select(.tag_name | test("^BCM-HG5382A3-[0-9a-f]{7}-[0-9a-f]{7}-run[0-9]+$")))
     | sort_by(.published_at) | reverse | .[2:][] | .tag_name)
' <<<"$releases")
while IFS= read -r tag; do
  [[ -n "$tag" ]] || continue
  printf 'Old release: %s\n' "$tag"
  if [[ "${DRY_RUN:-0}" != 1 ]]; then
    gh release delete "$tag" --repo "$repo" --cleanup-tag --yes
  fi
done <<<"$plan"
