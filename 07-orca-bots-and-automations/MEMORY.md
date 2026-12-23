# MEMORY.md — Long-Term Engineering Context

> Keep this file concise and high-signal. Store dated task logs in `memory/journal/` instead of appending every run here. Always verify volatile state (`git log`, `orca linear`, `orca bot connectors`) with live commands.

## 1. Core Repository Architecture Map

- **`services/api-gateway/`** (TypeScript / Fastify):
  - Public REST & webhook ingress. Request validation schemas live in `services/api-gateway/src/schemas/`.
  - Fast unit tests: `pnpm --filter api-gateway test`.
- **`services/billing-worker/`** (TypeScript / BullMQ):
  - Owns Stripe & payment provider webhooks (`src/webhooks/stripe-handler.ts`) and idempotent invoice retries.
  - **Sensitive Zone**: Any change under `services/billing-worker/src/ledger/` requires escalating the Bot Item to `Needs you` after opening a Draft PR.
- **`packages/ui-checkout/`** (React / Vite):
  - Customer cart, coupon normalization (`src/utils/coupon.ts`), and payment status polling.
  - Component tests: `pnpm --filter ui-checkout test:unit`.

## 2. Release Windows & Environment Conventions

- **Default Base Branch**: `main` (protected; requires passing CI + 1 human approval).
- **Release Freeze Window**: **Fridays after 14:00 America/Los_Angeles through Monday 08:00** (except P0 production outages explicitly approved by the owner). Draft PRs are still welcome during freeze windows, but label them `hold-until-monday`.
- **Issue & Branch Naming**:
  - Linear team key: `ENG` (for example, `ENG-412`).
  - Worktree / branch convention: `fix/<linear-key>-<short-slug>` or `chore/triage-<YYYY-MM-DD>`.
- **Primary Triage Channels**:
  - Slack bug intake: `#eng-bugs`
  - CI & release alerts: `#eng-releases`

## 3. Recurring Failure Patterns & Quick Checks

- **Webhook `400 Invalid Signature` in integration tests**: Usually caused by JSON body parsing mutating raw request bytes before HMAC verification; check raw-body middleware ordering in `services/api-gateway/src/plugins/raw-body.ts`.
- **Flaky Redis timeout in CI (`ECONNRESET` on `billing-worker`)**: Ensure tests use the isolated per-worker key prefix helper (`createTestRedisNamespace()`) rather than calling `FLUSHALL` across parallel suites.
- **Locale / case bugs on promo codes**: User-entered codes must be trimmed and normalized via `normalizeCouponCode()` before hitting the case-sensitive Postgres unique index.

## 4. Historical Architectural Decisions

- **2026-09-14 — Idempotent Webhook Queueing**: Team standardized on enqueueing verified Stripe events immediately and returning HTTP `200` within 2 seconds; never add synchronous third-party RPC calls inside webhook HTTP handlers.
- **2026-10-28 — Draft PR Default for Bot Fixes**: All bot-authored PRs open as `--draft` first so CI runs without prematurely paging the entire CODEOWNERS rotation until tests pass.
