#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

run_id="${1:?Usage: publish-bcm-release.sh RUN_ID}"
repo="${GITHUB_REPOSITORY:?}"
[[ "$repo" == zhoufla/OpenWRT-CI && "$run_id" =~ ^[0-9]+$ ]]
run=$(gh api "repos/$repo/actions/runs/$run_id")
jq -e --argjson id "$run_id" '
  .id == $id and .repository.id == 1496476757 and
  .head_repository.id == 1496476757 and .workflow_id == 475864482 and
  .head_branch == "main" and .event == "workflow_dispatch" and
  (.head_sha | test("^[0-9a-f]{40}$"))
' <<<"$run" >/dev/null
if [[ "$run_id" != "$GITHUB_RUN_ID" ]]; then
  jq -e '.status == "completed" and .conclusion == "success"' <<<"$run" >/dev/null
fi
ci_sha=$(jq -r .head_sha <<<"$run")

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
gh run download "$run_id" --repo "$repo" --name "BCM-HG5382A3-$run_id" --dir "$work/output"
cd "$work/output"

# Only publish the exact six files produced by a full HG5382A3 build.
# Validate hashes without trusting arbitrary paths in the checksum manifest.
python3 - <<'PY'
from pathlib import Path
import hashlib, re
paths = list(Path('.').iterdir())
assert len(paths) == 6 and all(p.is_file() and not p.is_symlink() for p in paths), "Unexpected artifact contents"
names = {p.name for p in paths}
assert {"HG5382A3.config", "sources.txt", "sha256sums"} <= names
images = {p.name for p in paths if re.fullmatch(r"[A-Za-z0-9._+-]+-fiberhome_hg5382a3-(initramfs-recovery|squashfs-sysupgrade)\.itb", p.name)}
assert len(images) == 2 and sum(n.endswith("-initramfs-recovery.itb") for n in images) == 1
manifest, = [p for p in paths if re.fullmatch(r"[A-Za-z0-9._+-]+-fiberhome_hg5382a3\.manifest", p.name)]
expected = {}
for line in Path('sha256sums').read_text().splitlines():
    m = re.fullmatch(r"([0-9a-f]{64}) [ *]([A-Za-z0-9._+-]+\.itb)", line)
    assert m and m[2] in images and m[2] not in expected, "Invalid checksum entry"
    expected[m[2]] = m[1]
assert expected.keys() == images
for name, digest in expected.items():
    with open(name, 'rb') as f:
        assert hashlib.file_digest(f, 'sha256').hexdigest() == digest, f"Checksum mismatch: {name}"
assert 'CONFIG_TARGET_PROFILE="DEVICE_fiberhome_hg5382a3"' in Path('HG5382A3.config').read_text().splitlines()
packages = {line.split(" - ", 1)[0] for line in manifest.read_text().splitlines()}
assert {"bcm685xx-fault-logd", "concord", "nikki", "luci-app-nikki", "luci-app-bcm6856-pon", "luci-app-bcm6856-rnr"} <= packages
print("HG5382A3 package and image checksum validation passed")
PY

source_sha=$(awk '$2 == "." && $3 == "https://github.com/zhoufla/bcm685xx-immortalwrt.git" {print $1}' sources.txt)
feed_sha=$(awk '$2 == "feeds/bcm685xx" && $3 == "https://github.com/crysister/bcm685xx-packages.git" {print $1}' sources.txt)
[[ "$source_sha" =~ ^[0-9a-f]{40}$ && "$feed_sha" =~ ^[0-9a-f]{40}$ ]]
tag="BCM-HG5382A3-${source_sha:0:7}-${feed_sha:0:7}-run$run_id"

# Do not overwrite an existing release, including an incomplete draft.
if gh release view "$tag" --repo "$repo" >/dev/null 2>&1; then
  echo "Release $tag already exists; no assets overwritten."
  exit 1
fi

cat > "$work/notes.md" <<EOF
适用机型：烽火 HG5382A3（BCM68560，fiberhome_hg5382a3）。

- 源码：[zhoufla/bcm685xx-immortalwrt@$source_sha](https://github.com/zhoufla/bcm685xx-immortalwrt/tree/$source_sha)
- 博通软件源：[crysister/bcm685xx-packages@$feed_sha](https://github.com/crysister/bcm685xx-packages/tree/$feed_sha)
- 原始构建 CI：[OpenWRT-CI@$ci_sha](https://github.com/$repo/tree/$ci_sha)
- [原始 Actions 构建](https://github.com/$repo/actions/runs/$run_id)

包含 recovery/sysupgrade ITB、SHA256 校验、实际 manifest、配置和源码记录。
已通过构建与镜像校验，未代表实机验证。请核对机型及 UBI 分区布局，不要跨机型刷入。
首次安装/迁移请参照上游文档，先备份原厂全量分区。
EOF

# Use the current default branch for the release tag: GITHUB_TOKEN cannot
# create a tag at older CI commits with different workflow files. Provenance
# of the original build is kept in the release notes and sources.txt.
# Draft first so incomplete uploads are not visible to downloaders.
gh release create "$tag" --repo "$repo" --target main \
  --title "BCM HG5382A3 ${source_sha:0:7} / ${feed_sha:0:7}" \
  --notes-file "$work/notes.md" --draft --latest=false -- ./*
gh release edit "$tag" --repo "$repo" --draft=false --latest=false
gh release view "$tag" --repo "$repo" --json url,isDraft,assets
