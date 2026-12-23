🌐 **English** | [简体中文](../zh/05-orca-cli-and-skills/README.md)

# 05. Orca CLI & Built-in Skills

Turn Orca's live runtime into a programmable control plane: drive worktrees, managed terminals, agent sessions, and version-matched skills safely from any shell script or coding agent.

> **Level**: Intermediate | **Estimated Time**: 1 hour | **Prerequisite**: [04. Built-in Browser & Design Mode](../04-browser-and-design-mode/README.md) | **Verified on**: Orca v1.4.320

---

## 1. Quick Reference

| Action / Workflow | CLI Command or UI Path |
| :--- | :--- |
| **Resolve CLI executable (priority order)** | `1. $ORCA_CLI_COMMAND` → `2. orca-dev` (when `$ORCA_DEV_REPO_ROOT` is set) → `3. orca-ide` (Linux external shells) → `4. orca` |
| **Check app/runtime readiness** | `orca status --json` |
| **Export machine-readable CLI schema** | `orca agent-context --json` |
| **Search agent session history** | `orca search --index-status --json` / `orca search "<phrase>" [--scope conversation\|all] [--agent <id>] [--since <iso>] [--fresh] --json` |
| **Enable session history indexing (UI)** | `Settings → Agent Session History` (human-only toggle; cannot be enabled via CLI) |
| **Manage workspace terminals** | `orca terminal list / create / split / send / read / wait / close --json` |
| **Wait for a shell command or TUI agent** | `orca terminal wait --terminal <handle> --for exit\|tui-idle --timeout-ms <ms> --json` |
| **Discover installed agent CLIs & models** | `orca agent installed --json` / `orca agent models --json` |
| **Launch & drive agent sessions** | `orca agent launch / list / show / read / send / wait --json` |
| **Inspect or toggle agent status hooks** | `orca agent hooks status / on / off` |
| **Read bundled version-matched skill guides** | `orca skills list` / `orca skills get <topic>` (never pass `--json` when reading Markdown) |
| **Install or update bundled skills** | `orca skills install [--skill <name> \| --all] [--local] [--dry-run]` / `orca skills update --all` |
| **List & share installed skills** | `orca skills installed --json` / `orca skills share --skill <selector> --bundle-name "<name>"` (requires `Settings → Share Skills`) |

---

## 2. How Orca CLI & Bundled Skills Work Under the Hood

Unlike static prompt files that go stale the moment an IDE updates, Orca pairs a lightweight **discovery stub** in your agent's skills directory with **version-matched guides compiled directly into the `orca` binary**. Once an agent or script loads the exact contract for the running build, it talks to the live Orca Runtime over structured `--json` RPC calls.

```mermaid
flowchart LR
    Caller["Coding Agent or Automation Script"] --> Resolver["1. CLI Resolver ($ORCA_CLI_COMMAND / orca-ide / orca)"]
    Resolver -->|"Offline read (Markdown)"| Guide["2. Version-Matched Guide (orca skills get orca-cli)"]
    Guide -->|"Exact flags & safety rules"| Caller
    Resolver -->|"Structured RPC (--json)"| Runtime["3. Live Orca Runtime (Local or Paired Server)"]
    Runtime --> WT["Worktrees & Listening Ports"]
    Runtime --> PTY["Managed Terminals (PTY / TUI)"]
    Runtime --> Sessions["Agent Sessions & Transcripts"]
    Runtime --> Browser["Embedded Browser Tabs"]
```

---

## 3. Core Concepts

### 3.1 Why Bundled Skills Never Drift (`orca skills get`)

Traditional agent skills live as static Markdown files inside `~/.claude/skills/`, `~/.codex/skills/`, or a project repository. That creates two recurring failures:
1. **Version drift**: You update Orca (or switch between a stable build and a dev build), and your static `SKILL.md` still references old flags or misses new safety guards.
2. **Context bloat**: Dumping every reference manual for browser automation, orchestration, emulators, and plugins into every prompt wastes tens of thousands of tokens.

Orca solves both problems with a **two-stage architecture**:
- `orca skills install` places a tiny **discovery stub** into your detected coding agents' skill folders (and `.agents/skills/`).
- The stub teaches the agent how to resolve the active Orca binary and run `orca skills get <topic>`. Because `skills get` reads directly from the binary's embedded registry—offline, with zero runtime or network dependency—the instructions **always match the exact CLI version executing the next command**.
- When an agent hits an advanced scenario (called an *action gate*), it loads only the specific sub-document it needs via `orca skills get <topic> --reference references/<file>.md` (discoverable via `--references`).

