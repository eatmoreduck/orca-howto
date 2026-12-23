#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# orca-serve-headless.sh
# Launch a hardened 24/7 headless Orca runtime server (`orca serve`) or generate
# a live mobile pairing QR code without restarting an active server.
# Verified against Orca v1.4.320 (`orca serve --help` & `orca pair --help`).
#
# Usage:
#   ./orca-serve-headless.sh --dry-run
#   ./orca-serve-headless.sh --bind 100.64.1.20 --pairing-address 100.64.1.20
#   ./orca-serve-headless.sh --mobile-pairing --pairing-address 100.64.1.20
#   ./orca-serve-headless.sh --pair-running-mobile --relay
# ==============================================================================

resolve_orca_bin() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
  elif [[ "$(uname -s)" == "Linux" ]] && command -v orca-ide >/dev/null 2>&1; then
    printf '%s\n' "orca-ide"
  else
    printf '%s\n' "orca"
  fi
}

ORCA_BIN="$(resolve_orca_bin)"

PORT="${ORCA_SERVE_PORT:-6768}"
BIND_IP="${ORCA_SERVE_BIND:-}"
PAIRING_ADDRESS="${ORCA_PAIRING_ADDRESS:-}"
SUPERVISE="true"
MOBILE_BOOT_PAIRING="false"
PAIR_RUNNING_MOBILE="false"
USE_RELAY="false"
FORCE_START="false"
DRY_RUN="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --port)                PORT="$2"; shift 2 ;;
    --bind)                BIND_IP="$2"; shift 2 ;;
    --pairing-address)     PAIRING_ADDRESS="$2"; shift 2 ;;
    --no-supervise)        SUPERVISE="false"; shift ;;
    --mobile-pairing)      MOBILE_BOOT_PAIRING="true"; shift ;;
    --pair-running-mobile) PAIR_RUNNING_MOBILE="true"; shift ;;
    --relay)               USE_RELAY="true"; shift ;;
    --force)               FORCE_START="true"; shift ;;
    --dry-run)             DRY_RUN="true"; shift ;;
    -h|--help)
      sed -n '4,14p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

# Mode A: Pair an iOS/Android phone with an ALREADY running Orca server (zero downtime)
if [[ "$PAIR_RUNNING_MOBILE" == "true" ]]; then
  PAIR_CMD=("$ORCA_BIN" pair --mobile)
  if [[ "$USE_RELAY" == "true" ]]; then
    PAIR_CMD+=(--relay)
  fi
  if [[ -n "$PAIRING_ADDRESS" ]]; then
    PAIR_CMD+=(--address "$PAIRING_ADDRESS")
  fi

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "[dry-run] Would execute:"
    printf '  %q' "${PAIR_CMD[@]}"
    printf '\n'
    exit 0
  fi

  exec "${PAIR_CMD[@]}"
fi

# Auto-detect Tailscale IPv4 if available and no explicit --bind was provided
if [[ -z "$BIND_IP" ]] && command -v tailscale >/dev/null 2>&1; then
  TS_IP="$(tailscale ip -4 2>/dev/null | head -n 1 || true)"
  if [[ -n "$TS_IP" ]]; then
    BIND_IP="$TS_IP"
    PAIRING_ADDRESS="${PAIRING_ADDRESS:-$TS_IP}"
    echo "Detected Tailscale IPv4: $TS_IP" >&2
  fi
fi

# On macOS over SSH without a GUI login session, packaged Electron aborts; switch to orcad
if [[ "$(uname -s)" == "Darwin" && -n "${SSH_CONNECTION:-}" && -z "${ORCA_SERVE_RUNTIME:-}" ]]; then
  export ORCA_SERVE_RUNTIME="orcad"
  echo "macOS SSH session detected: exported ORCA_SERVE_RUNTIME=orcad for headless execution." >&2
fi

SERVE_CMD=(
  "$ORCA_BIN" serve
  --port "$PORT"
  --refuse-public
)

[[ -n "$BIND_IP" ]] && SERVE_CMD+=(--bind "$BIND_IP")
[[ -n "$PAIRING_ADDRESS" ]] && SERVE_CMD+=(--pairing-address "$PAIRING_ADDRESS")
[[ "$MOBILE_BOOT_PAIRING" == "true" ]] && SERVE_CMD+=(--mobile-pairing)

# --supervise is supported on macOS and Linux for launchd / systemd resilience
if [[ "$SUPERVISE" == "true" ]]; then
  SERVE_CMD+=(--supervise)
fi

if [[ "$FORCE_START" == "true" ]]; then
  SERVE_CMD+=(--force)
fi

if [[ "$DRY_RUN" == "true" ]]; then
  echo "[dry-run] Environment: ORCA_SERVE_RUNTIME=${ORCA_SERVE_RUNTIME:-default}"
  echo "[dry-run] Would execute:"
  printf '  %q' "${SERVE_CMD[@]}"
  printf '\n'
  exit 0
fi

echo "Starting headless Orca server (public IPs refused)..." >&2
exec "${SERVE_CMD[@]}"
