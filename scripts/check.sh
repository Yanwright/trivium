#!/bin/bash
# 编译一遍，然后同时跑：单元测试、界面自检。约一分钟内。用法：scripts/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
swift build --build-tests
BIN=$(swift build --show-bin-path)
mkdir -p build
swift test --skip-build > build/test.log 2>&1 & TESTS=$!
"$BIN/Trivium" --self-check > build/self-check.log 2>&1 & UI=$!
STATUS=0
wait $TESTS || STATUS=1
wait $UI || STATUS=1
grep -E '✘|error:|recorded an issue|Test run with' build/test.log || true
cat build/self-check.log
exit $STATUS
