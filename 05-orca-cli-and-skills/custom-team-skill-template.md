---
name: team-pr-preflight
description: >-
  Run our team's standardized pre-PR verification inside an Orca-managed terminal,
  inspect workspace listening ports, and update the Orca workspace card status and
  checkpoint comment. Use when the user asks for "PR preflight", "pre-review check",
  or "mark workspace ready for review".
---

# Team PR Preflight (Orca Custom Skill Template)

Run a deterministic pre-PR check inside Orca and update the workspace card so teammates and reviewers see live status at a glance.

## 1. Resolve the Orca CLI & Load the Version-Matched Contract

Resolve the executable once for this session and substitute it for `ORCA` below:

1. Use `$ORCA_CLI_COMMAND` if set.
2. Otherwise, if `$ORCA_DEV_REPO_ROOT` is set, use `orca-dev`.
3. Otherwise, on Linux outside an Orca-managed terminal, use `orca-ide` (never bare `orca`).
4. Otherwise, use `orca`.

Load the bundled CLI contract without `--json` before running mutating commands:

```text
ORCA skills get orca-cli
```

## 2. Inspect Active Workspace & Listening Dev Ports

Confirm the enclosing Orca worktree and check whether a local dev server is already listening:

```bash
ORCA worktree current --json
ORCA ports --worktree active --json
```

## 3. Run Verification Suite in a Dedicated Managed Terminal

Create a background terminal tab (omit `--focus` so you do not interrupt the user's editor view), wait for completion, and capture the output:

```bash
# Replace the command below with your repository's lint + unit test suite
ORCA terminal create \
  --worktree active \
  --title "PR Preflight" \
  --command "npm run lint && npm test" \
  --json

# Wait for the returned terminal handle to finish (up to 5 minutes)
ORCA terminal wait \
  --terminal <term_handle> \
  --for exit \
  --timeout-ms 300000 \
  --json

# Read the bounded output and close the temporary preflight tab when clean
ORCA terminal read --terminal <term_handle> --limit 200 --json
ORCA terminal close --terminal <term_handle> --json
```

## 4. Update Workspace Card Status & Checkpoint Comment

- **If all checks pass**: Move the workspace card to `in-review` and post a concise summary comment:

```bash
ORCA worktree set \
  --worktree active \
  --workspace-status in-review \
  --comment "preflight green: lint + unit tests passed; ready for PR review" \
  --json
```

- **If any check fails**: Keep `--workspace-status in-progress`, record the failing suite in `--comment`, keep the terminal tab open for inspection if helpful, and report the exact failure lines to the user.
