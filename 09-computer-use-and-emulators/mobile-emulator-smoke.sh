#!/usr/bin/env bash
# mobile-emulator-smoke.sh
# Cross-platform mobile emulator (iOS Simulator / Android Emulator) smoke test via `orca emulator`.
# Uses normalized 0..1 coordinates (top-left origin) so the same flow works across screen densities.
#
# Usage:
#   chmod +x mobile-emulator-smoke.sh
#   ./mobile-emulator-smoke.sh "<device-name-or-serial>" [tap-x] [tap-y] [sample-text]
#
# Examples:
#   ./mobile-emulator-smoke.sh "iPhone 16 Pro" 0.5 0.35 "qa-smoke@example.com"
#   ./mobile-emulator-smoke.sh "emulator-5554" 0.5 0.40 "qa-smoke@example.com"

set -euo pipefail

DEVICE_SELECTOR="${1:-}"
TAP_X="${2:-0.5}"
TAP_Y="${3:-0.35}"
SAMPLE_TEXT="${4:-qa-smoke@example.com}"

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

echo "==> [1/6] Listing attached emulator sessions in the current worktree..."
"$ORCA_BIN" emulator list --json

if [[ -z "$DEVICE_SELECTOR" ]]; then
  echo "==> Available iOS Simulators and Android AVDs/devices on this host:"
  "$ORCA_BIN" emulator devices --json
  echo "Tip: Pass a device name, UDID, or adb serial (e.g., \"iPhone 16 Pro\" or \"emulator-5554\") to run the smoke test."
  exit 0
fi

# Always release the streaming helper when the smoke script finishes so the device is not held open.
cleanup() {
  echo "==> [Cleanup] Stopping emulator helper for ${DEVICE_SELECTOR} (device stays booted)..."
  "$ORCA_BIN" emulator kill --device "$DEVICE_SELECTOR" --json >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "==> [2/6] Attaching device to the active worktree: ${DEVICE_SELECTOR}..."
"$ORCA_BIN" emulator attach "$DEVICE_SELECTOR" --json

echo "==> [3/6] Dumping normalized 0..1 accessibility tree..."
"$ORCA_BIN" emulator ax --json

echo "==> [4/6] Tapping normalized coordinates (${TAP_X}, ${TAP_Y}) and typing sample input..."
"$ORCA_BIN" emulator tap "$TAP_X" "$TAP_Y" --json
"$ORCA_BIN" emulator type "$SAMPLE_TEXT" --json

echo "==> [5/6] Verifying responsive layout across landscape and portrait orientations..."
"$ORCA_BIN" emulator rotate landscape_left --json
"$ORCA_BIN" emulator rotate portrait --json

echo "==> [6/6] Re-inspecting accessibility tree after orientation round-trip..."
"$ORCA_BIN" emulator ax --json

echo "Smoke test finished successfully."
