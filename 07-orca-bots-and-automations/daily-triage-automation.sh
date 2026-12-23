#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# daily-triage-automation.sh
# Create and smoke-test a weekday 09:00 Orca scheduled triage automation.
# Verified against Orca v1.4.320 (`orca automations create --help`).
#
# Usage:
#   ./daily-triage-automation.sh --dry-run
#   ./daily-triage-automation.sh --repo name:my-service --provider claude
#   ./daily-triage-automation.sh --bot Ranger --results-to owner
# ==============================================================================

# Resolve the cross-platform Orca CLI binary safely (Linux external shells use orca-ide)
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

AUTOMATION_NAME="${AUTOMATION_NAME:-Weekday 09:00 Bug & CI Triage}"
CRON_SCHEDULE="${CRON_SCHEDULE:-0 9 * * 1-5}"
TIMEZONE="${TIMEZONE:-America/Los_Angeles}"
PROVIDER="${PROVIDER:-claude}"
REPO_SELECTOR="${REPO_SELECTOR:-}"
BOT_NAME="${BOT_NAME:-}"
RESULTS_TO="${RESULTS_TO:-owner}"
RUN_NOW="false"
DRY_RUN="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --name)       AUTOMATION_NAME="$2"; shift 2 ;;
    --schedule)   CRON_SCHEDULE="$2"; shift 2 ;;
    --timezone)   TIMEZONE="$2"; shift 2 ;;
    --provider)   PROVIDER="$2"; shift 2 ;;
    --repo)       REPO_SELECTOR="$2"; shift 2 ;;
    --bot)        BOT_NAME="$2"; shift 2 ;;
    --results-to) RESULTS_TO="$2"; shift 2 ;;
    --run-now)    RUN_NOW="true"; shift ;;
    --dry-run)    DRY_RUN="true"; shift ;;
    -h|--help)
      sed -n '4,13p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

# Lightweight precheck: exit 0 only if open 'bug' issues or failed main workflows exist.
# On scheduled ticks, a non-zero exit skips the LLM run (logged as skipped_precheck).
PRECHECK_CMD='(gh issue list --state open --label bug --limit 1 --json number -q ".[0].number" | grep -q .) || (gh run list --branch main --status failure --limit 1 --json databaseId -q ".[0].databaseId" | grep -q .)'

PROMPT_TEXT="Inspect open bug issues from the last 24 hours and any failing GitHub Actions runs on main. Cluster duplicate symptoms, verify the highest-severity root cause against the codebase, and output a concise triage action plan."

CMD=(
  "$ORCA_BIN" automations create
  --name "$AUTOMATION_NAME"
  --trigger "$CRON_SCHEDULE"
  --timezone "$TIMEZONE"
  --precheck "$PRECHECK_CMD"
  --precheck-timeout 30
  --prompt "$PROMPT_TEXT"
)

if [[ -n "$BOT_NAME" ]]; then
  # Bot-mode automation: runs in the bot's folder with its connectors and memory
  CMD+=(--bot "$BOT_NAME" --runs-in new --results-to "$RESULTS_TO")
else
  # Project/worktree-mode automation
  CMD+=(--provider "$PROVIDER" --setup skip)
  if [[ -n "$REPO_SELECTOR" ]]; then
    CMD+=(--repo "$REPO_SELECTOR")
  else
    CMD+=(--workspace-mode new-per-run)
  fi
fi

CMD+=(--json)

if [[ "$DRY_RUN" == "true" ]]; then
  echo "[dry-run] Would execute:"
  printf '  %q' "${CMD[@]}"
  printf '\n'
  exit 0
fi

echo "Creating scheduled automation: $AUTOMATION_NAME ($CRON_SCHEDULE, $TIMEZONE)..."
CREATE_JSON="$("${CMD[@]}")"
printf '%s\n' "$CREATE_JSON"

# Extract full UUID (required by `orca automations run <id>`)
AUTOMATION_ID="$(node -e '
  const data = JSON.parse(process.argv[1]);
  const id = data.id ?? data.automation?.id ?? "";
  process.stdout.write(String(id));
' "$CREATE_JSON")"

if [[ -z "$AUTOMATION_ID" ]]; then
  echo "Automation created, inspect via: $ORCA_BIN automations list" >&2
  exit 0
fi

echo "Created automation UUID: $AUTOMATION_ID"
"$ORCA_BIN" automations show "$AUTOMATION_ID"

if [[ "$RUN_NOW" == "true" ]]; then
  echo "Triggering immediate verification run (bypasses --precheck)..."
  "$ORCA_BIN" automations run "$AUTOMATION_ID"
  echo "Recent run history:"
  "$ORCA_BIN" automations runs --id "$AUTOMATION_ID" --limit 5
fi
