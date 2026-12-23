# 多智能体指挥官剧本：并行子分支开发 + 跨模型双盲对抗审查

将本模板直接复制到 Orca 主聊天窗口（Chat Tab）中，即可将主 Agent 切换为严守契约的 **Coordinator（总协调者）**：自动把开发任务拆进隔离的子 Worktree 并行实现、调起另一套异构模型执行无偏见的双盲代码审查、在最终合流前设立审批门禁，并在完工后自动回收终端资源。

---

## 1. 剧本使用方法

1. 在 Orca 中打开你的项目仓库，开启一个主聊天标签页（例如使用 **Claude** 或 **Codex**）。
2. 将下方提示词中的 `[需求目标]`、`[并行泳道_A]`、`[并行泳道_B]` 与 `[审查模型_AGENT]` 替换为你的真实任务信息。
3. 发送指令后无需手动盯盘轮询——每当后台 Worker 提问或交卷时，Orca 会自动唤醒主 Agent 推进下一步。

---

## 2. 可直接复制的 Coordinator 启动提示词

```markdown
/orchestration 请使用 Orca 监督式 Worker 端到端协调完成以下工程目标：

## 核心工程目标
[需求目标：例如，为 Webhook 接收端增加幂等签名校验中间件，并同步更新客户端 SDK 类型与接口文档]

## 并行拆解与工作区放置规范
1. 先通过 `skills get orchestration` 加载当前二进制对齐版编排指南，并在所有本地 Run / Task / Worker 命令上显式加上 `--environment local`。
2. 为本次目标创建专属 Run，将代码实现拆入各自隔离的子 Worktree（`--worktree new-child`），确保并行修改零文件冲突：
   - **Worker 1（`[并行泳道_A: webhook-core]`）**：[在 `src/webhooks/` 下实现 HMAC 验签与重放保护中间件，并补齐单元测试。]
   - **Worker 2（`[并行泳道_B: webhook-sdk-docs]`）**：[更新 `packages/sdk/` 签名请求头类型定义，并在 `docs/webhooks.md` 补充接入示例。]
3. 将每个 Worker 的自包含任务规格分别写入独立文件（`--spec-file`），在单条并发 Shell 命令中同时拉起所有独立实现 Worker，随后**立即结束当前轮次**等待 Orca 自动唤醒。

## 跨模型双盲对抗代码审查
4. 当各实现 Worker 发送 `worker_done` 交卷后，先用 `worker-read --source auto` 核实其测试确实编译通过并跑完（切勿将审查任务直接硬绑在 `--deps` 上盲目自动触发）。
5. 针对每个实现分支，使用异构 Agent `--agent [审查模型_AGENT: codex]` 启动全新的**双盲对抗审查 Worker**：
   - 仅提供 Diff 对比范围、只读约束（严禁改文件）与分级标准（High / Medium / Low，必须附带精确 `文件路径:行号`）。切勿向审查者透露我们的实现思路，防止锚定偏见。
6. 若审查发现任何 High 或 Medium 级别缺陷，直接通过 `orchestration send --to dispatch:<原实现Worker_ID>` 原地派发修复跟进任务，修完后再让审查 Worker 二次复核。

## 审批门禁与终端清场
7. 在执行分支合并或任何破坏性迁移前，使用 `gate-create` 创建一道人工审批门禁，向我汇总各泳道改动文件、测试通过证据与对抗审查闭环情况。
8. 对已验收完毕且无需继续人工交互的 Worker 调用 `worker-release` 归档输出并回收终端，同时保留各子 Worktree 分支等待我最终检视合入。
```

---

## 3. 受派 Worker 交付报告必备四要素

在生成的每份 `--spec-file` 末尾附上以下四项交付清单，可确保所有 Worker 发回的 `worker_done` 报告格式统一、有据可查：

1. **变更文件清单（Files Modified）**：新增或修改的精确相对路径列表。
2. **验证命令与退出码（Verification Evidence）**：实际执行的 Lint / 测试命令及通过用例数。
3. **边界条件与残余风险（Edge Cases & Risks）**：已验证的异常输入边界或待上游确认的假设。
4. **分支与提交摘要（Diff Readiness）**：当前子 Worktree 是否干净、是否已准备好进入跨模型双盲审查。
