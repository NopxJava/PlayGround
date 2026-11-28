#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$PROJECT_DIR"
: "${RUNTIME_DIR:?RUNTIME_DIR must point to the preview runtime}"
: "${CAPTURE_URL:?CAPTURE_URL must be the exact preview URL to open}"
: "${CAPTURE_DIR:?CAPTURE_DIR must point to capture evidence storage}"

run() { /usr/bin/time -p "$@"; }
run mkdir -p "$CAPTURE_DIR"
CAPTURE_PATH="$(run realpath -m "$CAPTURE_DIR")"
case "$CAPTURE_PATH/" in
  "$PROJECT_DIR/"*) echo 'CAPTURE_DIR must be outside the project source tree.' >&2; exit 1 ;;
esac

# The runtime capture runner opens CAPTURE_URL directly, waits for the app's
# root and loaded fonts, saves both viewports, and closes its own browser.
export CAPTURE_STRICT=1
export CAPTURE_READY_SELECTOR='#game-root'
run node "$RUNTIME_DIR/scripts/default-capture.mjs"
