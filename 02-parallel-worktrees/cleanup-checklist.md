# Parallel Worktree Naming & Lifecycle Cleanup Checklist

Adopt these lightweight conventions so running 10+ parallel Orca worktrees never turns into a disk-space or branch-management headache.

---

## 1. Worktree Naming Conventions

Consistent `--name` prefixes make `orca worktree ps` scannable at a glance and simplify selective cleanup:

| Prefix | Use Case | Recommended Lineage Flag | Typical Lifespan |
| --- | --- | --- | --- |
| `feat-<slug>` | New product feature or module | `--no-parent` (from `origin/main`) | 1–5 days (until PR merges) |
| `fix-<issue-or-slug>` | Bug fix or hotfix branch | `--no-parent` + `--issue` / `--linear-issue` | Hours to 1 day |
| `race-<slug>-<a\|b\|c>` | Multi-agent parallel bake-off candidates | `--no-parent` | 30–90 minutes (keep 1, `rm` 2) |
| `sub-<parent>-<part>` | Child sub-task or stacked PR slice | `--parent-worktree active` | Tied to parent feature |
| `review-pr-<num>` | Isolated checkout for reviewing a teammate's PR | `--no-parent` + `--pr <num>` | Delete immediately after review |
| `spike-<topic>` | Throwaway architectural prototype | `--no-parent` | 1–2 days |

---

## 2. Recommended Host-Wide Auto-Cleanup Rules

Orca provides 6 built-in workspace cleanup rules (`orca workspace cleanup rules`). Toggle them via Settings or `orca workspace cleanup rules set --rule <rule> --on|--off`:

| Rule ID | Recommended State | Why | CLI Command |
| --- | --- | --- | --- |
| `merged` | **ON** (`--on`) | Reclaims worktrees whose branches have already landed upstream | `orca workspace cleanup rules set --rule merged --on` |
| `unchanged` | **ON** (`--on`) | Sweeps abandoned scratch worktrees that never diverged from base | `orca workspace cleanup rules set --rule unchanged --on` |
| `orchestration-workers` | **ON** (`--on`) | Cleans up settled worker checkouts spawned during multi-agent runs | `orca workspace cleanup rules set --rule orchestration-workers --on` |
| `automation-runs` | **ON** (`--on`) | Prevents scheduled automation checkouts from piling up indefinitely | `orca workspace cleanup rules set --rule automation-runs --on` |
| `bot-workspaces` | **ON** (`--on`) | Automatically tidies temporary workspaces created by Orca Bots | `orca workspace cleanup rules set --rule bot-workspaces --on` |
| `inactive` | **Optional** | Keep `--off` if you park long-running research spikes; turn `--on` on small SSDs | `orca workspace cleanup rules set --rule inactive --off` |

---

## 3. Weekly 3-Minute Disk Reclamation SOP

Run this safe sequence every Friday afternoon (or whenever disk space drops):

```bash
# Step 1: Audit active and sleeping agents across all worktrees
orca worktree ps --limit 50

# Step 2: Dry-run cleanup rules (deletes NOTHING; inspect rows[].evaluation)
orca workspace cleanup preview

# Step 3: Execute rule-based cleanup (re-verifies protections right before removal)
orca workspace cleanup run

# Step 4: Verify what was removed in the recent run log
orca workspace cleanup report
```

---

## 4. Pre-Removal Safety Checklist (Manual `orca worktree rm`)

Before manually deleting a worktree—especially lose-out `race-*` or `spike-*` branches—verify these four items:

- [ ] **No unpushed commits you want to salvage**: Check `git status` and `git log @{u}..` inside the worktree if a remote branch exists.
- [ ] **Local `.env` edits preserved**: If `.env` was copied instead of symlinked from `$ORCA_ROOT_PATH/.env`, copy any new keys back to the primary checkout first.
- [ ] **Ephemeral services stopped**: Pass `--run-hooks` (`orca worktree rm --worktree name:<name> --run-hooks`) so `scripts.archive` in `orca.yaml` shuts down Docker containers and frees ports cleanly.
- [ ] **Run from outside the target worktree**: Execute `orca worktree rm` from your primary checkout using an explicit selector (`name:<name>` or `id:<repoId>::<path>`), never `--worktree current`.
