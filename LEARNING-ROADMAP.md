🌐 **English** | [简体中文](zh/LEARNING-ROADMAP.md)

# Learning Roadmap

> **Go from first launch to orchestrating a multi-agent fleet in ~10 hours** — structured into three practical milestones with clear checkpoints.

---

## Visual Curriculum Dependency Map

```mermaid
flowchart LR
    subgraph P1["Milestone 1: Core Foundations (~2h)"]
        M01["01. Quickstart & Mental Model (30m)"]
        M02["02. Parallel Worktrees (45m)"]
        M03["03. Review AI Diff & Git (45m)"]
        M01 --> M02 --> M03
    end

    subgraph P2["Milestone 2: Automation & Fleet (~3.5h)"]
        M04["04. Browser & Design Mode (45m)"]
        M05["05. Orca CLI & Skills (1h)"]
        M06["06. Multi-Agent Orchestration (1.5h)"]
        M03 --> M04
        M03 --> M05 --> M06
    end

    subgraph P3["Milestone 3: 24/7 Bots, Remote & Extensions (~5h)"]
        M07["07. Orca Bots & Automations (1.5h)"]
        M08["08. Remote, SSH & Mobile (1h)"]
        M09["09. Computer Use & Emulators (1h)"]
        M10["10. Plugins & MCP Extensions (1.5h)"]
        M06 --> M07 --> M08
        M05 --> M09
        M05 --> M10
    end
```

---

## Find Your Level (2-Minute Self-Check)

If you opened this repository inside Orca, simply type `/self-assessment` in chat for an interactive placement quiz. Otherwise, check the statements that apply to you:

- [ ] I have installed Orca, connected my Claude/Codex accounts, and switched between Chat UI and WebGL split terminals. *(Skip Chapter 01)*
- [ ] I routinely spawn multiple isolated Git worktrees via `orca.yaml` instead of queueing prompts on a single branch. *(Skip Chapter 02)*
- [ ] I annotate specific AI diff lines to request surgical fixes and loop failing CI checks back to my agent. *(Skip Chapter 03)*
- [ ] I use Orca's embedded browser, session profiles, and **Design Mode** to click live DOM elements into agent prompts. *(Skip Chapter 04)*
- [ ] I write shell automations using `"${ORCA_CLI_COMMAND:-orca}"` and load version-matched guides via `orca skills get`. *(Skip Chapter 05)*
- [ ] I coordinate supervised worker agents across tasks and models using `orca orchestration` and decision gates. *(Skip Chapter 06)*

---

## Milestone 1: Core Foundations (~2 Hours)

**Goal**: Stop babysitting one agent in one folder. Run parallel isolated tasks safely and review every line before merging.

| Chapter | Time | Key Deliverable You Will Build |
| :--- | :---: | :--- |
| **[01. Quickstart & Core Mental Model](01-quickstart-and-mental-model/README.md)** | 30 min | Connect BYO subscriptions, switch accounts live, and move one session between Chat UI and Terminal. |
| **[02. Parallel Worktrees & Isolation](02-parallel-worktrees/README.md)** | 45 min | Add `orca.yaml` to your repo, race 3 agents in isolated worktrees, and configure automated disk cleanup. |
| **[03. Reviewing AI Diffs & Git/PR Loop](03-review-diff-and-git/README.md)** | 45 min | Leave line-level diff notes, draft a PR, and feed failing CI checks back to close the merge loop. |

**Milestone 1 Checkpoint**: Run `/lesson-quiz 03-review-diff-and-git` in Orca.

---

## Milestone 2: Automation & Multi-Agent Fleet (~3.25 Hours)

**Goal**: Connect visual UI context, script Orca programmatically, and coordinate multiple specialized worker agents.

| Chapter | Time | Key Deliverable You Will Build |
| :--- | :---: | :--- |
| **[04. Built-in Browser & Design Mode](04-browser-and-design-mode/README.md)** | 45 min | Fix frontend UI pixel-perfectly with Design Mode and automate smoke tests with isolated browser profiles. |
| **[05. Orca CLI Scripting & Built-in Skills](05-orca-cli-and-skills/README.md)** | 1 hr | Script terminals, agent handoffs, session full-text search, and shareable team skills. |
| **[06. Multi-Agent Orchestration](06-multi-agent-orchestration/README.md)** | 1.5 hrs | Dispatch supervised workers across a Task DAG, run cross-model code reviews, and enforce decision gates. |

**Milestone 2 Checkpoint**: Run `/lesson-quiz 06-multi-agent-orchestration` in Orca.

---

## Milestone 3: 24/7 Bots, Remote Compute & Extensions (~5 Hours)

**Goal**: Keep agents working while your laptop sleeps, test native desktop/mobile apps, and customize Orca itself.

| Chapter | Time | Key Deliverable You Will Build |
| :--- | :---: | :--- |
| **[07. Orca Bots & Scheduled Automations](07-orca-bots-and-automations/README.md)** | 1.5 hrs | Configure a Bot with Markdown `SOUL.md` & `MEMORY.md`, connect Slack/Linear/Google, and schedule cron runs. |
| **[08. Remote Runtime, SSH & Mobile App](08-remote-ssh-and-mobile/README.md)** | 1 hr | Run headless `orca serve`, attach SSH worktrees or cloud sandbox recipes, and pair the iOS/Android app. |
| **[09. Background Computer Use & Emulators](09-computer-use-and-emulators/README.md)** | 1 hr | Drive native desktop apps in the background (`orca computer`) and verify iOS/Android simulators live. |
| **[10. Plugins & MCP Extensions](10-plugins-and-extensions/README.md)** | 1.5 hrs | Manage MCP servers and build, hot-reload, validate, and ship a custom `orca-plugin.json` extension. |

**Final Graduation Checkpoint**: Run `/lesson-quiz 10-plugins-and-extensions` in Orca.

---

[← Back to Guide Home](README.md) | [Start Chapter 01: Quickstart & Mental Model →](01-quickstart-and-mental-model/README.md)
