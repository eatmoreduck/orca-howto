🌐 **English** | [简体中文](../zh/06-multi-agent-orchestration/README.md)

# 06. Multi-Agent Orchestration

Scale from a single chat thread to an orchestrated engineering squad: coordinate parallel supervised workers across isolated worktrees, run cross-model blind reviews, enforce decision gates, and reclaim resources cleanly.

> **Level**: Intermediate+ | **Estimated Time**: 1.5 hours | **Prerequisite**: [05. Orca CLI & Built-in Skills](../05-orca-cli-and-skills/README.md) | **Verified on**: Orca v1.4.320

---

## 1. Quick Reference

| Domain | CLI Command or Chat Trigger |
| :--- | :--- |
| **Chat orchestration trigger** | `/orchestration <goal>` (loads the bundled `orchestration` skill in your primary agent chat) |
| **Run lifecycle (Coordinator only)** | `orca orchestration run-create --environment local --objective "<goal>" --json`<br>`orca orchestration run-current / run-list / run-show --id <run_id> --json`<br>`orca orchestration run-use --id <run_id> --json` *(workers never call `run-use`)* |
| **Task DAG management** | `orca orchestration task-create --environment local --spec-file <path> [--task-title "<title>"] [--deps '<json_array>'] --json`<br>`orca orchestration task-list --environment local [--ready] [--brief] --json`<br>`orca orchestration task-update [--id <task_id> --status <status> \| --note '<progress>'] --json` |
| **Supervised workers** | `orca orchestration worker-start --environment local (--task <id> \| --spec-file <path>) --worktree <current\|new-child\|new-top-level\|selector> --agent <id> [--name <wt>] [--model <id>] [--effort <level>] [--keep-open] --json`<br>`orca orchestration worker-show / worker-read --dispatch <dispatch_id> --json`<br>`orca orchestration worker-stop / worker-keep-open / worker-release --dispatch <dispatch_id> --json`<br>`orca orchestration worker-list --environment local [--run <run_id>] [--include-remote] --json` |
| **Event-driven mailbox (`ask`/`reply`)** | `orca orchestration send --to <dispatch:id\|run:id\|@all> --subject '<topic>' --body-file <path> [--type <type>] --json`<br>`orca orchestration ask --question '<question>' [--options <csv>] --json`<br>`orca orchestration reply --id <msg_id> --body '<answer>' --json`<br>`orca orchestration check [--peek] [--format] [--wait] --json`<br>`orca orchestration inbox [--run <run_id> \| --terminal run:<run_id>] [--limit 50] --json` |
| **Decision gates** | `orca orchestration gate-create --task <task_id> --question '<prompt>' [--options '<json_array>'] --json`<br>`orca orchestration gate-list [--status pending] [--run <run_id>] --json`<br>`orca orchestration gate-resolve --id <gate_id> --resolution '<choice>' --json` |
| **Fleet-wide workspace summary** | `orca worktree ps [--limit <n>] [--agent-wait] [--json]` |

---

## 2. Orchestration Topology & State Lifecycle

In Orca Orchestration, your primary agent acts as the **Coordinator** bound to a **Run** (`run:<id>`). It decomposes a complex objective into a **Task DAG**, dispatches parallel **Supervised Workers** (`dispatch:<id>`) across isolated Git worktrees or heterogeneous models, answers worker questions asynchronously as Orca wakes each turn, pauses high-risk stages behind **Decision Gates**, and archives worker terminals upon settlement via `worker-release`.

```mermaid
flowchart TD
    User["Developer (/orchestration or CLI)"] --> Coord["Coordinator Agent (Bound to run:id)"]
    Coord -->|"1. run-create & task-create"| DAG["Task DAG (Parallel Specs + Dependencies)"]
    DAG -->|"2. worker-start (new-child)"| WA["Worker A: Claude (Feature Implementation)"]
    DAG -->|"2. worker-start (independent)"| WB["Worker B: Codex (Blind Adversarial Review)"]
    WA -->|"3a. orchestration ask (ends turn)"| Mailbox["Event-Driven Run Mailbox (Zero Polling)"]
    Mailbox -->|"Orca wakes Coordinator"| Coord
    Coord -->|"3b. orchestration reply (wakes Worker A)"| WA
    WA -->|"4. send --type worker_done"| Mailbox
    WB -->|"4. send --type worker_done"| Mailbox
    DAG -->|"Blocks risky migration/release"| Gate["Decision Gate (gate-create / gate-resolve)"]
    Gate -->|"Approved"| ReleaseTask["Downstream Release Task"]
    Coord -->|"5. Verify worker-read & worker-release"| Archive["Transcript Archived & Worker PTY Reclaimed"]
```

