🌐 **English** | [简体中文](../zh/02-parallel-worktrees/README.md)

# 02. Parallel Worktrees & Isolated Development

> Run 3 to 10 coding agents in parallel on the same repository without file collisions, `.git/index.lock` crashes, or missing `.env` setup—and let Orca automatically track their dev-server ports and clean up merged branches.
>
> **Level**: Beginner+ | **Estimated Time**: 45 min | **Prerequisites**: [01. Quickstart & Core Mental Model](../01-quickstart-and-mental-model/README.md) | **Verified on**: Orca v1.4.320

---

## Quick Reference

| Action | CLI Command | Key Flags & Notes |
| --- | --- | --- |
| Set default base ref for new worktrees | `orca repo set-base-ref --repo <selector> --ref origin/main` | Ensures new independent worktrees branch from a clean upstream base |
| Create an isolated worktree + agent | `orca worktree create --name feat-auth --no-parent --agent claude --prompt "..."` | Add `--model`, `--effort`, `--setup run\|skip\|inherit`, or `--activate` |
| List managed worktrees | `orca worktree list [--repo <selector>] --json` | Returns `<repoId>::<worktreePath>` IDs, branches, and metadata |
| Compact status across all workspaces | `orca worktree ps [--limit <n>] [--agent-wait] --json` | Includes live agent summaries, addresses, and folder workspaces |
| Inspect current or specific worktree | `orca worktree current --json` / `orca worktree show --worktree <selector>` | Selectors support `active`, `name:<n>`, `branch:<b>`, `id:<id>`, `path:<p>` |
| Open/wake a worktree in Orca UI | `orca worktree activate --worktree <selector>` | Switches focus to that workspace (and wakes a sleeping VM recipe if attached) |
| Update sidebar card status & comment | `orca worktree set --worktree active --comment "..." --workspace-status in-review` | Status IDs: `todo`, `in-progress`, `in-review`, `completed`; also `--unread` / `--read` |
| Detect listening dev-server ports | `orca ports [--worktree <selector>] [--all] --json` | Replaces `lsof`; reports `port`, `pid`, `processName`, and `advertisedUrl` |
| Remove a worktree cleanly | `orca worktree rm --worktree name:feat-auth [--run-hooks] [--force]` | Removes from Orca and Git (`current`/`active` is refused for safety—pass explicit selector) |
| Inspect or toggle auto-cleanup rules | `orca workspace cleanup rules [--json]` / `rules set --rule merged --on` | Rules: `merged`, `unchanged`, `inactive`, `bot-workspaces`, `automation-runs`, `orchestration-workers` |
| Preview, run & audit disk cleanup | `orca workspace cleanup preview` / `run` / `report` | `preview` removes nothing and explains why every remaining workspace is kept |

---

## Why Parallel Agents Need Isolated Worktrees

Running two or more agents inside a single repository checkout is a recipe for silent corruption: Agent A rewrites `schema.ts` mid-build, Agent B runs `git checkout` and trips an `index.lock` failure, and both dev servers crash fighting over port `3000`.

Orca solves this by building **managed Git worktrees** directly into the IDE runtime. Every parallel task shares the exact same underlying `.git` object store (zero duplicate `.git` clone overhead and instant creation) while receiving its own filesystem directory, `orca.yaml` bootstrap lifecycle, port scanner, and agent session state.

```mermaid
flowchart TB
    subgraph Bad["Anti-Pattern: Multiple Agents in One Checkout"]
        SingleDir["Single Checkout (/repo)"]
        BadA["Agent A (Refactoring Auth)"] -->|"Overwrites uncommitted files"| SingleDir
        BadB["Agent B (Fixing Billing Bug)"] -->|"Fights over .git/index.lock & Port 3000"| SingleDir
    end

    subgraph Good["Orca Way: Parallel Managed Git Worktrees"]
        GitStore["Shared .git Object Store (Instant Branching, No Re-Clone)"]

        GitStore --> WT1["Worktree 1: feat-auth (Claude + Port 3001)"]
        GitStore --> WT2["Worktree 2: fix-billing (Codex + Port 3002)"]
        GitStore --> WT3["Worktree 3: spike-cache (Antigravity + Tests)"]

        Setup["orca.yaml (scripts.setup: symlink .env & cached install)"] -.-> WT1
        Setup -.-> WT2
        Setup -.-> WT3
    end
```

