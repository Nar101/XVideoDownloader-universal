#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
APP="$ROOT/Universal Video Downloader.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"

CLANG_MODULE_CACHE_PATH="$ROOT/.module-cache" \
  clang -fobjc-arc -framework Cocoa \
  "$ROOT/XVideoDownloader.m" \
  -o "$APP/Contents/MacOS/UniversalVideoDownloader"

plutil -lint "$APP/Contents/Info.plist"
xattr -cr "$APP"
xattr -dr com.apple.FinderInfo "$APP" 2>/dev/null || true
xattr -dr "com.apple.fileprovider.fpfs#P" "$APP" 2>/dev/null || true
xattr -dr com.apple.provenance "$APP" 2>/dev/null || true
codesign --force --deep --sign - "$APP"

echo "Built: $APP"
