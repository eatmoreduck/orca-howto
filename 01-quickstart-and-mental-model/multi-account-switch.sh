#!/usr/bin/env bash
# multi-account-switch.sh — Inspect and hot-switch managed AI accounts in Orca.
#
# Usage:
#   ./multi-account-switch.sh                         # List all managed accounts
#   ./multi-account-switch.sh claude                  # List accounts for one agent
#   ./multi-account-switch.sh claude work@acme.com    # Switch active account for new launches
#   ./multi-account-switch.sh codex system            # Revert Codex to external system login

set -euo pipefail

# Resolve the correct Orca CLI binary across macOS, Windows (Git Bash/WSL), and Linux
resolve_orca_bin() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
  elif [[ -n "${ORCA_DEV_REPO_ROOT:-}" ]] && command -v orca-dev >/dev/null 2>&1; then
    printf '%s\n' "orca-dev"
  elif [[ "$(uname -s)" == "Linux" ]]; then
    if command -v orca-ide >/dev/null 2>&1; then
      printf '%s\n' "orca-ide"
    else
      echo "Error: On Linux outside an Orca terminal, 'orca-ide' is required (bare 'orca' is the GNOME screen reader)." >&2
      exit 1
    fi
  elif command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
  else
    echo "Error: Orca CLI not found in PATH. Launch Orca first or install it from https://orca.dev" >&2
    exit 1
  fi
}

validate_provider() {
  local provider="$1"
  case "$provider" in
    claude|codex|opencode|devin|antigravity) return 0 ;;
    *)
      echo "Error: Unsupported agent provider '$provider'." >&2
      echo "Valid providers: claude, codex, opencode, devin, antigravity" >&2
      exit 1
      ;;
  esac
}

ORCA_BIN="$(resolve_orca_bin)"

# Quietly verify the local Orca runtime is reachable without stealing window focus
if ! "$ORCA_BIN" status --json >/dev/null 2>&1; then
  echo "Error: Orca runtime is not reachable. Start Orca or run '$ORCA_BIN open' if it is closed." >&2
  exit 1
fi

if [[ $# -eq 0 ]]; then
  echo "==> Managed AI accounts on this Orca host (CLI: $ORCA_BIN):"
  "$ORCA_BIN" account list
  echo ""
  echo "Tip: Switch accounts with: $0 <claude|codex|opencode|devin|antigravity> <id|email|label|system>"
  exit 0
fi

AGENT="$1"
validate_provider "$AGENT"

if [[ $# -eq 1 ]]; then
  echo "==> Managed accounts for '$AGENT':"
  "$ORCA_BIN" account list --agent "$AGENT"
  exit 0
fi

ACCOUNT="$2"
if [[ "$AGENT" == "antigravity" && "$ACCOUNT" == "system" ]]; then
  echo "Error: Antigravity does not have a 'system' account option. Pass an explicit account email or id from '$ORCA_BIN account list --agent antigravity'." >&2
  exit 1
fi

echo "==> Switching '$AGENT' active account to '$ACCOUNT' for future agent launches..."
"$ORCA_BIN" account select --agent "$AGENT" --account "$ACCOUNT"

echo ""
echo "==> Updated '$AGENT' account status:"
"$ORCA_BIN" account list --agent "$AGENT"
