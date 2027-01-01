#!/bin/bash
set -euo pipefail

# 从上游源码直接构建静态 Linux ARM64 mihomo-zte，供 Prism 直接使用 /usr/bin/mihomo。
dest="$PWD/files/usr/bin/mihomo"
repo="${MIHOMO_REPO:-https://github.com/v62p7w24s9-pixel/mihomo-zte.git}"
ref="${MIHOMO_REF:-}"
go_bin="${GO:-go}"

if ! command -v "$go_bin" >/dev/null 2>&1; then
	echo "ERROR: Go compiler not found: $go_bin" >&2
	exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
src="$work/mihomo-zte"

echo "Cloning mihomo-zte from $repo..."
if [[ -n "$ref" ]]; then
	git clone --depth=1 --branch "$ref" "$repo" "$src"
	git -C "$src" fetch --tags --depth=1 origin || true
else
	git clone --depth=1 "$repo" "$src"
	git -C "$src" fetch --tags --depth=1 origin || true
fi

cd "$src"
build_time="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
exact_tag="$(git describe --tags --exact-match 2>/dev/null || true)"
if [[ -n "$exact_tag" ]]; then
	version="$exact_tag"
else
	base_tag="$(git describe --tags --abbrev=0 2>/dev/null || echo 'v1.19.34')"
	short_sha="$(git rev-parse --short HEAD)"
	if [[ "$base_tag" == *zxsec* ]]; then
		version="${base_tag}-g${short_sha}"
	else
		version="${base_tag}-zxsec-${short_sha}"
	fi
fi

echo "Building mihomo-zte version=${version} build_time=${build_time} with $("$go_bin" version)"
CGO_ENABLED=0 GOOS=linux GOARCH=arm64 "$go_bin" build \
	-trimpath \
	-tags "with_gvisor" \
	-ldflags "-checklinkname=0 -s -w -buildid= -X 'github.com/metacubex/mihomo/constant.Version=${version}' -X 'github.com/metacubex/mihomo/constant.BuildTime=${build_time}'" \
	-o "$work/mihomo" \
	.

LC_ALL=C readelf -h "$work/mihomo" | grep -E 'Machine: +AArch64'
if ! grep -aFq "$version" "$work/mihomo"; then
	echo "ERROR: version string '${version}' not found in compiled binary" >&2
	exit 1
fi
echo "mihomo-zte ($version): $(stat -c %s "$work/mihomo") bytes (ELF)"
install -Dm755 "$work/mihomo" "$dest"