---

## 3. Core Concepts

### 3.1 Built-in Subagents vs. Full Handoffs vs. Orca Supervised Workers

Choosing the right delegation primitive keeps your workspace fast and clutter-free:

| Mechanism | When to Use It | Workspace & Lifecycle Ownership |
| :--- | :--- | :--- |
| **Agent's Built-in Subagents** | Read-only codebase searches, doc lookups, or quick parallel research inside your current checkout where model choice does not matter. | Shares your current agent process and working tree; zero extra worktrees or Orca tasks. |
| **One-Way Full Handoff (`orca-cli`)** | *"Hand this off to another worktree"* when you will continue working in that new tab directly and **expect nothing back** in the original chat. | `orca worktree create --no-parent --agent ... --prompt ...`; original agent stops immediately after delivery without creating a Task or Run. |
| **Orca Supervised Workers (`orchestration`)** | Parallel multi-file edits that would conflict in one tree, cross-model reviews (*"Have Codex review Claude's changes and report back"*), multi-stage DAGs, and gated rollouts. | Coordinator owns a Run & Task rows; each worker runs in an isolated or targeted workspace (`dispatch:<id>`), wakes the coordinator via `worker_done`, and tracks terminal custody. |

### 3.2 Heterogeneous Cross-Model Collaboration

When the same model writes a feature and reviews its own diff, it often repeats the exact blind spots that produced the bug. Orca Orchestration decouples the Coordinator from the Worker runtime:
- A **Claude** Coordinator can inspect `orca agent models --json` and dispatch a **Codex** (or Gemini, Antigravity, Cursor, OpenCode) Supervised Worker to run an **independent blind review**.
- Whether a worker launches as a structured Chat tab or a Terminal TUI session (per your Orca preferences), you drive every worker identically through `dispatch:<dispatch_id>`, `orchestration send`, and `orchestration worker-read --source auto`.

### 3.3 Three Worker Endings & Resource Accounting (`worker-release`)

Orca separates task completion from process teardown so you never lose conversation history or leak zombie terminals:

1. **Settled (Task & Dispatch Outcome)**: A worker sends `--type worker_done --outcome succeeded|failed`.
   - **`succeeded`** means the worker finished its assignment and delivered evidence—**even if the tests or audit uncovered bugs** (those findings belong in the report body!).
   - **`failed`** means the worker could not complete the assignment itself (for example, missing repository access or unrecoverable environment breakage).
2. **Ended (Dormant Session & Auto-Release)**: On runtimes supporting automatic release, an accepted `worker_done` schedules cleanup roughly 2 minutes later (`autoReleaseAt` in `worker-list`). Workers started in a brand-new worktree (`new-child` / `new-top-level`) or flagged with `--keep-open` / `worker-keep-open` stay open for human inspection. Even after a worker closes, its record persists: sending follow-up mail from the same Coordinator (`orca orchestration send --to dispatch:<id>`) reopens or continues the worker in place!
3. **Destroyed (Proven Exit & Explicit `worker-release`)**: Run `orca orchestration worker-list --environment local --json` to audit terminal accounting (`active`, `reclaimable`, `retained`, `released`). Calling `orca orchestration worker-release --dispatch <dispatch_id>` archives output and closes **only** the coordinator-owned worker terminal and startup tabs—never touching pre-existing shells or user-kept tabs.

> **Safety Rule on Silence**: Silence, a timeout, or `unverifiable` liveness never proves a worker process exited. Always inspect `worker-show` first; never launch a duplicate worker into the same checkout while liveness is `unverifiable`.

