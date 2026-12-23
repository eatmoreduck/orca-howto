#!/usr/bin/env bash
# race-three-agents.sh — Fan one problem out to 3 isolated Orca worktrees in parallel.
#
# Usage:
#   ./race-three-agents.sh <task-slug> "<prompt>"
#
# Example:
#   ./race-three-agents.sh fix-race-bug "Fix the double-submit checkout race condition and add a regression test."
#
# Optional environment overrides:
#   AGENT_A=claude AGENT_B=codex AGENT_C=claude ./race-three-agents.sh ...

set -euo pipefail

resolve_orca_bin() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
  elif [[ -n "${ORCA_DEV_REPO_ROOT:-}" ]] && command -v orca-dev >/dev/null 2>&1; then
    printf '%s\n' "orca-dev"
  elif [[ "$(uname -s)" == "Linux" ]]; then
    if command -v orca-ide >/dev/null 2>&1; then
      printf '%s\n' "orca-ide"
    else
      echo "Error: On Linux outside an Orca terminal, install/use 'orca-ide' (bare 'orca' is the GNOME screen reader)." >&2
      exit 1
    fi
  elif command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
  else
    echo "Error: Orca CLI not found in PATH." >&2
    exit 1
  fi
}

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <task-slug> \"<shared-prompt>\"" >&2
  echo "Example: $0 fix-auth-timeout \"Fix token refresh race condition and verify with unit tests.\"" >&2
  exit 1
fi

SLUG="$1"
BASE_PROMPT="$2"
ORCA_BIN="$(resolve_orca_bin)"

if ! "$ORCA_BIN" status --json >/dev/null 2>&1; then
  echo "Error: Orca runtime is not reachable. Start Orca first." >&2
  exit 1
fi

# Configure the 3 racers (override via AGENT_A / AGENT_B / AGENT_C environment variables)
AGENT_A="${AGENT_A:-claude}"
AGENT_B="${AGENT_B:-codex}"
AGENT_C="${AGENT_C:-claude}"

echo "==> Launching 3 isolated race worktrees for '$SLUG' via $ORCA_BIN..."

# Racer 1: Idiomatic minimal-diff fix
WT_A="race-${SLUG}-a-${AGENT_A}"
echo "  [1/3] Creating '$WT_A' (agent: $AGENT_A — minimal idiomatic patch)..."
"$ORCA_BIN" worktree create \
  --name "$WT_A" \
  --no-parent \
  --agent "$AGENT_A" \
  --setup inherit \
  --prompt "${BASE_PROMPT} Constraint: prioritize the smallest, lowest-risk idiomatic diff and verify with tests." \
  --comment "Race A (${AGENT_A}): Minimal-diff approach" \
  --json >/dev/null

# Racer 2: Second agent / deep root-cause exploration
WT_B="race-${SLUG}-b-${AGENT_B}"
echo "  [2/3] Creating '$WT_B' (agent: $AGENT_B — deep root-cause & edge cases)..."
"$ORCA_BIN" worktree create \
  --name "$WT_B" \
  --no-parent \
  --agent "$AGENT_B" \
  --setup inherit \
  --prompt "${BASE_PROMPT} Constraint: audit all callers for deeper root-cause invariants and cover boundary edge cases." \
  --comment "Race B (${AGENT_B}): Root-cause & edge-case sweep" \
  --json >/dev/null

# Racer 3: Explicit architecture / zero-dependency clean design
WT_C="race-${SLUG}-c-${AGENT_C}"
echo "  [3/3] Creating '$WT_C' (agent: $AGENT_C — clean state/data-flow design)..."
"$ORCA_BIN" worktree create \
  --name "$WT_C" \
  --no-parent \
  --agent "$AGENT_C" \
  --setup inherit \
  --prompt "${BASE_PROMPT} Constraint: favor explicit state transitions, zero new external dependencies, and crystal-clear tests." \
  --comment "Race C (${AGENT_C}): Clean state design" \
  --json >/dev/null

echo ""
echo "==> All 3 racers are running in the background (no focus stolen)!"
echo ""
echo "Next commands to compare & clean up:"
echo "  1. Track live progress:   $ORCA_BIN worktree ps"
echo "  2. Check dev ports:       $ORCA_BIN ports --worktree name:$WT_A"
echo "  3. Focus a candidate:     $ORCA_BIN worktree activate --worktree name:$WT_A"
echo "  4. Remove non-winners:    $ORCA_BIN worktree rm --worktree name:$WT_B --run-hooks"
