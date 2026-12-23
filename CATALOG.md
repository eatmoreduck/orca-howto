🌐 **English** | [简体中文](zh/CATALOG.md)

# Copy-Paste Template & Asset Catalog

> Every chapter in **Orca How-To** ships ready-to-use configurations, shell scripts, Bot memory files, or prompt playbooks. Copy them straight into your own repositories.

---

## 1. Interactive Companion Skills (Run Inside Orca)

| Skill | File | How to Use |
| :--- | :--- | :--- |
| **Placement Self-Assessment** | [`.agents/skills/self-assessment/SKILL.md`](.agents/skills/self-assessment/SKILL.md) | Open this repo in Orca and ask `/self-assessment` to get a tailored learning path. |
| **Chapter Mastery Quiz** | [`.agents/skills/lesson-quiz/SKILL.md`](.agents/skills/lesson-quiz/SKILL.md) | Run `/lesson-quiz 02-parallel-worktrees` (or any chapter number) after reading. |

---

## 2. Chapter-by-Chapter Copy-Paste Assets

### 01 — Quickstart & Mental Model
- [`01-quickstart-and-mental-model/first-session-prompts.md`](01-quickstart-and-mental-model/first-session-prompts.md) — High-signal prompts for architecture mapping, low-risk refactoring, and test coverage on day one.
- [`01-quickstart-and-mental-model/multi-account-switch.sh`](01-quickstart-and-mental-model/multi-account-switch.sh) — Inspect managed BYO accounts and hot-switch your active Claude/Codex account via CLI.

### 02 — Parallel Worktrees
- [`02-parallel-worktrees/orca.yaml`](02-parallel-worktrees/orca.yaml) — Drop-in project worktree lifecycle hook config (env symlinking, fast dependency bootstrap).
- [`02-parallel-worktrees/race-three-agents.sh`](02-parallel-worktrees/race-three-agents.sh) — Spawn three isolated worktrees in parallel to benchmark competing agent implementations.
- [`02-parallel-worktrees/cleanup-checklist.md`](02-parallel-worktrees/cleanup-checklist.md) — Naming conventions and `orca workspace cleanup` rules to keep disk usage lean.

### 03 — Review AI Diff & Git Loop
- [`03-review-diff-and-git/diff-review-prompts.md`](03-review-diff-and-git/diff-review-prompts.md) — Surgical line-level diff annotation templates and pre-PR security review prompts.
- [`03-review-diff-and-git/fix-failing-ci-workflow.md`](03-review-diff-and-git/fix-failing-ci-workflow.md) — Repeatable workflow for linking PRs/tickets (`orca reference`) and closing failing CI loops.

### 04 — Built-in Browser & Design Mode
- [`04-browser-and-design-mode/design-mode-ui-prompts.md`](04-browser-and-design-mode/design-mode-ui-prompts.md) — Pixel-accurate UI polish, dark-mode parity, and accessibility prompts paired with Design Mode element picks.
- [`04-browser-and-design-mode/smoke-test-browser.sh`](04-browser-and-design-mode/smoke-test-browser.sh) — Scripted local web-app smoke check using `orca tab`, `snapshot`, `set media`, and `screenshot`.

### 05 — Orca CLI & Built-in Skills
- [`05-orca-cli-and-skills/resolve-orca-cli.sh`](05-orca-cli-and-skills/resolve-orca-cli.sh) — Cross-platform shell helper that safely resolves `$ORCA_CLI_COMMAND`, `orca`, or Linux `orca-ide`.
- [`05-orca-cli-and-skills/custom-team-skill-template.md`](05-orca-cli-and-skills/custom-team-skill-template.md) — Standard `SKILL.md` skeleton for packaging and sharing team workflows with `orca skills share`.

### 06 — Multi-Agent Orchestration
- [`06-multi-agent-orchestration/coordinator-playbook.md`](06-multi-agent-orchestration/coordinator-playbook.md) — Ready-to-paste Coordinator brief for task decomposition and cross-model adversarial review.
- [`06-multi-agent-orchestration/fanout-review-dag.sh`](06-multi-agent-orchestration/fanout-review-dag.sh) — End-to-end CLI script creating an orchestration Run, Tasks, Supervised Workers, and Decision Gates.

### 07 — Orca Bots & Automations
- [`07-orca-bots-and-automations/SOUL.md`](07-orca-bots-and-automations/SOUL.md) — Production engineering Bot persona, escalation boundaries, and untrusted-input safety rules.
- [`07-orca-bots-and-automations/MEMORY.md`](07-orca-bots-and-automations/MEMORY.md) — Structured Markdown memory template for repo conventions, service owners, and recurring runbooks.
- [`07-orca-bots-and-automations/daily-triage-automation.sh`](07-orca-bots-and-automations/daily-triage-automation.sh) — Create and test a weekday morning triage schedule via `orca automations`.

### 08 — Remote Runtime, SSH & Mobile
- [`08-remote-ssh-and-mobile/orca-serve-headless.sh`](08-remote-ssh-and-mobile/orca-serve-headless.sh) — Supervised headless `orca serve` launcher with public-bind protection and mobile pairing.
- [`08-remote-ssh-and-mobile/per-workspace-orca.yaml`](08-remote-ssh-and-mobile/per-workspace-orca.yaml) — `environmentRecipes` template validated with `orca vm recipe doctor` for disposable cloud sandboxes.

### 09 — Background Computer Use & Emulators
- [`09-computer-use-and-emulators/desktop-gui-verification.sh`](09-computer-use-and-emulators/desktop-gui-verification.sh) — Non-intrusive background desktop window inspection script using `orca computer`.
- [`09-computer-use-and-emulators/mobile-emulator-smoke.sh`](09-computer-use-and-emulators/mobile-emulator-smoke.sh) — Live iOS Simulator / Android Emulator attachment, tap, text entry, and rotation test script.

### 10 — Plugins & MCP Extensions
- [`10-plugins-and-extensions/orca-plugin.json`](10-plugins-and-extensions/orca-plugin.json) — Reference plugin manifest declaring commands, panels, and worker entrypoints.
- [`10-plugins-and-extensions/plugin-dev-loop.sh`](10-plugins-and-extensions/plugin-dev-loop.sh) — One-command validation, headless panel rendering check, and hot-reload watcher script.

---

[← Back to Guide Home](README.md) | [Quick Reference →](QUICK_REFERENCE.md)