### 3.4 The Dispatched Worker Contract & Event-Driven Wakeups

When Orca starts a supervised worker, it prepends a preamble containing the worker's **Task ID** and **Dispatch ID**. Every worker follows four rules:
- **Never poll**: Neither coordinators nor workers should ever run `while` loops calling `orchestration check`. A plain script calling `check` consumes unread mail from the FIFO queue so Orca has nothing left to wake the agent with. Just **end your turn**—Orca wakes you automatically when mail arrives.
- **Ask and pause**: When blocked on an architectural ambiguity, run `orca orchestration ask --question '...'` and end the turn immediately. Orca wakes the coordinator, and the coordinator's `orchestration reply --id <msg_id>` wakes the worker back up.
- **Passive progress notes**: Record intermediate checkpoints quietly via `orca orchestration task-update --note 'migrations passes; running integration suite'` (notes <= 500 chars update the task board without waking anyone).
- **Never hijack `run-use`**: `run-use` rebinds coordinator ownership of a Run. Dispatched workers must **never** call `run-use`.

---

## 4. Hands-on Examples

### Example 1: Instant Parallel Fan-Out from Chat with `/orchestration`

**Goal**: Let your primary coding agent automatically split a multi-module feature into parallel child worktrees, supervise execution, and synthesize the result.

**Step 1**: Open an Orca Chat tab in your project and invoke `/orchestration` with an explicit parallel brief (or paste the full template from [`./coordinator-playbook.md`](./coordinator-playbook.md)):

```text
/orchestration Split this feature into two isolated child worktrees in parallel:
1. Worker `api-rate-limit`: Add token-bucket middleware in `src/middleware/` with unit tests.
2. Worker `docs-rate-limit`: Document the `X-RateLimit-*` headers and error codes in `docs/api.md`.
Wait for both workers to report back, verify their test evidence, and summarize any merge conflicts.
```

**What Happens Behind the Scenes**:
1. Your chat agent runs `orca skills get orchestration` to load the exact coordinator recipe for your Orca binary.
2. It writes self-contained task specs to temporary files (`--spec-file`) and launches both workers **concurrently in a single shell command** (up to ~4 workers per batch so the ~10-second agent readiness checks overlap).
3. The Coordinator **ends its turn immediately**—consuming zero tokens while your two child worktrees execute in parallel.
4. As each worker finishes with `worker_done`, Orca wakes the Coordinator chat to verify evidence via `worker-read` and present a per-task summary.

---

### Example 2: Building a Multi-Stage Task DAG via CLI

**Goal**: Manually create an orchestration Run from the terminal, wire a 3-task dependency graph (`T1` + `T2` → `T3`), inspect ready tasks, and start supervised workers.

**Step 1**: Resolve the Orca CLI and pin commands to `--environment local` so an inherited `ORCA_ENVIRONMENT` variable never routes Tasks to the wrong host:

```bash
source ./05-orca-cli-and-skills/resolve-orca-cli.sh
ORCA_BIN="$(resolve_orca_cli)"

RUN_JSON=$("$ORCA_BIN" orchestration run-create \
  --environment local \
  --objective "Webhook retry pipeline refactor" \
  --json)
echo "$RUN_JSON"

# Inspect your currently bound Run at any time
"$ORCA_BIN" orchestration run-current --environment local --json
```

**Step 2**: Write multi-line task specs to files (avoiding shell quoting traps and heredocs) and register two independent upstream tasks plus one dependent integration task:

