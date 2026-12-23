#!/usr/bin/env bash
# desktop-gui-verification.sh
# Non-intrusive background desktop GUI inspection using `orca computer`.
# Reads accessibility state without stealing window focus, keyboard, or pointer.
#
# Usage:
#   chmod +x desktop-gui-verification.sh
#   ./desktop-gui-verification.sh [app-bundle-id-or-name] [optional-search-query]
#
# Examples:
#   ./desktop-gui-verification.sh com.apple.finder Downloads
#   ./desktop-gui-verification.sh Safari

set -euo pipefail

TARGET_APP="${1:-}"
SEARCH_QUERY="${2:-}"

# Resolve the platform-safe Orca CLI binary:
# 1. Prefer $ORCA_CLI_COMMAND inside Orca-managed terminals and agent sessions.
# 2. On Linux external terminals, prefer `orca-ide` so we never hit /usr/bin/orca (GNOME screen reader).
# 3. Fall back to `orca` on macOS / Windows.
resolve_orca_cli() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
    return
  fi
  if [[ "$(uname -s)" == "Linux" ]] && command -v orca-ide >/dev/null 2>&1; then
    printf '%s\n' "orca-ide"
    return
  fi
  if command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
    return
  fi
  echo "Error: Orca CLI not found. Open an Orca terminal or check your PATH." >&2
  exit 1
}

ORCA_BIN="$(resolve_orca_cli)"

echo "==> [1/4] Checking computer-use provider capabilities..."
"$ORCA_BIN" computer capabilities --json

echo "==> [2/4] Listing running desktop applications available to computer-use..."
"$ORCA_BIN" computer list-apps --json

if [[ -z "$TARGET_APP" ]]; then
  echo "Tip: Pass an app bundle ID or name (e.g., com.apple.finder) to inspect its windows and accessibility tree."
  exit 0
fi

echo "==> [3/4] Listing windows for target app: ${TARGET_APP} (background read, no focus change)..."
"$ORCA_BIN" computer list-windows --app "$TARGET_APP" --json

echo "==> [4/4] Capturing compact accessibility tree snapshot (without stealing focus)..."
if [[ -n "$SEARCH_QUERY" ]]; then
  "$ORCA_BIN" computer get-app-state \
    --app "$TARGET_APP" \
    --query "$SEARCH_QUERY" \
    --max-elements 40 \
    --no-screenshot \
    --json
else
  "$ORCA_BIN" computer get-app-state \
    --app "$TARGET_APP" \
    --max-elements 60 \
    --screenshot-scale 1 \
    --screenshot-format jpeg \
    --json
fi

echo "Done. Foreground focus and pointer remained untouched."
