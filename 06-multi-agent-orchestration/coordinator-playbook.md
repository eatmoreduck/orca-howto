# Coordinator Playbook: Parallel Implementation + Blind Cross-Model Review

Use this copy-paste prompt in your primary Orca Chat tab to turn your agent into a disciplined **Coordinator** that fans out implementation across isolated child worktrees, runs an unbiased cross-model adversarial review, gates final integration, and cleans up worker resources.

---

## 1. How to Use This Playbook

1. Open your repository in Orca and start a primary Chat session (for example, with **Claude** or **Codex**).
2. Replace the bracketed `[OBJECTIVE]`, `[LANE_A]`, `[LANE_B]`, and `[REVIEWER_AGENT]` placeholders below.
3. Paste the prompt block and send it, then let Orca wake the Coordinator automatically as workers report back—no manual polling needed.

---

## 2. Copy-Paste Coordinator Prompt

```markdown
/orchestration Coordinate the following engineering objective end-to-end using Orca supervised workers:

## Objective
[OBJECTIVE: e.g., Add idempotent webhook signature verification and update the developer SDK & docs]

## Execution Plan & Placement
1. Load the version-matched `orchestration` guide first and pin all local Run/Task/Worker commands to `--environment local`.
2. Create an explicit Run for this objective and decompose implementation into isolated child worktrees (`--worktree new-child`) so parallel edits never collide:
   - **Worker 1 (`[LANE_A: webhook-core]`)**: [Implement HMAC verification middleware and unit tests in `src/webhooks/`.]
   - **Worker 2 (`[LANE_B: webhook-sdk-docs]`)**: [Update client SDK types in `packages/sdk/` and document headers in `docs/webhooks.md`.]
3. Write each worker's self-contained specification to a separate file (`--spec-file`), start independent workers concurrently in a single shell command, and **end your turn immediately** until Orca wakes you.

## Cross-Model Blind Adversarial Review
4. Once implementation workers report `worker_done`, verify their evidence via `worker-read --source auto`. Do NOT auto-chain the review via `--deps`—only launch the review after confirming tests actually built and ran.
5. Start a fresh **blind review worker** using `--agent [REVIEWER_AGENT: codex]` on each implementation worktree:
   - Pass only the diff target, constraints (read-only), and severity rubric (High / Medium / Low with `file:line` citations). Do NOT bias the reviewer with our implementation rationale.
6. If any High or Medium findings surface, send follow-up fix instructions directly to the original implementation worker's `dispatch:<id>` and have the reviewer re-verify.

## Decision Gate & Teardown
7. Before merging or running any destructive migration, create a `gate-create` decision gate summarizing per-lane outcomes, test evidence, and resolved review findings so I can approve final integration.
8. Reclaim settled worker terminals that no longer need interactive chat via `worker-release`, while leaving child worktrees intact until I approve cleanup.
```

---

## 3. Required Evidence Rubric for Dispatched Workers

Include these four fields in every `--spec-file` you generate so worker `worker_done` reports remain uniform and auditable:

1. **Files Modified**: Exact relative paths created or changed.
2. **Verification Commands & Exit Codes**: Exact lint/test commands executed and pass/fail counts.
3. **Edge Cases & Residual Risks**: Known limitations or upstream assumptions verified.
4. **Branch & Commit / Diff Summary**: Clean diff readiness for cross-model review or merge.