---

## Core Concepts

### 1. Orca-Managed Worktrees vs. Raw Git Worktrees

A plain `git worktree add` only checks out files on disk. An **Orca-managed worktree** (`orca worktree create`) is a first-class workspace node in Orca's runtime graph:

- **Two-part canonical ID**: Addressed as `<repoId>::<worktreePath>` (for example, `repo-8f2a::/Users/me/orca/workspaces/app/feat-auth`), alongside ergonomic selectors like `name:feat-auth`, `branch:feat-auth`, or `active`.
- **Stateful Workspace Context**: Remembers its attached Chat tabs, split WebGL terminal layouts, embedded browser tabs, linked PR/Issue references (`--pr`, `--linear-issue`, `--reference`), and sidebar progress card (`--comment` and `--workspace-status`).
- **Background Creation by Default**: Creating a worktree with `--agent` launches the agent quietly in the background without stealing your active editor focus unless you explicitly pass `--activate`.

### 2. Worktree Lineage: Independent (`--no-parent`) vs. Stacked (`--parent-worktree`)

Orca tracks parent-child relationships between workspaces so your sidebar stays organized as tasks fan out:

- **Independent top-level tasks (`--no-parent`)**: Best for unrelated features, bug fixes, or parallel bake-offs. Omit `--base-branch` so Orca branches cleanly from the repository's configured base ref (`orca repo set-base-ref --repo <selector> --ref origin/main`).
- **Child / stacked tasks (`--parent-worktree active`)**: Best when breaking a large feature into sub-investigations or review branches attached to your current workspace. Note that `--no-parent` controls Orca's sidebar lineage; pass `--base-branch <ref>` only when you intentionally want to stack Git commits on top of an unmerged branch.

### 3. Zero-Friction Bootstrapping with `orca.yaml`

Fresh Git worktrees do not contain untracked files like `.env` or `node_modules/`. Instead of setting up every worktree by hand, commit an `orca.yaml` file at your repository root:

- **`scripts.setup`**: Shell commands executed automatically inside a newly created worktree. Orca injects built-in path variables—most notably `$ORCA_ROOT_PATH` (your primary repository checkout), `$ORCA_WORKTREE_PATH` (the new worktree path), and `$ORCA_WORKSPACE_NAME`—making it trivial to symlink `.env` secrets and run cached dependency installs (`pnpm install --prefer-offline`, `uv sync`, etc.).
- **`setupAgentStartupPolicy`**: Set to `wait-for-setup` so newly launched agents wait until `scripts.setup` finishes installing dependencies before running typechecks or tests (or `start-immediately` if your agents only read docs first).
- **`scripts.archive`**: Teardown hook executed before removal when you archive in the UI or pass `orca worktree rm --run-hooks` (ideal for stopping per-worktree Docker containers or dropping temporary test schemas).

### 4. Automatic Port Detection & Lifecycle Disk Cleanup

- **Zero-`lsof` Port Discovery (`orca ports`)**: Whenever a dev server starts inside a managed worktree, Orca ties the listening socket to that workspace by working directory or command line and captures the `advertisedUrl` printed in the terminal. Run `orca ports --worktree name:feat-auth --json` to find the exact local URL for any parallel branch.
- **Guardrailed Disk Reclamation (`orca workspace cleanup`)**: Parallel workflows create dozens of worktrees over a week. Orca ships six host-wide automatic cleanup rules (`merged`, `unchanged`, `inactive`, `bot-workspaces`, `automation-runs`, `orchestration-workers`). Running `orca workspace cleanup preview` evaluates every workspace safely without deleting a single file, showing both candidates for removal and the exact `evaluation` reason why active or unmerged worktrees are protected.

---

## Hands-on Walkthroughs

### Exercise 1: Spawn an Isolated Feature Worktree with an Initial Agent Prompt

From inside a registered repository in Orca, pin your default upstream base ref once, then spin up a background feature worktree with an agent already working on the brief.

```bash
# 1. Ensure future independent worktrees branch from origin/main
orca repo set-base-ref --repo name:my-app --ref origin/main --json

# 2. Create an isolated worktree and start Claude immediately in the background
orca worktree create \
  --name feat-auth \
  --no-parent \
  --agent claude \
  --prompt "Audit our session middleware, add request-id logging to failed auth attempts, and run unit tests." \
  --comment "Adding request-id auth logging" \
  --json
```