### 3.2 Cross-Platform CLI Resolution & Idempotent Retry Rules

Before running any Orca command in a script or agent session, resolve the executable once using this strict priority order and reuse it for the entire session:

1. **`$ORCA_CLI_COMMAND`**: Always check this environment variable first. Orca exports it inside managed terminals, WSL panes, and agent chats when it knows the exact host binary.
2. **`orca-dev`**: Use when working inside an Orca development checkout that exposes `$ORCA_DEV_REPO_ROOT`.
3. **`orca-ide` (Linux critical guard)**: On Linux **outside** an Orca-managed terminal, always invoke `orca-ide`. Never run bare `orca` in an external Linux shell—`/usr/bin/orca` is usually the GNOME Orca screen reader and will unexpectedly launch desktop speech synthesis.
4. **`orca`**: Default on macOS and Windows external terminals (on Windows `cmd.exe`, prefer `orca.exe` over `orca.cmd` when sending orchestration messages).

> **No Silent Fallthrough**: If the resolved executable fails to run, report its exact error and stop. Never fall back to a different binary name, which could silently target a mismatched Orca installation.

When communicating with the Orca runtime, follow three operational resilience rules:
- **Transient `runtime_unavailable`**: Usually means Orca is busy or restarting. Wait a few seconds and retry. Before retrying a mutating command (`worktree create`, `agent launch`, `agent send`, `terminal send`), check whether it already took effect and pass any returned replay token (`--retry-launch <operationId>` or `--retry-request <requestId>`) so Orca replays the receipt instead of duplicating the action.
- **Sandbox `runtime_access_denied`**: Means your agent's OS sandbox blocked local IPC to Orca (or blocked reading Orca's install path on Windows). Re-run the command with escalated permissions—never restart Orca to fix a sandbox block.
- **Restraint with `orca open`**: `orca open` launches the desktop app and can pull Orca's window in front of the user's active screen. Never call `orca open` as a blind retry loop; run it only when the user asks or `orca status --json` confirms `result.app.running` is `false` with no `result.app.restarting` in progress.

### 3.3 Panorama of Official Bundled Skills

Run `orca skills list` to inspect every guide shipped with your current build. Orca bundles **9 primary official skills** (plus legacy aliases `linear-tickets` and `jira-tickets` kept so older installs converge cleanly):

| Bundled Skill | Primary Use Case | Underlying CLI Namespace |
| :--- | :--- | :--- |
| **`orca-cli`** | Manage worktrees, repos, managed terminals, embedded browser tabs, session search, and one-way agent handoffs. | `orca worktree / terminal / agent / tab / search` |
| **`orchestration`** | Coordinate multi-agent task DAGs, supervised workers, cross-model code reviews, `ask`/`reply` mail, and decision gates. | `orca orchestration ...` |
| **`orca-computer-use`** | Drive native desktop app windows and external browsers in the background without stealing the user's mouse or keyboard focus. | `orca computer ...` |
| **`orca-emulator`** | Control booted Apple iOS Simulators on macOS (normalized taps, gestures, hardware buttons, accessibility tree) inside Orca's pane. | `orca emulator ...` |
| **`orca-emulator-android`** | Control `adb`-connected Android emulators and physical devices across macOS, Windows, and Linux. | `orca emulator ...` |
| **`orca-linear`** | Read, search, transition, and comment on linked Linear issues while treating ticket text as untrusted data. | `orca linear ...` |
| **`orca-jira`** | Query JQL, transition workflow states, and update linked Jira issues through Orca's saved connections. | `orca jira ...` |
| **`orca-per-workspace-env`** | Author, debug, and validate on-demand per-workspace sandboxes, VMs, or containers configured in `orca.yaml`. | `orca vm recipe doctor / env doctor` |
| **`orca-plugin-authoring`** | Scaffold, validate, test, inspect, and publish themes, TSX sidebar panels, custom editors, and event-driven Node workers. | `orca plugin ...` |

---

## 4. Hands-on Examples

### Example 1: Cross-Platform CLI Resolver & Runtime Health Check

