🌐 **English** | [简体中文](zh/QUICK_REFERENCE.md)

# Orca One-Page Quick Reference

> **Verified against Orca `v1.4.320`**. Bookmark this page for instant CLI & workflow lookup.

---

## 1. Resolving the `orca` Executable Safely

| Environment | Executable to Run | Critical Rule |
| :--- | :--- | :--- |
| **Inside Orca Terminals / Agent Chats** | `"${ORCA_CLI_COMMAND:-orca}"` | Orca injects the exact version-matched binary path automatically. |
| **macOS / Windows External Terminal** | `orca` | Install on macOS via `brew install --cask stablyai/orca/orca` (never bare `orca`). |
| **Linux External Terminal** | **`orca-ide`** | **Never run bare `orca`** outside Orca on Linux (`/usr/bin/orca` starts the GNOME screen reader). |

---

## 2. Runtime, Accounts & Skills

```bash
# Check app, runtime, and graph readiness (prefer --json for scripting)
orca status --json

# Launch Orca only when status confirms app.running is false
orca open --json

# Manage BYO agent accounts (Claude Code, Codex, etc.) and hot-switch active account
orca account list --json
orca account add --agent claude --json
orca account select --agent claude --account <id|email|system> --json

# Inspect and load version-matched built-in skill guides (run `skills get` WITHOUT --json)
orca skills list
orca skills get orca-cli
orca skills install
orca skills update
```

---

## 3. Repos, Parallel Worktrees & Disk Cleanup

```bash
# Register a local repository and set default base branch
orca repo add /path/to/repo --json
orca repo list --json
orca repo set-base-ref --repo <selector> --ref origin/main --json

# Create an isolated worktree and immediately launch an agent with a prompt
orca worktree create --name feat-billing --agent claude --prompt "Implement Stripe webhook verification" --json
orca worktree list --json
orca worktree current --json
orca worktree ps --json
orca ports --json
orca worktree rm <selector> --json

# Preview and run automated stale-workspace cleanup
orca workspace cleanup rules --json
orca workspace cleanup preview --json
orca workspace cleanup run --json
```

---

## 4. Files, AI Diff Review & Issue References

```bash
# Open files or changed diffs directly in Orca tabs without stealing focus (add --focus to jump)
orca file open path/to/file.ts --json
orca file diff path/to/file.ts --json
orca file open-changed --json

# Attach and query linked GitHub PRs, Linear tickets, or Jira issues
orca reference add https://github.com/org/repo/pull/42 --json
orca reference list --json
orca reference find PROJ-123 --json
```

---

## 5. Terminals, Agent Sessions & Full-Text Search

```bash
# Manage WebGL split terminals programmatically
orca terminal create --json
orca terminal send --terminal <id> --input "npm test\n" --json
orca terminal wait --terminal <id> --condition exit --json
orca terminal read --terminal <id> --json

# Launch, message, and read chat/terminal agents
orca agent installed --json
orca agent models --json
orca agent launch --agent codex --prompt "Audit auth middleware" --json
orca agent list --json
orca agent send --session <id> --message "Focus on token expiration edge cases" --json
orca agent wait --session <id> --json
orca agent read --session <id> --json

# Full-text search across historical agent conversations
orca search "JWT refresh race condition" --scope conversation --json
```

---

## 6. Embedded Browser & Design Mode

```bash
# Manage browser tabs and isolated session profiles
orca tab create --url http://localhost:3000 --json
orca tab list --json
orca tab profile create --name staging-admin --json
orca tab profile set --profile staging-admin --json

# Inspect accessibility tree (@e1, @e2...), interact, emulate devices/themes, and screenshot
orca snapshot --json
orca click --element @e1 --json
orca fill --element @e2 --value "test@example.com" --json
orca set media --color-scheme dark --json
orca set device --name "iPhone 12" --json
orca screenshot --format png --json
```

---

## 7. Multi-Agent Orchestration

```bash
# Coordinator lifecycle: create Run -> create Tasks -> dispatch Supervised Workers -> release
orca orchestration run-create --json
orca orchestration task-create --title "Implement API" --json
orca orchestration worker-start --task <task-id> --agent claude --json
orca orchestration worker-list --json
orca orchestration worker-read --worker <id> --json
orca orchestration check --json
orca orchestration gate-create --task <task-id> --reason "Approve DB schema migration" --json
orca orchestration gate-resolve --gate <gate-id> --decision approve --json
orca orchestration worker-release --worker <id> --json
```

---

## 8. Bots, Connectors & Scheduled Automations

```bash
# Check bot connectors (Slack, Google Gmail/Calendar/Drive/Docs/Sheets, Linear, Jira)
orca bot connectors --json
orca google status --json
orca slack find --name "#eng-alerts" --json

# Manage scheduled cron automations
orca automations list --json
orca automations create --help
orca automations run <id> --json
orca automations runs --json
```

---

## 9. Remote Headless Runtime, Background Computer Use & Plugins

```bash
# Headless server & remote environment pairing
orca serve --refuse-public --mobile-pairing --supervise
orca environment add --name dev-box --pairing-code <code> --json
orca vm recipe doctor --json

# Background native desktop GUI control (runs in background on macOS without stealing focus!)
orca computer capabilities --json
orca computer list-windows --app com.google.Chrome --json
orca computer get-app-state --app com.google.Chrome --query "Submit" --json
orca computer set-value --app com.google.Chrome --element-index 42 --value "hello" --json
orca computer click --app com.google.Chrome --element-index 43 --json

# iOS Simulator & Android Emulator live pane control
orca emulator list --json
orca emulator attach <device> --json
orca emulator tap 0.5 0.3 --json

# Plugin scaffolding, validation, hot-reload dev loop, and panel rendering check
orca plugin create my-orca-plugin
orca plugin types --path ./my-orca-plugin
orca plugin validate ./my-orca-plugin --json
orca plugin check ./my-orca-plugin --json
orca plugin dev watch ./my-orca-plugin
```

---

[← Back to Guide Home](README.md) | [View Template Catalog →](CATALOG.md)
