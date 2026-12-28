#!/bin/bash
# 重画 README 里的图，写到 docs/images。界面改了以后跑一遍。图里的应用图标用这台 Mac 上装着的。
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
swift build --product Trivium
"$(swift build --show-bin-path)/Trivium" --readme-images "$(pwd)/docs/images"
