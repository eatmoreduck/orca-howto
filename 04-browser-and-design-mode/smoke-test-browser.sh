#!/usr/bin/env bash
# smoke-test-browser.sh — Automated visual & accessibility smoke check using Orca's built-in browser CLI.
# Usage:
#   ./smoke-test-browser.sh [URL] [--keep-open]
# Example:
#   ./smoke-test-browser.sh http://localhost:3000

set -euo pipefail

TARGET_URL="${1:-http://localhost:3000}"
KEEP_OPEN="${2:-}"

# Resolve the cross-platform Orca CLI binary ($ORCA_CLI_COMMAND inside Orca, orca-ide on Linux, orca elsewhere)
if [ -n "${ORCA_CLI_COMMAND:-}" ]; then
  ORCA="$ORCA_CLI_COMMAND"
elif [ "$(uname -s)" = "Linux" ] && command -v orca-ide >/dev/null 2>&1; then
  ORCA="orca-ide"
else
  ORCA="orca"
fi

echo "==> [1/6] Opening isolated tab for: $TARGET_URL"
CREATE_JSON="$("$ORCA" tab create --url "$TARGET_URL" --json)"

PAGE_ID="$(printf '%s' "$CREATE_JSON" | python3 -c '
import json, sys
data = json.load(sys.stdin)
res = data.get("result", data)
page_id = res.get("browserPageId") or (res.get("tab") or {}).get("browserPageId")
if not page_id:
    sys.exit("Failed to extract browserPageId from orca tab create --json")
print(page_id)
')"

echo "    Pinned browserPageId: $PAGE_ID"

cleanup() {
  # Always restore viewport and media preferences before closing or leaving open
  "$ORCA" viewport --page "$PAGE_ID" --reset --json >/dev/null 2>&1 || true
  "$ORCA" set media --page "$PAGE_ID" --json >/dev/null 2>&1 || true
  if [ "$KEEP_OPEN" != "--keep-open" ]; then
    echo "==> [6/6] Closing temporary smoke-test tab ($PAGE_ID)"
    "$ORCA" tab close --page "$PAGE_ID" --json >/dev/null 2>&1 || true
  else
    echo "==> [6/6] Keeping tab open ($PAGE_ID) because --keep-open was passed"
  fi
}
trap cleanup EXIT

echo "==> [2/6] Waiting for page load state..."
"$ORCA" wait --page "$PAGE_ID" --load load --timeout 20000 --json >/dev/null

echo "==> [3/6] Capturing compact interactive accessibility snapshot..."
"$ORCA" snapshot --page "$PAGE_ID" --interactive --compact

echo "==> [4/6] Capturing Desktop Light Mode (annotated refs) & Dark Mode screenshots..."
"$ORCA" set media --page "$PAGE_ID" --color-scheme light --json >/dev/null
echo "    Desktop Light (annotated):"
"$ORCA" screenshot --page "$PAGE_ID" --annotate --format png

"$ORCA" set media --page "$PAGE_ID" --color-scheme dark --reduced-motion reduce --json >/dev/null
echo "    Desktop Dark (reduced-motion):"
"$ORCA" screenshot --page "$PAGE_ID" --format png

echo "==> [5/6] Capturing Mobile Responsive screenshot (iPhone 12)..."
"$ORCA" set device --page "$PAGE_ID" --name "iPhone 12" --json >/dev/null
echo "    Mobile iPhone 12 (Dark):"
"$ORCA" screenshot --page "$PAGE_ID" --format png

echo "==> Smoke test complete for $TARGET_URL"
