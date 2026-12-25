#!/bin/bash
set -euo pipefail

# 在编译主机脱壳，Prism 可直接使用固件中的 /usr/bin/mihomo。
dest="$PWD/files/usr/bin/mihomo"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

gh release download --repo v62p7w24s9-pixel/mihomo-zte \
	--pattern 'mihomo-linux-arm64-*.gz' --pattern SHA256SUMS
archives=(mihomo-linux-arm64-*.gz)
[[ ${#archives[@]} == 1 && -f ${archives[0]} ]]
archive=${archives[0]}
awk -v name="$archive" '$2 == name {print $1 "  " name}' SHA256SUMS | sha256sum -c -
gzip -dc "$archive" > mihomo

# 与 mihomo-zte 发布工作流使用相同版本的 UPX。
upx=upx-5.3.1-amd64_linux
curl -fsSL --retry 3 "https://github.com/upx/upx/releases/download/v5.3.1/$upx.tar.xz" -o upx.tar.xz
echo 'a559745c9de96101f77cab4a71c396556181b748fcade73e51cc5a6268dcecad  upx.tar.xz' | sha256sum -c -
tar -xJf upx.tar.xz "$upx/upx"
echo "$archive: $(stat -c %s mihomo) bytes (UPX)"
"$upx/upx" -d mihomo
LC_ALL=C readelf -h mihomo | grep -E 'Machine: +AArch64'
echo "$archive: $(stat -c %s mihomo) bytes (ELF)"
install -Dm755 mihomo "$dest"
