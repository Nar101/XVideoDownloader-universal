#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP_NAME="Universal Video Downloader"
EXECUTABLE_NAME="UniversalVideoDownloader"
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$ROOT/Info.plist")
DIST="$ROOT/dist"
ZIP="$DIST/UniversalVideoDownloader-$VERSION-macOS-unsigned.zip"
RELEASE_NOTES="$DIST/GitHub-Release-Notes-$VERSION.txt"
VENDOR_BIN="${VENDOR_BIN:-$ROOT/vendor/bin}"
REQUIRE_BUNDLED_TOOLS="${REQUIRE_BUNDLED_TOOLS:-1}"
BUILD_DIR=$(mktemp -d "${TMPDIR:-/tmp}/xvd-release-build.XXXXXX")
VERIFY_DIR=""
APP="$BUILD_DIR/$APP_NAME.app"

cleanup() {
  rm -rf "$BUILD_DIR"
  if [ -n "$VERIFY_DIR" ]; then
    rm -rf "$VERIFY_DIR"
  fi
}
trap cleanup EXIT

fail() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

tool_source() {
  name="$1"
  override="$2"

  if [ -n "$override" ]; then
    printf '%s\n' "$override"
    return
  fi

  if [ -x "$VENDOR_BIN/$name" ]; then
    printf '%s\n' "$VENDOR_BIN/$name"
    return
  fi

  printf '\n'
}

validate_macos_binary() {
  name="$1"
  path="$2"

  [ -x "$path" ] || fail "$name is not executable: $path"

  file "$path" | grep -q 'Mach-O' || fail "$name must be a standalone macOS binary, not a Python/Homebrew wrapper: $path"

  if otool -L "$path" 2>/dev/null | grep -E '/opt/homebrew|/usr/local/Cellar|/opt/local' >/dev/null; then
    fail "$name links to package-manager libraries. Use a standalone/static binary instead: $path"
  fi
}

clear_release_xattrs() {
  path="$1"

  xattr -cr "$path" 2>/dev/null || true
  find "$path" -exec xattr -d com.apple.FinderInfo {} \; 2>/dev/null || true
  find "$path" -exec xattr -d 'com.apple.fileprovider.fpfs#P' {} \; 2>/dev/null || true
  find "$path" -exec xattr -d com.apple.provenance {} \; 2>/dev/null || true
}

copy_tool_if_available() {
  name="$1"
  override="${2:-}"
  destination="$APP/Contents/Resources/bin/$name"
  source_path=$(tool_source "$name" "$override")

  if [ -z "$source_path" ]; then
    if [ "$REQUIRE_BUNDLED_TOOLS" = "1" ]; then
      fail "missing $name. Put it at $VENDOR_BIN/$name, or pass YTDLP_BIN=/path/to/yt-dlp, FFMPEG_BIN=/path/to/ffmpeg, or FFPROBE_BIN=/path/to/ffprobe. Set REQUIRE_BUNDLED_TOOLS=0 only if users will install tools themselves."
    fi
    printf 'warning: %s not bundled; app will fall back to user PATH.\n' "$name" >&2
    return
  fi

  validate_macos_binary "$name" "$source_path"
  cp "$source_path" "$destination"
  chmod 755 "$destination"
}

rm -rf "$DIST/$APP_NAME.app" "$ZIP" "$RELEASE_NOTES"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/bin" "$DIST"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"

CLANG_MODULE_CACHE_PATH="$ROOT/.module-cache" \
  clang -arch arm64 -arch x86_64 -mmacosx-version-min=10.15 -fobjc-arc -framework Cocoa \
  "$ROOT/XVideoDownloader.m" \
  -o "$APP/Contents/MacOS/$EXECUTABLE_NAME"

copy_tool_if_available "yt-dlp" "${YTDLP_BIN:-}"
copy_tool_if_available "ffmpeg" "${FFMPEG_BIN:-}"
copy_tool_if_available "ffprobe" "${FFPROBE_BIN:-}"

plutil -lint "$APP/Contents/Info.plist"
clear_release_xattrs "$APP"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"
lipo -info "$APP/Contents/MacOS/$EXECUTABLE_NAME"

if [ -x "$APP/Contents/Resources/bin/yt-dlp" ] && [ -x "$APP/Contents/Resources/bin/ffmpeg" ] && [ -x "$APP/Contents/Resources/bin/ffprobe" ]; then
  TOOL_NOTE="Included tools:
- yt-dlp
- ffmpeg
- ffprobe"
else
  TOOL_NOTE="Tools are not bundled in this build. Users must install yt-dlp and ffmpeg themselves."
fi

cat > "$RELEASE_NOTES" <<EOF
Universal Video Downloader $VERSION

This is an unsigned GitHub build for direct download.

How to open on macOS:
1. Unzip the downloaded file.
2. Drag "$APP_NAME.app" to Applications if you want.
3. If macOS blocks the first launch, right-click the app and choose Open.

$TOOL_NOTE

Downloads are saved to ~/Downloads.
EOF

ditto -c -k --zlibCompressionLevel 9 --norsrc --noextattr --noqtn --noacl --keepParent "$APP" "$ZIP"
clear_release_xattrs "$APP"

VERIFY_DIR=$(mktemp -d "${TMPDIR:-/tmp}/xvd-release-verify.XXXXXX")
ditto -x -k "$ZIP" "$VERIFY_DIR"
codesign --verify --deep --strict --verbose=2 "$VERIFY_DIR/$APP_NAME.app"

printf 'Built zip: %s\n' "$ZIP"
printf 'Release notes: %s\n' "$RELEASE_NOTES"