```bash
WORK_DIR="$(mktemp -d)"

cat <<'EOF' > "$WORK_DIR/t1-schema.md"
Add idempotency_key and next_retry_at columns to webhook_deliveries migration.
Deliverable: migration SQL + schema unit test output.
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/t2-backoff.md"
Implement exponential backoff calculator with jitter in src/webhooks/backoff.ts.
Deliverable: passing unit tests for retry attempts 1..6.
Placement: this machine (local), the user named it.
EOF

T1_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "Webhook schema migration" --spec-file "$WORK_DIR/t1-schema.md" --json)
T2_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "Exponential backoff module" --spec-file "$WORK_DIR/t2-backoff.md" --json)

T1_ID=$(printf '%s' "$T1_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("task",{}).get("id") or d.get("result",d).get("id",""))')
T2_ID=$(printf '%s' "$T2_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("task",{}).get("id") or d.get("result",d).get("id",""))')

cat <<'EOF' > "$WORK_DIR/t3-verify.md"
Integrate schema migration and backoff calculator; run full webhook integration suite.
Placement: this machine (local), the user named it.
EOF

"$ORCA_BIN" orchestration task-create \
  --environment local \
  --task-title "Webhook integration verification" \
  --spec-file "$WORK_DIR/t3-verify.md" \
  --deps "[\"$T1_ID\",\"$T2_ID\"]" \
  --json
```

**Step 3**: Query `--ready` tasks (notice `T3` stays blocked until `T1` and `T2` settle!) and dispatch `T1` and `T2` into isolated child worktrees:

```bash
# Only T1 and T2 appear in --ready
"$ORCA_BIN" orchestration task-list --environment local --ready --brief

# Launch T1 and T2 concurrently so startup readiness overlaps
"$ORCA_BIN" orchestration worker-start --environment local --task "$T1_ID" --worktree new-child --name webhook-schema --agent claude --json >"$WORK_DIR/w1.out" 2>"$WORK_DIR/w1.err" & p1=$!
"$ORCA_BIN" orchestration worker-start --environment local --task "$T2_ID" --worktree new-child --name webhook-backoff --agent claude --json >"$WORK_DIR/w2.out" 2>"$WORK_DIR/w2.err" & p2=$!
wait "$p1" "$p2"
cat "$WORK_DIR/w1.out" "$WORK_DIR/w2.out"
```

> **Coordinator Tip on `--deps`**: A Task that finishes with `worker_done --outcome succeeded` automatically unblocks its `--deps` dependents—even if its report lists test failures! Whenever a downstream stage should run **only after you verify clean results**, omit `--deps` on that stage and start it yourself after reading the upstream report via `worker-read`.

---

### Example 3: Cross-Model Blind Adversarial Code Review

**Goal**: After implementing changes with one agent (e.g., Claude), dispatch an independent Codex worker to perform a blind security and correctness audit, handle an asynchronous `ask`/`reply` exchange, send a follow-up check, and release the worker terminal.

**Step 1**: Check installed models and write an unbiased, self-contained review spec (do **not** explain why you wrote the code a certain way—let the reviewer attack the diff cold):

```bash
"$ORCA_BIN" agent models --json

REVIEW_SPEC="$(mktemp)"
cat <<'EOF' > "$REVIEW_SPEC"
Perform an adversarial security and concurrency review of `git diff origin/main...HEAD`.
Constraints: Read-only audit; do NOT modify source files.
Check specifically for:
1. Non-idempotent retry side effects or race conditions.
2. Unvalidated input or SQL/shell injection surfaces.
3. Missing error rollbacks.
Deliverable: Severity-ranked findings (High / Medium / Low) with exact file:line citations.
Placement: this machine (local), the user named it.
EOF

REV_START=$("$ORCA_BIN" orchestration worker-start \
  --environment local \
  --task-title "Blind Codex security review" \
  --spec-file "$REVIEW_SPEC" \
  --worktree current \
  --agent codex \
  --json)
echo "$REV_START"
```

**Step 2**: Handle an asynchronous `ask` / `reply` question if the reviewer needs scope clarification:

```bash
# Inside the Worker session: the worker asks a question and immediately ends its turn
# "$ORCA_BIN" orchestration ask --question 'Are webhook signatures verified upstream at the API gateway or inside this service?' --json

# Inside the Coordinator session: peek at unread mail without consuming, or inspect the wake batch
"$ORCA_BIN" orchestration check --environment local --peek --format --json

# Reply by message ID — Orca automatically wakes the waiting Codex worker with your answer
"$ORCA_BIN" orchestration reply \
  --environment local \
  --id "<msg_id>" \
  --body 'Signatures must be verified inside this service; flag any missing HMAC check as High severity.' \
  --json
```

