#!/bin/bash
# 编译并拼成 build/app.noindex/Trivium.app，用临时签名（ad-hoc），不用任何证书和私钥。
#
# 它可能正当着系统默认浏览器：先在旁边拼好，最后一步才换上去，中间不会有「默认浏览器不见了」的空当。
# 放在 .noindex 目录里，Spotlight 不收录。签名的「指定要求」只认 Bundle ID。
# TRIVIUM_UNIVERSAL=1 时编通用二进制（Apple 芯片 + Intel）。
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
APP_NAME=Trivium
OUT="$(pwd)/build/app.noindex"
STAGE="$(pwd)/build/stage.noindex"
APP="$STAGE/$APP_NAME.app"
VERSION=$(tr -d '[:space:]' < VERSION)
BUILD_NUMBER=$(git rev-list --count HEAD 2>/dev/null || echo 1)
ARCH_FLAGS=()
if [[ "${TRIVIUM_UNIVERSAL:-0}" == "1" ]]; then ARCH_FLAGS=(--arch arm64 --arch x86_64); fi

echo "==> 编译（release）"
swift build -c release --product "$APP_NAME" "${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}"
BIN_DIR=$(swift build -c release "${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}" --show-bin-path)

echo "==> 拼装"
rm -rf "$STAGE"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$OUT"
cp "$BIN_DIR/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"
# 去掉调试符号：里面记着源码在本机的完整路径。要在签名之前做。
strip -S -no_code_signature_warning "$APP/Contents/MacOS/$APP_NAME"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD_NUMBER/" Resources/Info.plist > "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
plutil -lint "$APP/Contents/Info.plist" >/dev/null
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist")
codesign --force --options runtime --timestamp=none --sign - --requirements "=designated => identifier \"$BUNDLE_ID\"" "$APP"
codesign --verify --strict "$APP"

echo "==> 换上去"
if [[ -d "$OUT/$APP_NAME.app" ]]; then mv "$OUT/$APP_NAME.app" "$STAGE/old.app"; fi
mv "$APP" "$OUT/$APP_NAME.app"
rm -rf "$STAGE"
echo "==> 完成：$OUT/$APP_NAME.app（版本 ${VERSION}，构建号 ${BUILD_NUMBER}）"
