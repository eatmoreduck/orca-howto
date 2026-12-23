# Day-1 High-Leverage Prompt Cards for Orca

Use these copy-paste prompt templates during your first session in Orca. Each card specifies the recommended launch surface (`chat` vs. `terminal`) and includes a ready-to-run `orca agent launch` command.

> **Tip**: Inside an Orca-managed terminal, replace `orca` with `"${ORCA_CLI_COMMAND:-orca}"` (or `orca-ide` in an external Linux shell).

---

## Card 1: 5-Minute Codebase Architecture X-Ray

- **Recommended Surface**: Native Chat (`--surface chat`)
- **Goal**: Build a fast, accurate mental map of an unfamiliar repository without modifying any files.

### Copy-Paste Prompt

```markdown
Perform a read-only architectural scan of this repository. Do NOT modify, create, or delete any files.

Deliver a concise briefing covering:
1. **Entrypoints & Runtime Flow**: Where execution starts and how a request/command flows through core modules.
2. **Directory Map**: The top 5-8 directories/files that carry 80% of the business logic.
3. **Build, Dev & Test Commands**: Exact commands verified from package manifests, Makefiles, or CI workflows.
4. **Sharp Edges**: Non-obvious environment variables, local services, or setup prerequisites new contributors trip over.
5. **First Safe Quick Win**: Suggest 1 small, low-risk improvement (under 30 lines) I can use to test our edit-and-verify workflow.
```

### One-Command CLI Launch

```bash
orca agent launch \
  --agent claude \
  --surface chat \
  --focus \
  --prompt "Perform a read-only architectural scan of this repository (do not edit files): 1) Entrypoints & data flow, 2) Top core directories, 3) Exact build/dev/test commands from manifests/CI, 4) Required env vars or sharp edges, 5) One <30-line low-risk improvement we can ship next."
```

---

## Card 2: Safe Micro-Refactor with Automated Verification

- **Recommended Surface**: Native Chat or Split Terminal (`--surface chat` or `--surface terminal`)
- **Goal**: Refactor a targeted module in small, verifiable steps while keeping public behavior unchanged.

### Copy-Paste Prompt

```markdown
Refactor `<TARGET_FILE_OR_FUNCTION>` to improve readability and maintainability while keeping external behavior 100% unchanged.

Follow this strict loop:
1. Run the existing test suite covering `<TARGET_FILE_OR_FUNCTION>` first to establish a green baseline.
2. State your 2-3 step refactoring plan in plain language (no new dependencies, no public API signature changes).
3. Apply the changes cleanly and idiomatic to this codebase's existing style.
4. Re-run the relevant tests, typechecks, and linters.
5. Summarize what changed and confirm all checks pass so I can inspect the diff with `orca file open-changed --mode diff`.
```

### One-Command CLI Launch

```bash
orca agent launch \
  --agent codex \
  --focus \
  --prompt "Refactor src/utils/parser.ts for clarity without changing public signatures or behavior. Run its existing tests first for a baseline, apply minimal idiomatic edits, re-run tests + typecheck, and report the verification output."
```

---

## Card 3: Targeted Edge-Case Test Backfill

- **Recommended Surface**: WebGL Terminal (`--surface terminal`)
- **Goal**: Discover untested boundary conditions in recently modified code and add deterministic unit tests.

### Copy-Paste Prompt

```markdown
Inspect the recent changes in `git diff HEAD~1` (or `<TARGET_MODULE>`) and identify the top 3 uncovered edge cases—such as null/empty inputs, timeout/error paths, off-by-one boundaries, or concurrent calls.

Rules:
1. Match the testing framework, fixtures, and assertion style already used in neighboring `*.test.*` / `test_*` files.
2. Do NOT modify production code unless you uncover a genuine bug (if you find a real bug, stop after writing the reproducing test and explain the root cause).
3. Run the new tests in this terminal and iterate until the suite passes cleanly with zero flaky timers or external network calls.
```

### One-Command CLI Launch

```bash
orca agent launch \
  --agent claude \
  --surface terminal \
  --focus \
  --prompt "Inspect git diff HEAD~1, identify the top 3 uncovered boundary or failure-path edge cases, add deterministic unit tests matching existing repo conventions without touching production logic, and run the test suite until green."
```