**Step 3**: Read the worker's transcript once `worker_done` arrives, send a follow-up re-check to the **same** settled `dispatch:<id>` after applying fixes, and finally reclaim its terminal:

```bash
DISPATCH_ID="<dispatch_id_from_worker_start>"

# Read bounded transcript output (works identically for Chat and Terminal workers)
"$ORCA_BIN" orchestration worker-read --environment local --dispatch "$DISPATCH_ID" --source auto --limit 80 --json

# Reuse the finished worker in place to verify your fix instead of spawning a brand-new worker
"$ORCA_BIN" orchestration send \
  --environment local \
  --to "dispatch:$DISPATCH_ID" \
  --subject 'Re-verify HMAC constant-time comparison fix' \
  --body 'Re-inspect src/webhooks/verify.ts after commit HEAD and confirm High-1 is resolved.' \
  --json

# Once the re-check settles and no further human chat is needed, release the worker terminal
"$ORCA_BIN" orchestration worker-release --environment local --dispatch "$DISPATCH_ID" --json
```

---

### Example 4: Guarding High-Risk Tasks with Decision Gates & Global Fleet Inspection

**Goal**: Place a hard approval barrier in front of a destructive database migration or production release task using Decision Gates, inspect all workspaces with `orca worktree ps`, and resolve the gate.

**Step 1**: Create a high-risk task and attach a blocking **Decision Gate** with structured resolution choices:

```bash
GATE_TASK_JSON=$("$ORCA_BIN" orchestration task-create \
  --environment local \
  --task-title "Drop legacy_webhook_tokens column" \
  --spec "Execute post-migration cleanup SQL after shadow-read validation." \
  --json)

GATE_TASK_ID=$(printf '%s' "$GATE_TASK_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("task",{}).get("id") or d.get("result",d).get("id",""))')

GATE_JSON=$("$ORCA_BIN" orchestration gate-create \
  --environment local \
  --task "$GATE_TASK_ID" \
  --question '24h shadow reads show zero legacy hits. Approve dropping legacy_webhook_tokens?' \
  --options '["approve-drop","extend-shadow-24h","abort"]' \
  --json)
echo "$GATE_JSON"
```

**Step 2**: Audit pending decision gates and run a fleet-wide workspace health check across every worktree:

```bash
# List all pending decision gates in the bound Run
"$ORCA_BIN" orchestration gate-list --environment local --status pending --json

# Compact fleet view across worktrees, including detection of any worker parked on a human prompt
"$ORCA_BIN" worktree ps --limit 20 --agent-wait --json

# Inspect terminal resource accounting across your Run
"$ORCA_BIN" orchestration worker-list --environment local --json
```

**Step 3**: Resolve the gate once approved, and audit the full Run communication trail via `inbox`:

```bash
GATE_ID=$(printf '%s' "$GATE_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("gate",{}).get("id") or d.get("result",d).get("id",""))')

"$ORCA_BIN" orchestration gate-resolve \
  --environment local \
  --id "$GATE_ID" \
  --resolution 'approve-drop' \
  --json

# Review historical messages across the entire Run without consuming unread mail
"$ORCA_BIN" orchestration inbox --environment local --run "<run_id>" --limit 30 --json
```

---

## 5. Companion Templates

| File | Purpose | Quick Copy / Run Command |
| :--- | :--- | :--- |
| [`./coordinator-playbook.md`](./coordinator-playbook.md) | Copy-paste `/orchestration` prompt playbook that turns your primary Chat Agent into a disciplined Coordinator running parallel child worktrees, cross-model blind review, and clean teardown. | `cp ./06-multi-agent-orchestration/coordinator-playbook.md ./prompts/coordinator-playbook.md` |
| [`./fanout-review-dag.sh`](./fanout-review-dag.sh) | Executable orchestration script demonstrating `--spec-file` DAG construction, Decision Gate creation, parallel worker startup, and `worktree ps` inspection (defaults to safe `--dry-run` mode). | `bash ./06-multi-agent-orchestration/fanout-review-dag.sh --dry-run` |

---

## 6. Best Practices & Pitfalls (Do's & Don'ts)

