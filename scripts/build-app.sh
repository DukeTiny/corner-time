#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"
CONFIGURATION="${1:-release}"
if [[ "$CONFIGURATION" != "release" && "$CONFIGURATION" != "debug" ]]; then
    echo "Usage: $0 [release|debug] [output.app]" >&2
    exit 1
fi
swift build -c "$CONFIGURATION"
BIN_DIR="$(swift build -c "$CONFIGURATION" --show-bin-path)"
APP_DIR="${2:-$PROJECT_DIR/build/Corner Time.app}"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BIN_DIR/CornerTime" "$APP_DIR/Contents/MacOS/CornerTime"
cp Resources/Info.plist "$APP_DIR/Contents/Info.plist"
if [[ -n "${CORNER_TIME_BUNDLE_IDENTIFIER:-}" ]]; then
    plutil -replace CFBundleIdentifier -string "$CORNER_TIME_BUNDLE_IDENTIFIER" "$APP_DIR/Contents/Info.plist"
fi
swift scripts/make-icon.swift "$PROJECT_DIR/build" "$PROJECT_DIR/Resources"
iconutil -c icns "build/AppIcon.iconset" -o "build/AppIcon.icns"
cp build/AppIcon.icns "$APP_DIR/Contents/Resources/AppIcon.icns"
cp Resources/StatusIcon.png "$APP_DIR/Contents/Resources/StatusIcon.png"
codesign --force --sign - "$APP_DIR"
printf '\nBuilt: %s\nRun: open "%s"\n' "$APP_DIR" "$APP_DIR"
