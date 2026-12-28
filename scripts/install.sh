#!/bin/bash
# 把 build/app.noindex 里打好的包装进「应用程序」。用法：scripts/install.sh [--replace]
#
# 已经装着一份时不动它，要换新版得明说 --replace：它可能正当着系统默认浏览器。
# build 里的那份会被重新编译换掉，拿它当系统默认浏览器，链接可能会断。
# 先在旁边拼好再换上去。装着的那份正开着就不换，先退出它。
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# -eq 0 || "$*" == "--replace" ]] || { echo "用法：scripts/install.sh [--replace]" >&2; exit 2; }
SOURCE="$(pwd)/build/app.noindex/Trivium.app"
[[ -d "$SOURCE" ]] || { echo "先跑 scripts/build-app.sh" >&2; exit 1; }
FOLDER=/Applications
TARGET="$FOLDER/Trivium.app"
if [[ -e "$TARGET" && "${1:-}" != "--replace" ]]; then
    echo "$TARGET 已经在了，没有动它。要换成新版：scripts/install.sh --replace" >&2
    exit 1
fi
if ps -axo comm= | grep -Fxq "$TARGET/Contents/MacOS/Trivium"; then
    echo "$TARGET 正开着，先退出它" >&2
    exit 1
fi
STAGE=$(mktemp -d "$FOLDER/.trivium.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT
ditto "$SOURCE" "$STAGE/Trivium.app"
codesign --verify --strict "$STAGE/Trivium.app"
if [[ -e "$TARGET" ]]; then
    ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$TARGET/Contents/Info.plist" 2>/dev/null || true)
    [[ "$ID" == io.github.maxiaoyancn.trivium ]] || { echo "$TARGET 不是我们的 App，不动它" >&2; exit 1; }
    mv "$TARGET" "$STAGE/old.app"
fi
mv "$STAGE/Trivium.app" "$TARGET"
echo "==> $TARGET"
