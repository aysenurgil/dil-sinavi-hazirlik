#!/bin/sh
# Runs the tests without opening a local port (for sandboxes where `flutter test` cannot).
# Everywhere else use: flutter test
# Usage: tool/test.sh test/logic_test.dart [more files]
set -eu
cd "$(dirname "$0")/.."
F="${FLUTTER_ROOT:-$HOME/development/flutter}/bin/cache"
E="$F/artifacts/engine/darwin-x64"
OUT="${TMPDIR:-/tmp}/dilsinavi-test"
mkdir -p "$OUT"
cat > "$OUT/native.yaml" <<Y
format-version: [1,0,0]
native-assets:
  macos_x64:
    package:sqlite3/src/ffi/libsqlite3.g.dart: ["absolute", "/usr/lib/libsqlite3.dylib"]
  macos_arm64:
    package:sqlite3/src/ffi/libsqlite3.g.dart: ["absolute", "/usr/lib/libsqlite3.dylib"]
Y
status=0
for t in "$@"; do
  n=$(basename "$t" .dart)
  "$F/dart-sdk/bin/dartaotruntime" "$E/frontend_server_aot.dart.snapshot" --sdk-root "$F/artifacts/engine/common/flutter_patched_sdk/" --target=flutter \
    --enable-asserts --track-widget-creation --packages .dart_tool/package_config.json --native-assets "file://$OUT/native.yaml" --output-dill "$OUT/$n.dill" "$t" > "$OUT/$n.compile" 2>&1 || { cat "$OUT/$n.compile"; exit 1; }
  APP_NAME=dilsinavihazirlik FLUTTER_TEST=true UNIT_TEST_ASSETS="$PWD/build/unit_test_assets" "$E/flutter_tester" --disable-vm-service --enable-checked-mode --verify-entry-points --enable-software-rendering --skia-deterministic-rendering \
    --non-interactive --use-test-fonts --disable-asset-fonts --packages=.dart_tool/package_config.json "$OUT/$n.dill" > "$OUT/$n.log" 2>&1 || status=1
  tail -"${LINES_SHOWN:-25}" "$OUT/$n.log"
done
exit $status
