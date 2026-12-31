#!/bin/bash
# SPDX-License-Identifier: MIT
set -euo pipefail

cp -r "$GITHUB_WORKSPACE/.github/packages/concord" package/
cp -r nikki-source/{luci-app-nikki,nikki} package/
cd package
init=nikki/files/nikki.init
rpc=luci-app-nikki/root/usr/share/rpcd/ucode/luci.nikki

sed -i 's/+mihomo$/+concord/; s/with Mihomo/with Concord/' nikki/Makefile
sed -i 's|/usr/bin/mihomo|/usr/bin/concord|;
    s|$PROG -d "$RUN_DIR" -t|$PROG -t -c "$RUN_PROFILE_PATH"|;
    s|$PROG -d $RUN_DIR >>|exec $PROG run -d $RUN_DIR >>|' "$init"
sed -i 's/mihomo -v .* -f 3/concord --version/' "$rpc"
sed -i 's/Mihomo/Concord/g' luci-app-nikki/htdocs/luci-static/resources/view/nikki/app.js \
    luci-app-nikki/po/zh_Hans/nikki.po

# Stop if the upstream service changes its command lines.
grep -Fq '+concord' nikki/Makefile
grep -Fq 'PROG="/usr/bin/concord"' "$init"
grep -Fq '$PROG -t -c "$RUN_PROFILE_PATH"' "$init"
grep -Fq 'exec $PROG run -d $RUN_DIR' "$init"
grep -Fq "popen('concord --version')" "$rpc"
sh -n "$init"
