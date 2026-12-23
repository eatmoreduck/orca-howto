#!/usr/bin/env bash
# plugin-dev-loop.sh
# End-to-end validation, quality gate, and hot-reload helper for Orca plugin authors.
# Wraps `orca plugin validate`, `inspect`, `types`, `check`, `test`, and `dev watch`.
#
# Usage:
#   chmod +x plugin-dev-loop.sh
#   ./plugin-dev-loop.sh [gate|watch|validate] [plugin-dir] [optional-approve-fingerprint]
#
# Examples:
#   ./plugin-dev-loop.sh validate .
#   ./plugin-dev-loop.sh gate ./my-plugin
#   ./plugin-dev-loop.sh watch ./my-plugin
#   ./plugin-dev-loop.sh watch ./my-plugin ap1-xxxxxxxx

set -euo pipefail

MODE="${1:-gate}"
PLUGIN_DIR="${2:-.}"
APPROVE_FP="${3:-}"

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

case "$MODE" in
  validate)
    echo "==> [1/2] Validating manifest and plugin folder: ${PLUGIN_DIR}..."
    "$ORCA_BIN" plugin validate "$PLUGIN_DIR" --json
    echo "==> [2/2] Inspecting requested execution profile, capabilities, and content hash..."
    "$ORCA_BIN" plugin inspect "$PLUGIN_DIR" --json
    ;;

  gate)
    echo "==> [1/5] Refreshing TypeScript typings (.orca/types/)..."
    "$ORCA_BIN" plugin types "$PLUGIN_DIR" --json
    echo "==> [2/5] Validating manifest and host API compatibility..."
    "$ORCA_BIN" plugin validate "$PLUGIN_DIR" --json
    echo "==> [3/5] Inspecting contribution surface and approval requirements..."
    "$ORCA_BIN" plugin inspect "$PLUGIN_DIR" --json
    echo "==> [4/5] Running static & headless component panel checks..."
    "$ORCA_BIN" plugin check "$PLUGIN_DIR" --json
    echo "==> [5/5] Running plugin unit tests (orca/testing)..."
    "$ORCA_BIN" plugin test "$PLUGIN_DIR" --json
    echo "All plugin quality gates passed!"
    ;;

  watch)
    SHOT_DIR="${PLUGIN_DIR%/}/.orca/shots"
    echo "==> Starting live hot-reload watch with panel checks and PNG snapshots (${SHOT_DIR})..."
    echo "Note: If exit code 3 (approval_required) appears, review the requested grants with your user first, then pass the exact fingerprint as the 3rd argument."
    if [[ -n "$APPROVE_FP" ]]; then
      "$ORCA_BIN" plugin dev watch "$PLUGIN_DIR" \
        --check \
        --shot "$SHOT_DIR" \
        --approve "$APPROVE_FP" \
        --json
    else
      "$ORCA_BIN" plugin dev watch "$PLUGIN_DIR" \
        --check \
        --shot "$SHOT_DIR" \
        --json
    fi
    ;;

  *)
    echo "Usage: $0 {validate|gate|watch} [plugin-dir] [optional-approve-fingerprint]" >&2
    exit 1
    ;;
esac
