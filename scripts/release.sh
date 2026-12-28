#!/bin/bash
# 发版，分两步，中间可以停下来核对：
#   scripts/release.sh             跑测试，编通用包（Apple 芯片 + Intel），检查，打成 build/release/Trivium-<版本>.zip。不对外
#   scripts/release.sh --publish   推送当前提交，把上一步打好的 zip 发成 GitHub Release，标签 v<版本>
#
# 版本号在 VERSION，发版说明写在 docs/release-notes/v<版本>.md。临时签名，不用证书和私钥。
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# -eq 0 || "$*" == "--publish" ]] || { echo "用法：scripts/release.sh [--publish]" >&2; exit 2; }
fail() { echo "✗ $*" >&2; exit 1; }

VERSION=$(tr -d '[:space:]' < VERSION)
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "VERSION 不是 1.2.3 这样的版本号"
TAG="v$VERSION"
APP="build/app.noindex/Trivium.app"
ZIP="build/release/Trivium-$VERSION.zip"
NOTES="docs/release-notes/$TAG.md"
FIRST_OPEN="先看这里 Read Me First.txt" # 压缩包里那份放行说明，内容在 docs/first-open.txt，和 README 的安装步骤要一致
COMMIT=$(git rev-parse HEAD)
[[ -z "$(git status --porcelain)" ]] || fail "有没提交的改动，先提交"
[[ -f "$NOTES" ]] || fail "没有发版说明 $NOTES"
[[ -z "$(git ls-remote --tags origin "refs/tags/$TAG")" ]] || fail "$TAG 已经发过，先改 VERSION"

# 检查一个包：版本、两种芯片、签名，还有没有带上本机路径。
check_app() {
    local info="$1/Contents/Info.plist" binary="$1/Contents/MacOS/Trivium" archs requirement
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$info")" == "$VERSION" ]] || fail "包里的版本不是 $VERSION"
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$info")" == "$(git rev-list --count HEAD)" ]] || fail "包不是当前提交编的"
    archs=$(lipo -archs "$binary")
    [[ "$archs" == *arm64* && "$archs" == *x86_64* ]] || fail "不是通用包：$archs"
    codesign --verify --strict "$1" || fail "签名不对"
    requirement=$(codesign -d -r- "$1" 2>/dev/null)
    [[ "$requirement" == *'identifier "io.github.maxiaoyancn.trivium"'* ]] || fail "签名没有只认 Bundle ID"
    if grep -rqa "/Users/" "$1"; then fail "包里带着本机路径"; fi
    echo "✓ ${1}：版本 ${VERSION}，${archs}，签名有效，没有本机路径"
}

# 解压出来再查一遍，查的就是别人会拿到的那份。
check_zip() {
    local out=build/release/unpacked.noindex
    rm -rf "$out"
    mkdir -p "$out/finder" "$out/unzip"
    ditto -x -k "$ZIP" "$out/finder"
    unzip -q "$ZIP" -d "$out/unzip"
    diff -r "$out/finder" "$out/unzip" || fail "访达和命令行 unzip 解出来的不一样"
    [[ "$(ls -A "$out/unzip" | wc -l | tr -d ' ')" == 2 ]] || fail "zip 里不止应用和说明"
    cmp "$out/unzip/$FIRST_OPEN" docs/first-open.txt || fail "zip 里的放行说明不对"
    check_app "$out/unzip/Trivium.app"
    rm -rf "$out"
}

if [[ "${1:-}" == "--publish" ]]; then
    [[ -f "$ZIP" && "$(cat "$ZIP.commit" 2>/dev/null)" == "$COMMIT" ]] || fail "先跑 scripts/release.sh，给当前提交打包"
    shasum -a 256 -c "$ZIP.sha256" >/dev/null || fail "zip 打好以后被改过"
    check_zip
    git push origin HEAD:main
    gh release create "$TAG" "$ZIP" --title "Trivium $VERSION" --notes-file "$NOTES" --target "$COMMIT"
    exit 0
fi

scripts/check.sh
TRIVIUM_UNIVERSAL=1 scripts/build-app.sh
check_app "$APP"
python3 scripts/link-check.py
mkdir -p build/release
rm -f "build/release/Trivium-$VERSION.zip"
# 不用 ditto：它会带上 __MACOSX，中文文件名也不标 UTF-8，有的解压软件可能显示成乱码。
python3 - "$ZIP" "$APP" docs/first-open.txt "$FIRST_OPEN" <<'PY'
import os, sys, zipfile
target, app, note, name = sys.argv[1:]
with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for folder, folders, files in os.walk(app):
        folders.sort()
        for path in [folder] + [os.path.join(folder, f) for f in sorted(files)]:
            z.write(path, os.path.relpath(path, os.path.dirname(app)))
    z.write(note, name)
PY
check_zip
shasum -a 256 "$ZIP" | tee "$ZIP.sha256"
echo "$COMMIT" > "$ZIP.commit"
echo "==> 打好了：${ZIP}，$(($(stat -f %z "$ZIP") / 1024)) KB。核对没问题再跑 scripts/release.sh --publish"