| ✅ Do (Recommended) | ❌ Don't (Common Pitfalls) |
| :--- | :--- |
| Pin local coordinator commands with `--environment local` (`run-create`, `task-create`, `worker-start`, `worker-list`). | Don't omit `--environment local` when `ORCA_ENVIRONMENT` might be set in your shell, or your Tasks and workers can land on different hosts. |
| Start up to ~4 independent workers in **one single backgrounded shell command** (`&` + `wait`) using `--spec-file`, then **end your turn**. | Never write polling loops (`while true; do orca orchestration check; done`)—consuming checks steal unread mail so Orca cannot wake your agent. |
| Use `run-use --id <run_id>` **only** from a Coordinator session resuming control of a Run; use `run-show` for read-only inspection. | **Never** run `orca orchestration run-use` inside a dispatched Worker—workers are forbidden from binding or unbinding Coordinator Runs. |
| Read worker output via `orca orchestration worker-read --dispatch <id> --source auto` and steer workers via `orchestration send --to dispatch:<id>`. | Never assume a worker has a PTY or poke at it with `orca terminal send`—Chat workers have no terminal handle. |
| Write multiline `--spec` and `--body` texts to files (`--spec-file`, `--body-file`) and single-quote short `--subject` / `--question` values. | Never use shell heredocs (`<<EOF`) inside agent tool calls where interactive stdin handling can hang the shell. |
| Call `orca orchestration worker-release --dispatch <id>` on settled new-worktree workers once human inspection is no longer needed. | Don't leave dozens of `keepOpenByDefault` child-worktree worker terminals open across long multi-run sessions. |

---

## 7. Troubleshooting

- **`worker-start` fails with `agent_readiness` timeout or a JSON error containing `failedStage`**
  - **Cause**: Either the requested `--agent` CLI is not installed on that host, repository `orca.yaml` setup gated startup, or startup failed partway through creation.
  - **Fix**: Verify the agent ID appears in `orca agent installed --json`. **Never blindly re-run a `worker-start` that returned `failedStage`**—first check `orca orchestration worker-list --environment local --json` and `worker-show` to see what resources were created, and reclaim any orphaned live terminal with `worker-release`.
- **Coordinator wakes on an `escalation` with `stopReason: "lost"` vs. `stopReason: "exited"`**
  - **Cause**: `exited` proves the worker process terminated without sending `worker_done`. `lost` is non-exhaustive (a pane close, app restart, or unconfirmed session drop)—the worker may still be editing files!
  - **Fix**: For `lost`, run `orca orchestration worker-show --dispatch <id> --json` first. If liveness is `unverifiable`, **stop automatic recovery and ask the user** rather than starting a second conflicting agent. For confirmed `exited`, retry cleanly with `worker-start --task <task_id> --retry-of <dispatch_id>` (note: 3 consecutive crashes in one `--retry-of` chain trip `circuit_broken`).
- **Follow-up `orchestration send --to dispatch:<id>` refuses with `consumer_fenced` or `dispatch_inactive`**
  - **Cause**: Only the exact Coordinator chat that started a finished worker can reopen it (`consumer_fenced`), and older paired servers may not advertise remote follow-up reuse (`dispatch_inactive`).
  - **Fix**: Start a fresh worker targeted at that existing workspace via `orca orchestration worker-start --worktree <selector> --agent <id> --spec-file ...`.
- **On Windows `cmd.exe`, `orca.cmd orchestration send` or `reply` refuses to run**
  - **Cause**: `cmd.exe` batch wrappers cannot pass arbitrary message characters safely without argument corruption.
  - **Fix**: Invoke `orca.exe` directly (or run from PowerShell / Git Bash) and pass message content via `--body-file <path>`.

---

## 8. Self-Assessment & Navigation

Verify your mastery of multi-agent DAGs, cross-model reviews, and worker lifecycle management inside Orca:

```text
/lesson-quiz 06-multi-agent-orchestration
```

- **Official Documentation**: [Orca Documentation](https://orca.dev/docs)

[← Previous: 05. Orca CLI & Built-in Skills](../05-orca-cli-and-skills/README.md) | [Next: 07. Orca Bots & Automations →](../07-orca-bots-and-automations/README.md)