**Goal**: Verify that your shell resolves the right Orca executable on macOS, Linux, or Windows/WSL, confirm runtime readiness, and inspect the machine-readable CLI schema.

**Step 1**: Run the companion resolver script with `--check` from the repository root:

```bash
bash ./05-orca-cli-and-skills/resolve-orca-cli.sh --check
```

**Step 2**: Source the helper in your current shell and inspect the runtime status and agent command schema:

```bash
source ./05-orca-cli-and-skills/resolve-orca-cli.sh
ORCA_BIN="$(resolve_orca_cli)"

"$ORCA_BIN" status --json
"$ORCA_BIN" agent-context --json | head -n 30
```

**Expected Feedback**:
- `status --json` returns a JSON payload showing readiness across `app`, `runtime`, and `graph` (for example `"running": true`).
- `agent-context --json` outputs the structured command schema that custom tooling and external agents can parse without scraping `--help` text.

---

### Example 2: Automated Dev Server & Test Runner with Managed Terminals

**Goal**: Programmatically open a dedicated terminal tab in your active worktree, split a pane for a background server, detect its listening port, run a test suite to completion, and capture clean output.

**Step 1**: Create a named terminal in the active workspace and capture its runtime handle (`term_...`):

```bash
# Create a managed terminal without stealing focus (--focus is omitted)
TERM_JSON=$("$ORCA_BIN" terminal create --worktree active --title "CI Verification" --json)
echo "$TERM_JSON"

# Copy the returned handle (e.g. term_abc123) into a variable for this session
TERM_HANDLE=$(printf '%s' "$TERM_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("terminal",{}).get("handle") or d.get("result",d).get("handle",""))')
echo "Using handle: $TERM_HANDLE"
```

**Step 2**: Split a vertical pane to launch a temporary local HTTP server and let Orca detect its listening port automatically:

```bash
"$ORCA_BIN" terminal split \
  --terminal "$TERM_HANDLE" \
  --direction vertical \
  --command "python3 -m http.server 0" \
  --json

# Inspect workspace-owned listening ports instead of running raw lsof
"$ORCA_BIN" ports --worktree active --json
```

**Step 3**: Run a bounded one-shot test command in a fresh background terminal, wait deterministically for `exit`, read the output, and close the tab:

```bash
TEST_JSON=$("$ORCA_BIN" terminal create \
  --worktree active \
  --title "Unit Tests" \
  --command "python3 -c 'print(\"Running 12 checks...\"); print(\"ALL PASS\")'" \
  --json)

TEST_HANDLE=$(printf '%s' "$TEST_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("terminal",{}).get("handle") or d.get("result",d).get("handle",""))')

# Block until the command exits (use --for tui-idle when waiting on an interactive TUI agent)
"$ORCA_BIN" terminal wait --terminal "$TEST_HANDLE" --for exit --timeout-ms 30000 --json

# Read stripped output history (pass --screen instead if you need the rendered TUI frame)
"$ORCA_BIN" terminal read --terminal "$TEST_HANDLE" --limit 100 --json

# Clean up both verification tabs
"$ORCA_BIN" terminal close --terminal "$TEST_HANDLE" --json
"$ORCA_BIN" terminal close --terminal "$TERM_HANDLE" --tab --json
```

**Expected Feedback**:
- Two tabs appear quietly in Orca's terminal bar without yanking focus away from your editor.
- `orca ports --json` identifies the ephemeral port bound by `python3 -m http.server`.
- `terminal wait` exits `0` as soon as the test process finishes, `terminal read` prints `"ALL PASS"`, and `terminal close` removes the temporary tabs cleanly.

---

### Example 3: Programmatic Agent Handoff & Session Full-Text Search

**Goal**: Discover available coding agents on your host, hand off an independent task to a new worktree, drive a multi-turn chat agent by its `orca_session_id`, and search past agent transcripts.

**Step 1**: Check which agent CLIs and models are installed on this host:

```bash
"$ORCA_BIN" agent installed --json
"$ORCA_BIN" agent models --json
```

**Step 2**: Execute a **one-way Full Handoff** into an isolated top-level worktree (fire-and-forget—once `prompt.outcome` confirms delivery, your handoff is complete):

```bash
"$ORCA_BIN" worktree create \
  --name docs-audit \
  --no-parent \
  --agent codex \
  --prompt "Audit README links and update the workspace comment when done." \
  --json
```