Notice your current window did not jump away—`feat-auth` is working in the background! Check its progress from anywhere and switch into it when ready:

```bash
# Inspect live agent status across all worktrees
orca worktree ps --limit 10

# Update its sidebar status badge or switch your Orca window to it
orca worktree set --worktree name:feat-auth --workspace-status in-review --unread --json
orca worktree activate --worktree name:feat-auth --json
```

### Exercise 2: "Horse-Race Mode" — Pit 3 Agents Against the Same Tough Bug

When facing a tricky concurrency bug or UI redesign where the best architectural approach isn't obvious, fan the **exact same prompt** out to three isolated worktrees using different agents or reasoning levels, then pick the winner.

```bash
PROMPT="Fix the race condition when double-submitting the checkout form. Include a deterministic regression test and start the dev server to verify."

# Candidate A: Claude Code
orca worktree create --name race-checkout-claude --no-parent \
  --agent claude --prompt "$PROMPT" --comment "Candidate A: Claude" --json

# Candidate B: Codex with high reasoning effort
orca worktree create --name race-checkout-codex --no-parent \
  --agent codex --effort high --prompt "$PROMPT" --comment "Candidate B: Codex (high)" --json

# Candidate C: Minimal state-machine constraint with Claude
orca worktree create --name race-checkout-fsm --no-parent \
  --agent claude --prompt "$PROMPT Use an explicit finite-state reducer with zero new dependencies." \
  --comment "Candidate C: Explicit FSM" --json
```

> You can automate this entire workflow with the companion [`race-three-agents.sh`](./race-three-agents.sh) script!

Monitor all three racers and inspect their live preview servers side by side:

```bash
# Watch which racers have finished their turn
orca worktree ps

# Discover which local port each candidate's dev server bound to
orca ports --worktree name:race-checkout-claude --json
orca ports --worktree name:race-checkout-codex --json
```

Once you merge the winning branch, discard the two losing experiments in seconds with `orca worktree rm`.

### Exercise 3: Author an `orca.yaml` to Auto-Link `.env` and Install Dependencies

Create an `orca.yaml` in the root of your **primary repository checkout** so every future worktree starts ready to compile and run tests without manual setup.

```yaml
# orca.yaml — Repository-level worktree lifecycle hooks
setupAgentStartupPolicy: wait-for-setup

scripts:
  setup: |
    set -euo pipefail
    echo "==> Bootstrapping worktree: $ORCA_WORKSPACE_NAME"

    # Symlink untracked .env from the primary checkout if present
    if [ -f "$ORCA_ROOT_PATH/.env" ] && [ ! -e "$ORCA_WORKTREE_PATH/.env" ]; then
      ln -s "$ORCA_ROOT_PATH/.env" "$ORCA_WORKTREE_PATH/.env"
      echo "Linked .env from primary checkout"
    fi

    # Fast cached dependency installation
    if [ -f "pnpm-lock.yaml" ]; then
      pnpm install --frozen-lockfile --prefer-offline
    elif [ -f "package-lock.json" ]; then
      npm ci --prefer-offline --no-audit
    elif [ -f "uv.lock" ]; then
      uv sync --frozen
    fi

  archive: |
    echo "==> Archiving worktree: $ORCA_WORKSPACE_NAME"
```

Test your hook immediately by creating a fresh worktree with `--setup run`:

```bash
orca worktree create --name test-orca-yaml --no-parent --setup run --activate --json
```

Orca runs `scripts.setup`, links your `.env`, installs dependencies from local cache, and only starts the agent once the workspace is green.

### Exercise 4: Reclaim Disk Space Safely with Workspace Cleanup Preview & Rules

At the end of a sprint, let Orca sweep merged or stale worktrees automatically while protecting any branch with uncommitted edits or active work.

```bash
# 1. Inspect current host-wide cleanup rules and thresholds
orca workspace cleanup rules

# 2. Enable automatic cleanup for merged worktrees
orca workspace cleanup rules set --rule merged --on

# 3. Dry-run preview: see exactly what would be removed AND why everything else stays
orca workspace cleanup preview --json

# 4. Execute the safe cleanup pass now and inspect the audit report
orca workspace cleanup run --json
orca workspace cleanup report
```

To remove a single scratch worktree immediately and run its `orca.yaml` `archive` hook first:

```bash
orca worktree rm --worktree name:test-orca-yaml --run-hooks --json
```

