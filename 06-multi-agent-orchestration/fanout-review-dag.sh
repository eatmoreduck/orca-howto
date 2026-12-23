#!/usr/bin/env bash
# fanout-review-dag.sh
# End-to-end Orca Orchestration script: creates a Run, registers a multi-stage Task
# pattern with a Decision Gate, optionally fans out parallel supervised workers,
# and prints a fleet status summary.
#
# Safe by default: runs in --dry-run mode unless --execute is explicitly passed.
#
# Usage:
#   bash ./06-multi-agent-orchestration/fanout-review-dag.sh --dry-run
#   bash ./06-multi-agent-orchestration/fanout-review-dag.sh --execute
#   bash ./06-multi-agent-orchestration/fanout-review-dag.sh --execute --start-workers --impl-agent claude --review-agent codex

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESOLVER_PATH="${SCRIPT_DIR}/../05-orca-cli-and-skills/resolve-orca-cli.sh"

MODE="dry-run"
START_WORKERS="false"
IMPL_AGENT="claude"
REVIEW_AGENT="codex"
OBJECTIVE="Parallel feature implementation with cross-model review and release gate"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      MODE="dry-run"
      shift
      ;;
    --execute)
      MODE="execute"
      shift
      ;;
    --start-workers)
      START_WORKERS="true"
      shift
      ;;
    --impl-agent)
      IMPL_AGENT="$2"
      shift 2
      ;;
    --review-agent)
      REVIEW_AGENT="$2"
      shift 2
      ;;
    --objective)
      OBJECTIVE="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      echo "Usage: $0 [--dry-run | --execute] [--start-workers] [--impl-agent <id>] [--review-agent <id>] [--objective <text>]" >&2
      exit 1
      ;;
  esac
done

if [[ -f "$RESOLVER_PATH" ]]; then
  # shellcheck source=/dev/null
  source "$RESOLVER_PATH"
  ORCA_BIN="$(resolve_orca_cli || printf '%s' "orca")"
else
  ORCA_BIN="${ORCA_CLI_COMMAND:-orca}"
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# Write self-contained specs to files so no shell quoting or heredoc stdin issues occur during CLI calls
cat <<'EOF' > "$WORK_DIR/lane-a-spec.md"
Target: Core backend validation module.
Change: Implement strict schema & signature validation with unit tests covering malformed payloads.
Constraints: Keep public function signatures backward-compatible; edit only backend module and its tests.
Deliverable: Passing unit test output + list of modified files.
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/lane-b-spec.md"
Target: API documentation and example payloads.
Change: Document validation error codes, retry headers, and sample curl requests.
Constraints: Edit only documentation files; verify all relative Markdown links resolve.
Deliverable: Summary of updated sections and link-check evidence.
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/review-spec.md"
Target: Adversarial cross-model review of recent branch changes against default base ref.
Change: Read-only audit for race conditions, edge-case regressions, and doc/code mismatches.
Constraints: Do NOT edit files. Cite exact file:line locations ranked High / Medium / Low.
Deliverable: Structured Markdown audit report.
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/release-check-spec.md"
Target: Final release preflight after parallel lanes settle and architect decision gate resolves.
Change: Run full repository verification suite and summarize merge readiness.
Constraints: Read-only verification; report exact test counts and any open blockers.
Deliverable: Final release sign-off summary.
Placement: this machine (local), the user named it.
EOF

extract_id() {
  local key="$1"
  python3 -c '
import json, sys
key = sys.argv[1]
data = json.load(sys.stdin)
res = data.get("result", data)
if isinstance(res, dict):
    nested = res.get(key)
    if isinstance(nested, dict) and nested.get("id"):
        print(nested["id"])
        sys.exit(0)
    if res.get("id"):
        print(res["id"])
        sys.exit(0)
print("")
' "$key"
}

echo "=== Orca Orchestration DAG Runner (mode: ${MODE}, CLI: ${ORCA_BIN}) ==="

