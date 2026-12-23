🌐 **English** | [简体中文](../zh/01-quickstart-and-mental-model/README.md)

# 01. Quickstart & Core Mental Model

> Stop babysitting a single terminal tab inside a traditional code editor. Set up Orca, connect your existing AI coding subscriptions with zero token markup, and ship your first task across native Chat UI and WebGL split terminals in 15 minutes.
>
> **Level**: Beginner | **Estimated Time**: 30 min | **Prerequisites**: None | **Verified on**: Orca v1.4.320

---

## Quick Reference

| Action | UI Path / Command | Notes |
| --- | --- | --- |
| Install on macOS | `brew install --cask stablyai/orca/orca` | Always include the `stablyai/orca/orca` tap; **never** run bare `brew install orca` |
| Install on Windows / Linux | Download from `https://orca.dev` | Official desktop installers & packages |
| Resolve CLI inside Orca | `"${ORCA_CLI_COMMAND:-orca}"` | Orca exports `ORCA_CLI_COMMAND` inside managed chats and terminals |
| Resolve CLI on Linux (external shell) | `orca-ide` | **Critical**: bare `orca` outside Orca on Linux launches the GNOME screen reader (`/usr/bin/orca`) |
| Launch app & wait for runtime | `orca open` | Starts Orca and waits until the local runtime graph is reachable |
| Check runtime readiness | `orca status --json` | Inspects app, runtime, graph health, and active `caller.orcaSessionId` |
| Register a local project | `orca repo add --path /abs/path/to/repo` | Defaults to `--kind git`; pass `--kind folder` for plain directories |
| List detected agent CLIs | `orca agent installed --json` | Prints valid `--agent` IDs (`claude`, `codex`, `antigravity`, `opencode`, etc.) |
| Add a managed subscription account | `orca account add --agent claude` | Supports `claude`, `codex`, `opencode`, `devin`; save Antigravity via `Settings > AI Provider Accounts` |
| List & hot-switch accounts | `orca account list` / `orca account select --agent claude --account <id>` | Switch between personal, work, or `system` logins for new launches |
| Start an agent in current workspace | `orca agent launch --agent claude --prompt "..."` | Opens as native Chat or CLI terminal based on your preference or `--surface` |

---

## How Orca Works Under the Hood

Traditional editors bolt a single AI chat sidebar onto a single working tree. Orca turns that model upside down: it acts as a unified **Agent IDE & Runtime** sitting on top of the CLI agents and subscriptions you already pay for, coordinating isolated workspaces, structured chat sessions, and hardware-accelerated terminals in one graph.

```mermaid
flowchart TD
    Dev["Developer (Desktop / SSH / Mobile)"] --> Runtime["Orca Agent IDE & Runtime (orca / orca-ide)"]

    subgraph BYO["BYO AI Subscriptions (Zero Markup, Hot-Swappable)"]
        Claude["Claude Code (Personal / Work)"]
        Codex["Codex (Device Auth / System)"]
        AGY["Antigravity / OpenCode / Devin"]
    end

    Runtime --> BYO

    subgraph Surfaces["Unified Workspace Surfaces"]
        Chat["Native Chat UI (File Drop, Diffs, Approvals)"]
        Term["Ghostty-Grade WebGL Split Terminals (TUI Agents & Dev Servers)"]
        Browser["Embedded Worktree Browser & Diff Reviewer"]
    end

    BYO --> Chat
    BYO --> Term
    Chat <-->|"Shared Session Graph (orca_session_id)"| Term
    Term --> Browser
```

---

## Core Concepts

### 1. Why an Agent IDE Instead of a Single Editor Terminal?

When you run a CLI coding agent inside a conventional editor's integrated terminal, you quickly hit three walls:

1. **Context Thrashing**: One agent edits files while you try to run tests or review diffs in the same directory.
2. **Blind Multiplexing**: Once you open three terminal tabs, you lose track of which agent is waiting for permission, which one finished, and which dev server owns port `3000`.
3. **Rigid Surface Lock-In**: Pure TUI terminals make image drag-and-drop or inline diff review clunky, while pure GUI wrappers hide the raw shell when you need to inspect logs or run interactive REPLs.

Orca tracks every repository, Git worktree, chat tab, terminal pane, and embedded browser tab in a **live runtime graph** that both you and your agents can query via the `orca` CLI.

### 2. BYO Subscriptions: Zero Markup & Hot-Swappable Accounts

Orca does **not** lock you into a proprietary model proxy or charge per-token markups. It follows a strict **Bring Your Own (BYO)** architecture:

- **Use the tools you already trust**: Any agent CLI installed on your host (`claude`, `codex`, `antigravity`, `opencode`, `devin`) plugs straight into Orca.
- **Multi-account hot-switching**: Register both your personal subscription and your team/work account on the same machine with `orca account add`. When one subscription hits a rate limit, switch the active account via the bottom status bar or `orca account select`—every new agent launch immediately picks up the selected credentials without logging out your system shell.
- **Clean fallback to `system`**: Passing `--account system` tells Orca to use the provider's own native login outside Orca's managed profile store (note: Antigravity manages profiles explicitly via `Settings > AI Provider Accounts` rather than a `system` default).

### 3. Native Chat UI vs. WebGL Split Terminals

In Orca, you never have to choose permanently between a polished GUI and a raw terminal:

- **Native Chat Surface (`--surface chat`)**: Ideal for architectural planning, dragging screenshots or files into prompts, reading clean Markdown responses, and reviewing structured tool calls.
- **WebGL Split Terminal Surface (`--surface terminal`)**: Powered by a Ghostty-grade WebGL renderer for crisp, zero-lag TUI interaction, horizontal/vertical pane splitting, live dev servers, and test watchers.
- **Unified Session Identity**: Every active agent—whether running in a Chat tab or a Terminal pane—receives a canonical `orca_session_id:<id>`. You can list all live sessions with `orca agent list --json` and inspect their transcripts with `orca agent read <id> --json`.

---

## Hands-on Walkthroughs

### Exercise 1: Install Orca and Verify the Runtime

Install Orca for your platform and confirm the CLI talks to the running desktop runtime.

**Step 1 — Install the desktop app:**

```bash
# macOS (Homebrew Cask — must specify the full stablyai/orca/orca tap)
brew install --cask stablyai/orca/orca
```

> On Windows or Linux, download the installer from `https://orca.dev` and complete standard installation.

**Step 2 — Resolve the right CLI binary for your shell:**

- Inside any Orca-managed terminal or chat, Orca automatically sets `$ORCA_CLI_COMMAND`.
- In an external macOS or Windows terminal, run `orca`.
- In an **external Linux terminal**, always run `orca-ide` (running bare `orca` on Linux invokes `/usr/bin/orca`, the GNOME screen reader).

**Step 3 — Start Orca and verify runtime + installed agents:**

```bash
# Launch Orca and wait until the local runtime is reachable (macOS/Windows example)
orca open

# Verify app, runtime, and graph readiness
orca status --json

# Check which coding agent CLIs Orca detected on your machine
orca agent installed --json
```

**Expected output (`orca agent installed --json`):** You will see a JSON list of detected agent providers (such as `claude` or `codex`), their executable status, and `"default": true` on your primary agent.

### Exercise 2: Register Your First Repository and Explore the Workspace

Bring an existing Git repository (or this `orca-howto` playbook itself!) into Orca from the command line.

```bash
# Register your current Git repository with Orca
orca repo add --path "$(pwd)" --json

# Confirm the repository appears in Orca's registry
orca repo list --json
```

Switch to the Orca window and take a 60-second tour of the four core zones:

1. **Left Sidebar (Workspaces & Repos)**: Lists registered repositories, active worktrees, unread indicators, and live agent status badges.
2. **Center Stage (Tabs)**: Hosts your Native Chat tabs, code editor tabs, and side-by-side Diff views.
3. **Terminal Dock / Split Panes**: Runs WebGL-accelerated shell panes and TUI agents scoped to the active workspace directory.
4. **Status Bar (Bottom)**: Displays active account selectors, detected listening ports, and quick toggles for `Chat | CLI` launch defaults.

### Exercise 3: Add and Hot-Switch Multiple Claude / Codex Accounts

If you juggle a personal subscription alongside a company account, configure both once so you never hit a midday quota wall.

```bash
# 1. Sign in to an additional Claude account (tip: use an incognito browser window when OAuth opens)
orca account add --agent claude

# 2. Sign in to a Codex account (uses device authorization code flow)
orca account add --agent codex

# 3. Inspect all registered accounts and their IDs / emails
orca account list --json
```

Now switch which account future agent launches will use:

```bash
# Route new Claude launches to your work account (accepts ID, unique email, or label)
orca account select --agent claude --account dev@company.example --json

# Fall back to the system-wide CLI login outside Orca whenever needed
orca account select --agent codex --account system --json
```

You can also use the companion [`multi-account-switch.sh`](./multi-account-switch.sh) script in this chapter for one-command inspection and switching.

### Exercise 4: Run Your First 15-Minute Task Across Chat UI and Split Terminals

Let's combine a **Native Chat agent** for read-only codebase discovery with a **split WebGL terminal** running live verification commands in the exact same workspace.

**Step 1 — Launch an architecture scan in a Native Chat tab:**

```bash
orca agent launch \
  --agent claude \
  --surface chat \
  --focus \
  --prompt "Map this repository's top-level architecture in 5 bullet points: entrypoints, core modules, build/test commands, and one quick-win cleanup opportunity. Do not edit files yet." \
  --json
```

