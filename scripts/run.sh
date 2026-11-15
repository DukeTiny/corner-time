#!/bin/bash
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
"$PROJECT_DIR/scripts/build-app.sh" "${1:-debug}"
open "$PROJECT_DIR/build/Corner Time.app" --args --settings
