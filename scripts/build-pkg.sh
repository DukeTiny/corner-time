#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cornertime-pkg.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT
STAGE_ROOT="$WORK_DIR/root"
APP_DIR="$STAGE_ROOT/Applications/Corner Time.app"
"$PROJECT_DIR/scripts/build-app.sh" release "$APP_DIR"
xattr -cr "$STAGE_ROOT"
codesign --verify --deep --strict "$APP_DIR"
ARCHITECTURES="$(lipo -archs "$APP_DIR/Contents/MacOS/CornerTime")"
OUTPUT="${1:-$PROJECT_DIR/build/Corner-Time-$VERSION-${ARCHITECTURES// /-}.pkg}"
mkdir -p "$(dirname "$OUTPUT")"

pkgbuild --analyze --root "$STAGE_ROOT" "$WORK_DIR/components.plist"
python3 - "$WORK_DIR/components.plist" <<'PY'
import plistlib
import sys
from pathlib import Path
path = Path(sys.argv[1])
components = plistlib.loads(path.read_bytes())
if not components:
    raise SystemExit("No application bundle found in installer staging directory")
for component in components:
    component["BundleIsRelocatable"] = False
path.write_bytes(plistlib.dumps(components))
PY
pkgbuild --root "$STAGE_ROOT" \
    --component-plist "$WORK_DIR/components.plist" \
    --identifier local.cornertime.desktop.pkg \
    --version "$VERSION" \
    --install-location / \
    --ownership recommended \
    "$WORK_DIR/CornerTime.pkg"

python3 - "$APP_DIR/Contents/Info.plist" "$ARCHITECTURES" "$WORK_DIR/requirements.plist" <<'PY'
import plistlib
import sys
from pathlib import Path
info = plistlib.loads(Path(sys.argv[1]).read_bytes())
requirements = {"os": [info["LSMinimumSystemVersion"]], "arch": sys.argv[2].split()}
Path(sys.argv[3]).write_bytes(plistlib.dumps(requirements))
PY
productbuild --synthesize \
    --product "$WORK_DIR/requirements.plist" \
    --package "$WORK_DIR/CornerTime.pkg" \
    "$WORK_DIR/Distribution.xml"
productbuild --distribution "$WORK_DIR/Distribution.xml" \
    --package-path "$WORK_DIR" \
    "$OUTPUT"
printf '\nBuilt: %s\nInstall location: /Applications/Corner Time.app\n' "$OUTPUT"
