#!/bin/bash
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"
OUTPUT_DIR="${1:-$PROJECT_DIR/build/check-app}"
CHECK_APP="$PROJECT_DIR/build/Corner Time Check.app"
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"
swift test
CORNER_TIME_BUNDLE_IDENTIFIER=local.cornertime.check "$PROJECT_DIR/scripts/build-app.sh" debug "$CHECK_APP"
CHECK_ARGS=(--self-check "$OUTPUT_DIR")
if [[ "${2:-}" == "--fullscreen" ]]; then
    CHECK_ARGS+=(--check-fullscreen)
    open -n -W "$CHECK_APP" --args "${CHECK_ARGS[@]}"
else
    "$CHECK_APP/Contents/MacOS/CornerTime" "${CHECK_ARGS[@]}"
fi
python3 - "$OUTPUT_DIR/report.json" <<'PY'
import json
import sys
from pathlib import Path
report_path = Path(sys.argv[1])
report = json.loads(report_path.read_text())
failed = [name for name, passed in report["checks"].items() if not passed]
if not report["passed"]:
    raise SystemExit(f"App check failed: {failed}; {report.get('error', '')}")
print(f"App checks passed: {len(report['checks'])}")
print(f"Connected displays: {len(report['panels'])}")
print(f"Report and settings captures: {report_path.parent}")
PY
