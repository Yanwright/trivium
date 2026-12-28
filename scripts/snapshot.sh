#!/bin/bash
# 把界面离屏画成图，放到 build/shots。不开窗口，不用录屏权限，不碰用户自己的规则。
# 用法：scripts/snapshot.sh [只画名字里带这个词的]。不带词时浅色和深色同时画。
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
swift build --product Trivium
APP="$(swift build --show-bin-path)/Trivium"
OUT="$(pwd)/build/shots"
mkdir -p "$OUT"
if [[ $# -gt 0 ]]; then exec "$APP" --snapshot "$OUT" --only "$1"; fi
"$APP" --snapshot "$OUT" --only light & A=$!
"$APP" --snapshot "$OUT" --only dark & B=$!
wait $A; wait $B
