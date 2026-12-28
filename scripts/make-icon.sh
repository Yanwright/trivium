#!/bin/bash
# 重画 App 图标，写到 Resources/AppIcon.icns。图标画在 Sources/RouterUI/IconView.swift 里。
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
swift build --product Trivium
SET=$(mktemp -d)/AppIcon.iconset
"$(swift build --show-bin-path)/Trivium" --icon "$SET"
iconutil -c icns "$SET" -o Resources/AppIcon.icns
rm -rf "$(dirname "$SET")"
echo "==> Resources/AppIcon.icns"