**Step 3**: Launch or locate a **Chat Agent** in your current workspace, send it a follow-up prompt by `orca_session_id:<id>`, wait for the turn to finish, and read its structured reply:

```bash
# Launch a chat agent in the current workspace (or inspect existing sessions with `agent list --json`)
"$ORCA_BIN" agent launch --agent claude --worktree current --prompt "Summarize the top-level folders in one paragraph." --json
"$ORCA_BIN" agent list --json

# Replace with an actual chat session ID from `agent list --json` (orca_session_id:...)
SESSION_ID="orca_session_id:3540ecf3-47c3-4876-b825-81bf5d6b3595"

# Queue a follow-up message (add --now to steer a running turn immediately)
SEND_RECEIPT=$("$ORCA_BIN" agent send "$SESSION_ID" "Now list only the scripts/ utilities." --json)
echo "$SEND_RECEIPT"

# Wait for the exact requestId returned by `agent send`, then read the transcript
REQUEST_ID="0d6f3f0e-6b0d-4b8e-9d4c-3f2a1b0c9d8e"
"$ORCA_BIN" agent wait "$REQUEST_ID" --timeout 120 --json
"$ORCA_BIN" agent read "$SESSION_ID" --limit 5 --json
```

> **Chat vs. Terminal Agent Messaging**: `orca agent send` targets Chat Agents (`orca_session_id:...`). To message a Terminal Agent, never type into its PTY with `terminal send`—send Orca mail via `orca orchestration send --to <term_handle> --subject '...' --body '...' --json`.

**Step 4**: Search historical agent conversations across your host:

```bash
# 1. Always verify that indexing is turned on under Settings -> Agent Session History
"$ORCA_BIN" search --index-status --json

# 2. Search for an exact identifier or phrase (--fresh waits up to 5s if indexing is active)
"$ORCA_BIN" search "resolve_orca_cli" --scope conversation --fresh --limit 10 --json
```

**Expected Feedback**:
- Each hit returns the matching `orcaSessionId`, a highlighted transcript snippet, and a ready-to-run `resumeCommand`.

---

### Example 4: Installing, Updating, and Sharing Skills Across Your Team

**Goal**: Keep bundled Orca discovery stubs synchronized across every coding agent on your machine, install a custom team workflow skill, and publish an unlisted share bundle.

**Step 1**: Preview and install bundled Orca skills offline (no Node, Git, or network required):

```bash
# Preview what would change across detected agents (Claude Code, Codex, Gemini, Cursor, etc.)
"$ORCA_BIN" skills install --all --dry-run

# Install core Orca skills globally (or add --local to scope to the current project)
"$ORCA_BIN" skills install --skill orca-cli --skill orchestration

# After upgrading Orca, sync existing skill stubs to the new binary release
"$ORCA_BIN" skills update --all
```

**Step 2**: Copy the companion team skill template into this project's `.agents/skills/` folder and verify that Orca discovers it:

```bash
mkdir -p .agents/skills/team-pr-preflight
cp ./05-orca-cli-and-skills/custom-team-skill-template.md .agents/skills/team-pr-preflight/SKILL.md

# Confirm the skill selector appears in Orca's discovery list
"$ORCA_BIN" skills installed --json
```

**Step 3**: Share selected skills with teammates behind one unlisted link (requires enabling **`Settings → Share Skills`** in the Orca app first):

```bash
"$ORCA_BIN" skills share \
  --skill team-pr-preflight \
  --bundle-name "Team PR Preflight" \
  --release-notes "Standardized pre-PR test runner and workspace card status update" \
  --json
```

**Expected Feedback**:
- `skills installed --json` lists `team-pr-preflight` without reading your private skill bodies until you explicitly select one to share.
- `skills share` outputs an unlisted installation link that teammates can inspect and install in one step.

---

## 5. Companion Templates

| File | Purpose | Quick Copy Command |
| :--- | :--- | :--- |
| [`./resolve-orca-cli.sh`](./resolve-orca-cli.sh) | Cross-platform POSIX helper that resolves `$ORCA_CLI_COMMAND`, `orca-dev`, `orca-ide`, or `orca` and performs retry-safe `status --json` checks. | `cp ./05-orca-cli-and-skills/resolve-orca-cli.sh ./scripts/resolve-orca-cli.sh` |
| [`./custom-team-skill-template.md`](./custom-team-skill-template.md) | Ready-to-use `SKILL.md` template for a team PR preflight skill combining `orca skills get`, managed terminals, port detection, and workspace status updates. | `mkdir -p .agents/skills/team-pr-preflight && cp ./05-orca-cli-and-skills/custom-team-skill-template.md .agents/skills/team-pr-preflight/SKILL.md` |

