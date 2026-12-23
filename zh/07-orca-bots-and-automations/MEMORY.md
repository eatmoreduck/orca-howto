# MEMORY.md — 研发值班 Bot 结构化长期记忆

> 请保持本文件精炼、高信噪比。日常已完结任务的按日流水统一归档至 `memory/journal/`，切勿每次运行都往本文件末尾堆砌日志。涉及分支、工单或连接器的实时状态，一律先执行 CLI 命令核实。

## 1. 核心仓库架构索引

- **`services/api-gateway/`**（TypeScript / Fastify）：
  - 对外 REST 接口与 Webhook 统一入口，参数校验 Schema 位于 `services/api-gateway/src/schemas/`。
  - 单元测试命令：`pnpm --filter api-gateway test`。
- **`services/billing-worker/`**（TypeScript / BullMQ）：
  - 负责 Stripe 等支付渠道回调处理（`src/webhooks/stripe-handler.ts`）与账单幂等重试队列。
  - **高敏红线区**：凡是触碰 `services/billing-worker/src/ledger/` 账务核心逻辑的改动，提完 Draft PR 后必须将对应 Item 置为 `Needs you` 请主人审核。
- **`packages/ui-checkout/`**（React / Vite）：
  - 结账购物车、优惠码归一化处理（`src/utils/coupon.ts`）及支付状态轮询。
  - 组件单测命令：`pnpm --filter ui-checkout test:unit`。

## 2. 发布窗口与环境规范

- **默认基线分支**：`main`（受保护分支，合并需 CI 全绿 + 至少 1 位人类工程师 Approve）。
- **发版封板窗口**：**每周五 16:00（Asia/Shanghai）至下周一 09:00** 暂停常规生产变更（主人显式授权的 P0 线上故障止血除外）。封板期间仍可正常排查并提 Draft PR，但请附注暂缓合并说明。
- **工单与分支命名约定**：
  - Linear 团队标识：`ENG`（如 `ENG-412`）。
  - Worktree 与分支命名：`fix/<工单号>-<简短描述>` 或 `chore/triage-<YYYY-MM-DD>`。
- **核心协作频道**：
  - Slack 缺陷报修群：`#eng-bugs`
  - CI 与发布告警群：`#eng-releases`

## 3. 常见故障模式速查

- **集成测试偶发 Webhook `400 Invalid Signature`**：通常是通用 JSON 解析中间件篡改了原始请求字节流导致 HMAC 验签失败，优先检查 `services/api-gateway/src/plugins/raw-body.ts` 的注册顺序。
- **CI 并行测试报 Redis `ECONNRESET` 或数据串扰**：确认新测试用例使用了隔离命名空间辅助函数 `createTestRedisNamespace()`，严禁在并行测试中直接调用全局 `FLUSHALL`。
- **优惠码大小写或首尾空格引发 `500` / 查不到券**：用户输入落库查询前必须经过 `normalizeCouponCode()` 归一化，数据库唯一索引区分大小写。

## 4. 历史关键决策记录

- **2026-09-14 — 支付回调异步幂等入队原则**：团队统一规定第三方 Webhook 验签通过后必须在 2 秒内落入消息队列并返回 HTTP `200`，严禁在同步 HTTP Handler 内发起跨服务慢查询或外部 RPC。
- **2026-10-28 — Bot 修复统一默认走 Draft PR**：所有由 Bot 自动提交的修复一律先挂 `--draft`，待 GitHub Actions 全绿后再通知相关模块负责人评审，避免未过 CI 时提前惊动整组 CODEOWNERS。
