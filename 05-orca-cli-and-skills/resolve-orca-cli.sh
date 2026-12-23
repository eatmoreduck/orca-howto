#!/usr/bin/env bash
# resolve-orca-cli.sh
# Official priority resolver and retry-safe health checker for the Orca CLI.
#
# Usage:
#   1. Source in scripts:
#      source ./resolve-orca-cli.sh
#      ORCA_BIN="$(resolve_orca_cli)"
#      "$ORCA_BIN" worktree list --json
#
#   2. Execute directly:
#      ./resolve-orca-cli.sh           # Prints the resolved executable path/name
#      ./resolve-orca-cli.sh --check   # Resolves CLI and verifies runtime readiness

set -euo pipefail

resolve_orca_cli() {
  local candidate=""

  # 1. Explicit executable exported by Orca-managed sessions (WSL, chats, managed terminals)
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    candidate="$ORCA_CLI_COMMAND"
    if ! command -v "$candidate" >/dev/null 2>&1 && [[ ! -x "$candidate" ]]; then
      echo "Error: ORCA_CLI_COMMAND is set to '$candidate', but it cannot be executed." >&2
      echo "Hint: If running inside a sandboxed agent, re-run with escalated permissions. Never fall through to another binary." >&2
      return 1
    fi
    printf '%s\n' "$candidate"
    return 0
  fi

  # 2. Local Orca development checkout (after `pnpm build:cli`)
  if [[ -n "${ORCA_DEV_REPO_ROOT:-}" ]]; then
    if [[ -x "${ORCA_DEV_REPO_ROOT}/config/scripts/orca-dev.mjs" ]]; then
      printf '%s\n' "${ORCA_DEV_REPO_ROOT}/config/scripts/orca-dev.mjs"
      return 0
    fi
    if command -v orca-dev >/dev/null 2>&1; then
      printf '%s\n' "orca-dev"
      return 0
    fi
    echo "Error: ORCA_DEV_REPO_ROOT is set, but neither config/scripts/orca-dev.mjs nor 'orca-dev' is executable." >&2
    return 1
  fi

  # 3. Linux outside an Orca-managed terminal: NEVER invoke bare `orca` (/usr/bin/orca is GNOME screen reader)
  if [[ "$(uname -s)" == "Linux" && -z "${ORCA_TERMINAL_HANDLE:-}" ]]; then
    if command -v orca-ide >/dev/null 2>&1; then
      printf '%s\n' "orca-ide"
      return 0
    fi
    echo "Error: On Linux outside an Orca terminal, 'orca-ide' is required (refusing bare 'orca' to avoid GNOME screen reader)." >&2
    return 1
  fi

  # 4. Default production CLI on macOS, Windows (Git Bash / MSYS), or Orca-managed shells
  if command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
    return 0
  fi

  echo "Error: Orca CLI not found in PATH." >&2
  return 1
}

orca_health_check() {
  local orca_bin="$1"
  local max_attempts="${2:-4}"
  local attempt=1
  local output=""
  local rc=0

  while (( attempt <= max_attempts )); do
    set +e
    output=$("$orca_bin" status --json 2>&1)
    rc=$?
    set -e

    if (( rc == 0 )); then
      printf '%s\n' "$output"
      return 0
    fi

    # Never retry or call `orca open` if blocked by a sandbox boundary
    if [[ "$output" == *"runtime_access_denied"* ]]; then
      echo "Error: Sandbox blocked access to the Orca runtime (runtime_access_denied)." >&2
      echo "Action: Re-run with escalated permissions; do NOT call 'orca open' or restart Orca." >&2
      printf '%s\n' "$output" >&2
      return 1
    fi

    # Transient runtime_unavailable while Orca is busy or restarting: back off without calling `orca open`
    if [[ "$output" == *"runtime_unavailable"* && $attempt -lt $max_attempts ]]; then
      echo "Notice: Orca runtime temporarily unavailable (attempt ${attempt}/${max_attempts}); waiting 2s..." >&2
      sleep 2
      (( attempt++ ))
      continue
    fi

    echo "Error: Orca status check failed (exit $rc). Run '$orca_bin open' only if Orca is genuinely closed." >&2
    printf '%s\n' "$output" >&2
    return "$rc"
  done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  RESOLVED_BIN="$(resolve_orca_cli)"
  if [[ "${1:-}" == "--check" ]]; then
    echo "Resolved Orca CLI: $RESOLVED_BIN" >&2
    orca_health_check "$RESOLVED_BIN"
  else
    printf '%s\n' "$RESOLVED_BIN"
  fi
fi