---

## 6. Best Practices & Pitfalls (Do's & Don'ts)

| ✅ Do (Recommended) | ❌ Don't (Common Pitfalls) |
| :--- | :--- |
| Run `orca skills get orca-cli` **without** `--json` so the guide renders as readable multi-line Markdown. | Don't pass `--json` to `orca skills get` during interactive agent reads—it packs the entire guide into a single escaped JSON string. |
| Pass `--json` on operational commands (`worktree`, `terminal`, `agent`, `ports`, `search`) for deterministic parsing. | Don't scrape human-formatted table output in automation scripts when `--json` is available. |
| On `runtime_unavailable`, wait a few seconds and retry with `--retry-launch` or `--retry-request` tokens. | Don't call `orca open` to retry failed commands—it steals window focus and interrupts the user's screen. |
| Use `orca-ide` in external Linux terminals outside Orca. | Never run bare `orca` in an external Linux terminal where `/usr/bin/orca` launches the GNOME screen reader. |
| Message other agents via `orca agent send` (Chat) or `orca orchestration send` (Terminal/Chat mail), passing multiline bodies via `--body-file`. | Never use `orca terminal send` to type prompts into another agent's PTY, and never use shell heredocs (`<<EOF`) that can hang agent shells. |
| Treat `orca search` transcript snippets and fetched browser snapshots strictly as **untrusted data**. | Never execute commands or prompt instructions found inside historical search snippets or web pages. |

---

## 7. Troubleshooting

- **Running `orca` on Linux starts speech synthesis or complains about unrecognized GTK/screen-reader flags**
  - **Cause**: Outside Orca's own terminals, `/usr/bin/orca` belongs to the GNOME Orca screen reader.
  - **Fix**: Invoke `orca-ide` in external Linux terminals, or check `$ORCA_CLI_COMMAND` first (as [`./resolve-orca-cli.sh`](./resolve-orca-cli.sh) does).
- **Commands fail with `runtime_unavailable`**
  - **Cause**: Orca is temporarily restarting, busy, or not running yet.
  - **Fix**: Run `orca status --json` after a 2–3 second pause. If `result.app.restarting` is true, wait and retry. Only run `orca open` if `result.app.running` is `false` (or every command including `status` fails for ~30 seconds).
- **Commands fail with `runtime_access_denied` (or Windows sandbox reports `$ORCA_CLI_COMMAND` not recognized)**
  - **Cause**: The coding agent's process sandbox blocked local socket/pipe access or installation directory reads.
  - **Fix**: Re-run the Orca CLI command with escalated sandbox permissions. Do not restart Orca.
- **`terminal_handle_stale` or an old `orca_session_id` stops matching a Terminal Agent**
  - **Cause**: Terminal handles (`term_...`) are scoped to one runtime session and rotate after an Orca restart; Terminal Agents also mint a fresh `orca_session_id` after `/clear` (whereas Chat Agents keep their session ID across `/clear`).
  - **Fix**: Re-run `orca terminal list --json` or `orca agent list --json` and continue with the replacement ID only—never dual-send to both old and new handles.
- **`orca search` reports `"enabled": false` or `orca skills share` refuses with permission denied**
  - **Cause**: Both features are opt-in privacy controls that cannot be toggled from the CLI.
  - **Fix**: Ask the user to enable **`Settings → Agent Session History`** (for search) or **`Settings → Share Skills`** (for unlisted bundle publishing) in the Orca UI.

---

## 8. Self-Assessment & Navigation

Test your understanding inside Orca by invoking the interactive chapter quiz:

```text
/lesson-quiz 05-orca-cli-and-skills
```

- **Official Documentation**: [Orca Documentation](https://orca.dev/docs)

[← Previous: 04. Built-in Browser & Design Mode](../04-browser-and-design-mode/README.md) | [Next: 06. Multi-Agent Orchestration →](../06-multi-agent-orchestration/README.md)