Orca focuses the new Chat tab and streams the structured architectural summary.

**Step 2 — Open a split WebGL terminal alongside your work:**

```bash
# Create a managed terminal tab in the active workspace
orca terminal create \
  --worktree active \
  --title "Test Runner" \
  --focus \
  --json

# Split the active terminal vertically (left/right) to monitor git status or logs
orca terminal split \
  --direction vertical \
  --command "git status" \
  --json
```

**Step 3 — Ask the Chat agent to make a small, safe improvement and inspect the diff:**

In your open Chat tab, reply: *"Great—apply that quick-win cleanup now and run the test suite to verify."* Once the agent finishes editing, open all modified files directly as diff tabs in Orca:

```bash
orca file open-changed --mode diff --focus --json
```

In under 15 minutes, you have installed Orca, wired up hot-swappable BYO subscriptions, launched a structured Chat session, paired it with split WebGL terminals, and reviewed changed files!

---

## Companion Templates

Copy these ready-to-use assets from this chapter into your own workspace or `~/bin`:

| File | Purpose | Quick Copy / Run Command |
| --- | --- | --- |
| [`first-session-prompts.md`](./first-session-prompts.md) | 3 battle-tested Day-1 prompt cards (Codebase X-Ray, Safe Micro-Refactor, Edge-Case Test Backfill) with matching CLI launch commands | `cp 01-quickstart-and-mental-model/first-session-prompts.md ./` |
| [`multi-account-switch.sh`](./multi-account-switch.sh) | Cross-platform shell helper that safely resolves `$ORCA_CLI_COMMAND` / `orca-ide` / `orca` to list and hot-switch managed accounts | `cp 01-quickstart-and-mental-model/multi-account-switch.sh ~/bin/orca-acct && chmod +x ~/bin/orca-acct` |

---

## Best Practices: Do's & Don'ts

| ✅ Do | ❌ Don't |
| --- | --- |
| Install on macOS with `brew install --cask stablyai/orca/orca` | Run bare `brew install orca` (installs an unrelated package) |
| Check `$ORCA_CLI_COMMAND` first in scripts, and use `orca-ide` in external Linux shells | Run bare `orca` in an external Linux terminal (triggers GNOME's speech screen reader) |
| Pass `--json` when scripting `orca` commands for predictable machine-readable output | Scrape human-formatted terminal tables with fragile `awk` regexes |
| Register backup personal/work accounts via `orca account add` before hitting quota limits | Manually overwrite `~/.claude` or `~/.codex` auth files mid-session |
| Use `orca status --json` to check runtime health quietly in the background | Run `orca open` in retry loops (it steals window focus to the foreground) |

---

## Troubleshooting

### 1. Running `orca` on Linux starts speaking my screen aloud

**Cause**: Outside Orca's own managed terminals, `/usr/bin/orca` on Linux desktop distributions is the **GNOME Orca screen reader**.
**Fix**: Press `Ctrl+C` (or run `killall orca` if speech persists) and use `orca-ide` in external Linux terminals. Inside Orca's built-in terminals, rely on `"${ORCA_CLI_COMMAND:-orca-ide}"`.

### 2. CLI returns `runtime_unavailable`

**Cause**: Orca's background runtime is momentarily busy or restarting after an update.
**Fix**: Wait 3–5 seconds and retry the command (reusing `--retry-launch` or `--retry-request` if an operation ID was printed). **Do not** immediately run `orca open`—that brings the Orca window over your active app. Only run `orca open` if `orca status --json` explicitly reports `result.app.running: false` (with no restart in progress) or if `orca status` fails continuously for ~30 seconds.

### 3. CLI inside an agent session fails with `runtime_access_denied`

**Cause**: The coding agent's execution sandbox blocked local IPC socket access to the Orca runtime.
**Fix**: Approve or re-run the `orca` command with escalated sandbox permissions in your agent harness. Restarting Orca or running `orca open` will not solve a sandbox block.

### 4. `orca account select` rejects an email address

**Cause**: Two managed profiles under the same provider share that email address, making `--account user@example.com` ambiguous.
**Fix**: Run `orca account list --agent claude --json`, copy the exact profile `id` (or unique `label`), and pass `--account <id>` instead.

---

## Self-Check & Next Steps

Opened this repository inside Orca? Test your grasp of the core mental model and CLI resolution rules by running the interactive quiz skill:

```text
/lesson-quiz 01-quickstart-and-mental-model
```

- **Official Documentation**: [Orca Docs](https://orca.dev/docs)

[← Back to Guide Home](../README.md) | [Next: 02. Parallel Worktrees →](../02-parallel-worktrees/README.md)