if [[ "$MODE" == "dry-run" ]]; then
  echo ""
  echo "[Dry-Run] Generated spec files in temporary workspace ($WORK_DIR) and validated exact CLI sequence:"
  echo ""
  echo "1) Create Run:"
  echo "   \"$ORCA_BIN\" orchestration run-create --environment local --objective \"$OBJECTIVE\" --json"
  echo ""
  echo "2) Create parallel implementation Tasks + cross-model review Task + gated release Task:"
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"Lane A: Backend validation\" --spec-file \"$WORK_DIR/lane-a-spec.md\" --json"
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"Lane B: Docs & examples\" --spec-file \"$WORK_DIR/lane-b-spec.md\" --json"
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"Blind cross-model review\" --spec-file \"$WORK_DIR/review-spec.md\" --json"
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"Gated release preflight\" --spec-file \"$WORK_DIR/release-check-spec.md\" --deps '[\"<TASK_A_ID>\",\"<TASK_B_ID>\"]' --json"
  echo ""
  echo "3) Block release preflight behind an explicit Decision Gate:"
  echo "   \"$ORCA_BIN\" orchestration gate-create --environment local --task \"<RELEASE_TASK_ID>\" --question 'Approve final integration after reviewing cross-model audit?' --options '[\"approve\",\"hold\",\"abort\"]' --json"
  echo ""
  echo "4) Launch parallel supervised workers in one concurrent shell group (with separate receipt files):"
  echo "   \"$ORCA_BIN\" orchestration worker-start --environment local --task \"<TASK_A_ID>\" --worktree new-child --name lane-a-backend --agent \"$IMPL_AGENT\" --json >\"$WORK_DIR/w1.out\" 2>\"$WORK_DIR/w1.err\" &"
  echo "   \"$ORCA_BIN\" orchestration worker-start --environment local --task \"<TASK_B_ID>\" --worktree new-child --name lane-b-docs --agent \"$IMPL_AGENT\" --json >\"$WORK_DIR/w2.out\" 2>\"$WORK_DIR/w2.err\" &"
  echo "   \"$ORCA_BIN\" orchestration worker-start --environment local --task \"<REVIEW_TASK_ID>\" --worktree current --agent \"$REVIEW_AGENT\" --json >\"$WORK_DIR/w3.out\" 2>\"$WORK_DIR/w3.err\" &"
  echo ""
  echo "5) Inspect DAG readiness, pending gates, worker accounting, and global worktree status:"
  echo "   \"$ORCA_BIN\" orchestration task-list --environment local --ready --brief"
  echo "   \"$ORCA_BIN\" orchestration gate-list --environment local --status pending --json"
  echo "   \"$ORCA_BIN\" orchestration worker-list --environment local --json"
  echo "   \"$ORCA_BIN\" worktree ps --limit 15 --agent-wait --json"
  echo ""
  echo "Tip: Pass --execute (and optionally --start-workers) inside a live Orca workspace to run against the runtime."
  exit 0
fi

# Live execution path
RUN_JSON=$("$ORCA_BIN" orchestration run-create --environment local --objective "$OBJECTIVE" --json)
RUN_ID=$(printf '%s' "$RUN_JSON" | extract_id "run")
echo "Created Run: ${RUN_ID:-bound}"

TA_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "Lane A: Backend validation" --spec-file "$WORK_DIR/lane-a-spec.md" --json)
TA_ID=$(printf '%s' "$TA_JSON" | extract_id "task")

TB_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "Lane B: Docs & examples" --spec-file "$WORK_DIR/lane-b-spec.md" --json)
TB_ID=$(printf '%s' "$TB_JSON" | extract_id "task")

TR_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "Blind cross-model review" --spec-file "$WORK_DIR/review-spec.md" --json)
TR_ID=$(printf '%s' "$TR_JSON" | extract_id "task")

TG_JSON=$("$ORCA_BIN" orchestration task-create \
  --environment local \
  --task-title "Gated release preflight" \
  --spec-file "$WORK_DIR/release-check-spec.md" \
  --deps "[\"$TA_ID\",\"$TB_ID\"]" \
  --json)
TG_ID=$(printf '%s' "$TG_JSON" | extract_id "task")

"$ORCA_BIN" orchestration gate-create \
  --environment local \
  --task "$TG_ID" \
  --question 'Approve final integration after reviewing cross-model audit?' \
  --options '["approve","hold","abort"]' \
  --json >/dev/null

echo "Registered Tasks: LaneA=$TA_ID | LaneB=$TB_ID | Review=$TR_ID | GatedRelease=$TG_ID"

if [[ "$START_WORKERS" == "true" ]]; then
  echo "Starting parallel supervised workers (overlapping agent readiness checks)..."
  "$ORCA_BIN" orchestration worker-start --environment local --task "$TA_ID" --worktree new-child --name lane-a-backend --agent "$IMPL_AGENT" --json >"$WORK_DIR/w1.out" 2>"$WORK_DIR/w1.err" & p1=$!
  "$ORCA_BIN" orchestration worker-start --environment local --task "$TB_ID" --worktree new-child --name lane-b-docs --agent "$IMPL_AGENT" --json >"$WORK_DIR/w2.out" 2>"$WORK_DIR/w2.err" & p2=$!
  "$ORCA_BIN" orchestration worker-start --environment local --task "$TR_ID" --worktree current --agent "$REVIEW_AGENT" --json >"$WORK_DIR/w3.out" 2>"$WORK_DIR/w3.err" & p3=$!

  s=0; wait "$p1" || s=$?; echo "lane-a-backend exit $s"
  s=0; wait "$p2" || s=$?; echo "lane-b-docs exit $s"
  s=0; wait "$p3" || s=$?; echo "blind-review exit $s"

  for f in "$WORK_DIR"/w*.out "$WORK_DIR"/w*.err; do
    if [[ -s "$f" ]]; then
      echo "== $(basename "$f") =="
      cat "$f"
    fi
  done
fi

echo ""
echo "=== Ready Tasks ==="
"$ORCA_BIN" orchestration task-list --environment local --ready --brief

echo ""
echo "=== Pending Decision Gates ==="
"$ORCA_BIN" orchestration gate-list --environment local --status pending --json

echo ""
echo "=== Worker Terminal Resource Accounting ==="
"$ORCA_BIN" orchestration worker-list --environment local --json

echo ""
echo "=== Fleet Worktree Summary ==="
"$ORCA_BIN" worktree ps --limit 15 --agent-wait
