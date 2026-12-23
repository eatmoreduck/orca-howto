🌐 **English** | [简体中文](zh/README.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo/orca-howto-logo-dark.svg">
  <img alt="Orca How-To" src="assets/logo/orca-howto-logo.svg" width="640">
</picture>

# Orca How-To

> **A visual, example-driven playbook to master [Orca (`stablyai/orca`)](https://github.com/stablyai/orca)** — from your first 15-minute parallel worktree to multi-agent orchestration, 24/7 Markdown-powered Bots, Design Mode, background Computer Use, and custom plugins.

[![Read Online](https://img.shields.io/badge/%F0%9F%93%96%20Read%20Online-orca.eatmoreduck.com-0F172A?style=flat-square)](https://orca.eatmoreduck.com)
[![Orca Verified](https://img.shields.io/badge/Orca-v1.4.320%2B-0284C7?style=flat-square)](https://github.com/stablyai/orca)
[![Modules](https://img.shields.io/badge/Modules-10%20Progressive%20Chapters-0EA5E9?style=flat-square)](LEARNING-ROADMAP.md)
[![Bilingual](https://img.shields.io/badge/Language-English%20%7C%20%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87-10B981?style=flat-square)](zh/README.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-334155?style=flat-square)](LICENSE)
[![Support](https://img.shields.io/badge/%E2%98%95%20Support-Buy%20Me%20a%20Coffee-F59E0B?style=flat-square)](https://www.creem.io/payment/prod_1CuiQ3akEeCGRjujuTwOdS)

---

## Why This Guide?

[Orca](https://orca.dev) is an open-source Agent IDE and Bot runtime that lets you run any CLI coding agent (Claude Code, Codex, Antigravity, OpenCode, Grok, Gemini, and more) with **your own existing subscriptions**, across local worktrees, remote SSH servers, cloud sandboxes, and your phone.

However, most developers only scratch 10% of Orca's surface — treating it like a regular terminal wrapper instead of a **fleet command center**.

| Dimension | Ad-Hoc Trial & Error | Official Reference Docs | **Orca How-To (This Playbook)** |
| :--- | :--- | :--- | :--- |
| **Structure** | Random tips & tweets | Organized by isolated features | **Progressive 10-chapter book (`01` → `10`)** |
| **Time to Value** | Days of experimentation | Self-directed lookup | **First real workflow in 15 minutes** |
| **Visual Mental Models** | None | Text-heavy reference | **Mermaid architecture diagrams in every chapter** |
| **Ready-to-Use Assets** | Build from scratch | Small snippets | **Copy-paste `orca.yaml`, `SOUL.md`, CLI scripts & plugins** |
| **Interactive Practice** | None | None | **Built-in `/self-assessment` & `/lesson-quiz` skills inside Orca** |
| **Reading Formats** | Browser tabs | Web docs only | **GitHub Markdown + Static E-Book Website + Offline EPUB** |

**[Start the Guided Learning Roadmap →](LEARNING-ROADMAP.md)** · **[One-Page Quick Reference →](QUICK_REFERENCE.md)** · **[Template Catalog →](CATALOG.md)**

---

## Four Ways to Read & Run This Playbook

1. **Read Like a Book on GitHub or Online**: Follow modules `01-` through `10-` sequentially. Every chapter includes a quick-reference table, an internal architecture diagram, step-by-step exercises, and battle-tested troubleshooting.
2. **Open Directly Inside Orca (Interactive Playground)**: Clone this repo and add it to Orca (`orca repo add .`). Ask your agent `/self-assessment` to pinpoint your level, copy templates straight into your production repos, and run `/lesson-quiz 02` after each chapter.
3. **Build as a Standalone Static E-Book Website**: Run `uv run scripts/build_website.py` to compile a zero-CDN-dependency bilingual e-book website (`site/`) complete with dark mode, instant search, client-side Mermaid diagrams, and one-click `EN / 中文` chapter switching.
4. **Read Offline as an EPUB E-Book**: Run `uv run scripts/build_epub.py` to package all chapters, diagrams, and code blocks into `orca-howto-guide.epub` for Apple Books, Kindle, or tablet readers.

---

## How Orca Fits Together

```mermaid
flowchart TB
    Dev["You (Desktop IDE · Slack/Linear · Mobile App)"]
    Runtime["Orca Runtime (Local App · Headless 'orca serve' · SSH · Cloud VM Recipes)"]
    Subs["BYO Agent Subscriptions (Claude Code · Codex · Antigravity · OpenCode · Any CLI)"]

    subgraph Workspaces["Isolated Parallel Execution"]
        WT1["Worktree A: Feature Impl (Native Chat <-> WebGL Terminal)"]
        WT2["Worktree B: Adversarial Review (Orchestration Worker)"]
        WT3["Bot Workspace: 24/7 Triage ('SOUL.md' + 'MEMORY.md')"]
    end

    subgraph Surfaces["Verification & Action Surfaces"]
        Diff["Line-Level AI Diff Annotations & PR/CI Loop"]
        Browser["Embedded Chromium + Design Mode Picker"]
        CU["Background Computer Use & iOS/Android Emulators"]
    end

    Dev --> Runtime
    Subs --> Runtime
    Runtime --> Workspaces
    Workspaces --> Surfaces
```

---

## Not Sure Where to Start?

Pick your entry point based on what you already do today, or run `/self-assessment` inside Orca:

| Your Current Stage | You Already... | Start Here | Estimated Track Time |
| :--- | :--- | :--- | :--- |
| **New to Orca** | Run Claude Code or Codex in a single terminal | **[01. Quickstart & Mental Model](01-quickstart-and-mental-model/README.md)** | ~2 hours (Chapters 01–03) |
| **Daily User** | Open chats and basic worktrees in Orca | **[04. Built-in Browser & Design Mode](04-browser-and-design-mode/README.md)** | ~3.5 hours (Chapters 04–06) |
| **Team / Power User** | Script `orca` CLI and run parallel agents | **[07. Orca Bots & Automations](07-orca-bots-and-automations/README.md)** | ~4.5 hours (Chapters 07–10) |

### Complete 10-Module Curriculum

| Order | Chapter | Level | Time | Copy-Paste Assets Included |
| :---: | :--- | :---: | :---: | :--- |
| **01** | **[Quickstart & Core Mental Model](01-quickstart-and-mental-model/README.md)** | Beginner | 30 min | First-session prompts, BYO multi-account switcher |
| **02** | **[Parallel Worktrees & Isolation](02-parallel-worktrees/README.md)** | Beginner+ | 45 min | Production `orca.yaml`, 3-agent race script, cleanup checklist |
| **03** | **[Reviewing AI Diffs & Git/PR Loop](03-review-diff-and-git/README.md)** | Beginner+ | 45 min | Line-level diff review prompts, failing-CI recovery SOP |
| **04** | **[Built-in Browser & Design Mode](04-browser-and-design-mode/README.md)** | Intermediate | 45 min | Design Mode UI prompts, automated browser smoke-test script |
| **05** | **[Orca CLI Scripting & Built-in Skills](05-orca-cli-and-skills/README.md)** | Intermediate | 1 hr | Cross-platform CLI resolver, custom team `SKILL.md` template |
| **06** | **[Multi-Agent Orchestration](06-multi-agent-orchestration/README.md)** | Intermediate+ | 1.5 hrs | Coordinator prompt playbook, Task DAG & cross-model review script |
| **07** | **[Orca Bots & Scheduled Automations](07-orca-bots-and-automations/README.md)** | Intermediate+ | 1.5 hrs | Production `SOUL.md`, `MEMORY.md`, daily triage cron script |
| **08** | **[Remote Runtime, SSH & Mobile App](08-remote-ssh-and-mobile/README.md)** | Intermediate+ | 1 hr | Headless `orca serve` script, per-workspace cloud `orca.yaml` |
| **09** | **[Background Computer Use & Emulators](09-computer-use-and-emulators/README.md)** | Advanced | 1 hr | Background desktop GUI verifier, iOS/Android emulator smoke test |
| **10** | **[Plugins & MCP Extensions](10-plugins-and-extensions/README.md)** | Advanced | 1.5 hrs | `orca-plugin.json` manifest template, hot-reload dev loop script |

---

## Get Started in 15 Minutes

> [!IMPORTANT]
> **Cross-Platform CLI Notes**:
> - **macOS (Homebrew)**: Always install using the full tap name `brew install --cask stablyai/orca/orca` (bare `orca` is an unrelated Plotly package).
> - **Linux External Terminals**: Outside Orca's managed terminals, always run **`orca-ide`** — never bare `orca` (which invokes `/usr/bin/orca`, the GNOME screen reader). Inside any Orca terminal or agent session, prefer `"${ORCA_CLI_COMMAND:-orca}"`.

```bash
# 1. Install Orca (macOS Homebrew example — or download from https://orca.dev/download)
brew install --cask stablyai/orca/orca

# 2. Clone this playbook and register it in Orca
git clone https://github.com/eatmoreduck/orca-howto.git
cd orca-howto
"${ORCA_CLI_COMMAND:-orca}" repo add . --json

# 3. Copy the worktree setup template into one of your own projects
cp 02-parallel-worktrees/orca.yaml /path/to/your-project/orca.yaml

# 4. Spawn an isolated parallel worktree with your favorite agent
"${ORCA_CLI_COMMAND:-orca}" worktree create \
  --name spike-refactor \
  --repo /path/to/your-project \
  --agent claude \
  --prompt "Summarize the architecture and propose 3 low-risk test improvements." \
  --json
```

---

## Build the E-Book Website or EPUB Locally

This repository uses a zero-intrusion single-source Python `uv` build pipeline:

```bash
# Build the bilingual static e-book website into site/ (English at /, Chinese at /zh/)
uv run scripts/build_website.py --output site

# Preview locally at http://localhost:8000
python3 -m http.server -d site 8000

# Build offline EPUB editions (English & Simplified Chinese)
uv run scripts/build_epub.py --lang en --output orca-howto-guide.epub
uv run scripts/build_epub.py --lang zh --output orca-howto-guide.zh.epub

# Run documentation quality & bilingual symmetry checks
uv run pytest scripts/tests/ -v
```

---

## Support & Sponsorship

**Orca How-To** is free, open-source, and actively maintained alongside fast-moving Orca releases. If this playbook saves you hours or levels up your multi-agent workflow, consider fueling future chapters and EPUB editions:

- **[☕ Buy Me a Coffee / Become a Supporter (Global Card · Apple Pay · Google Pay)](https://www.creem.io/payment/prod_1CuiQ3akEeCGRjujuTwOdS)**

---

## Contributing & License

Contributions, typo fixes, real-world `orca.yaml` recipes, and Bot templates are warmly welcome! Please read [STYLE_GUIDE.md](STYLE_GUIDE.md) before opening a pull request so both English and Simplified Chinese (`zh/`) editions stay in 1:1 sync.

Released under the [MIT License](LICENSE).

---

**Verified Against**: Orca `v1.4.320` · **Official Orca Docs**: [https://orca.dev/docs](https://orca.dev/docs) · **Upstream Repo**: [stablyai/orca](https://github.com/stablyai/orca)
