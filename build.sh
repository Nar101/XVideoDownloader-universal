#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
APP="$ROOT/X Video Downloader.app"

mkdir -p "$APP/Contents/MacOS"

CLANG_MODULE_CACHE_PATH="$ROOT/.module-cache" \
  clang -fobjc-arc -framework Cocoa \
  "$ROOT/XVideoDownloader.m" \
  -o "$APP/Contents/MacOS/XVideoDownloader"

plutil -lint "$APP/Contents/Info.plist"
xattr -cr "$APP"
codesign --force --deep --sign - "$APP"

echo "Built: $APP"