---

## Companion Templates

Copy these templates directly into your project root or scripts folder:

| File | Purpose | Quick Copy / Run Command |
| --- | --- | --- |
| [`orca.yaml`](./orca.yaml) | Production-ready worktree bootstrap & archive config (auto-links `.env` / `.env.local` and detects Node/Python lockfiles) | `cp 02-parallel-worktrees/orca.yaml /path/to/your-repo/orca.yaml` |
| [`race-three-agents.sh`](./race-three-agents.sh) | One-command multi-agent bake-off launcher using `orca worktree create` across 3 isolated worktrees | `cp 02-parallel-worktrees/race-three-agents.sh ./ && chmod +x ./race-three-agents.sh` |
| [`cleanup-checklist.md`](./cleanup-checklist.md) | Team naming conventions, recommended `workspace cleanup` rule matrix, and pre-removal safety checklist | `cp 02-parallel-worktrees/cleanup-checklist.md ./` |

---

## Best Practices: Do's & Don'ts

| ✅ Do | ❌ Don't |
| --- | --- |
| Create and delete worktrees with `orca worktree create` and `orca worktree rm` so Orca's state graph stays in sync | Run raw `git worktree remove` or `rm -rf` behind Orca's back while terminals are open |
| Symlink shared `.env` files from `$ORCA_ROOT_PATH` inside `orca.yaml` `scripts.setup` | Hardcode API keys or secrets directly inside `orca.yaml` (which is committed to Git!) |
| Set `setupAgentStartupPolicy: wait-for-setup` in compiled repos (TypeScript, Rust, Go) | Let agents run tests before `scripts.setup` finishes installing `node_modules`, causing false failure loops |
| Keep background launches quiet by omitting `--activate` when spawning batch/race worktrees | Pass `--activate` or legacy `--run-hooks` on every automated create (jumps your active UI tab each time) |
| Always run `orca workspace cleanup preview` before running `orca workspace cleanup run` | Pass `--force` to `orca worktree rm` without checking for unpushed commits first |

---

## Troubleshooting

### 1. My new worktree fails at startup because `.env` is missing

**Cause**: `.env` is listed in `.gitignore`, so Git does not check it out into new worktrees.
**Fix**: Add `ln -sf "$ORCA_ROOT_PATH/.env" "$ORCA_WORKTREE_PATH/.env"` to `scripts.setup` in `orca.yaml` on your primary branch, and ensure `orca.yaml` is present on the base branch new worktrees check out from.

### 2. `orca worktree rm --worktree current` refuses to run

**Cause**: For safety, `orca worktree rm` explicitly rejects `current` and `active` so an agent or script never deletes its own enclosing checkout accidentally.
**Fix**: Copy the explicit selector printed in the refusal message (such as `id:<repoId>::<path>` or `name:<name>`) and run the removal from your primary workspace. Remember: running `worktree rm` from *inside* a terminal belonging to that worktree stops the caller session (`stopsCaller: true`) as part of teardown.

### 3. A worktree I created earlier with raw `git worktree add` doesn't appear in Orca

**Cause**: Non-Orca external worktrees may be hidden by repository or global visibility preferences.
**Fix**: Reveal external worktrees for that repository with:

```bash
orca repo set --repo name:my-app --external-worktree-visibility show --json
```

Going forward, prefer `orca worktree create` so setup hooks, comments, and agent launches happen in one atomic step.

### 4. `orca ports` returns an empty list even though a server is running

**Cause**: Either the process was started outside the worktree's directory tree, or you are inside a plain folder workspace (`--kind folder`), which Orca does not bind workspace-specific ports to.
**Fix**: Pass `--all` (`orca ports --all --json`) to inspect every listening port on that host, and launch dev servers from an Orca-managed terminal inside the target Git worktree so `advertisedUrl` is captured automatically.

---

## Self-Check & Next Steps

Ready to test your mastery of parallel worktrees, `orca.yaml` hooks, and workspace cleanup rules? Run the chapter quiz inside Orca:

```text
/lesson-quiz 02-parallel-worktrees
```

- **Official Documentation**: [Orca Docs](https://orca.dev/docs)

[← Previous: 01. Quickstart & Mental Model](../01-quickstart-and-mental-model/README.md) | [Next: 03. Review AI Diff & Git →](../03-review-diff-and-git/README.md)
