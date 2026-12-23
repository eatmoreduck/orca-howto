🌐 [English](../../06-multi-agent-orchestration/README.md) | **简体中文**

# 06. 多智能体编排

从“单窗口单兵对话”进阶为“多智能体工程指挥官”：在隔离的 Worktree 中并发调度多个监督式 Worker、引入跨模型双盲对抗代码审查、用 Decision Gates 卡控高危变更，并在验收后干净回收终端资源。

> **难度等级**：进阶+（Intermediate+） | **预计耗时**：1.5 小时 | **前置章节**：[05. Orca CLI 与内置 Skills](../05-orca-cli-and-skills/README.md) | **验证版本**：Orca v1.4.320

---

## 1. 核心速查表

| 编排维度 | CLI 命令或聊天入口 |
| :--- | :--- |
| **聊天一键开启编排** | `/orchestration <任务目标>`（在主 Agent 聊天窗口加载内置对齐版 `orchestration` 技能） |
| **Run 生命周期（仅限 Coordinator）** | `orca orchestration run-create --environment local --objective "<目标>" --json`<br>`orca orchestration run-current / run-list / run-show --id <run_id> --json`<br>`orca orchestration run-use --id <run_id> --json` *（受派 Worker 严禁调用 `run-use`）* |
| **Task DAG 依赖图管理** | `orca orchestration task-create --environment local --spec-file <path> [--task-title "<标题>"] [--deps '<json_array>'] --json`<br>`orca orchestration task-list --environment local [--ready] [--brief] --json`<br>`orca orchestration task-update [--id <task_id> --status <status> \| --note '<进度备注>'] --json` |
| **监督式 Worker 操控** | `orca orchestration worker-start --environment local (--task <id> \| --spec-file <path>) --worktree <current\|new-child\|new-top-level\|selector> --agent <id> [--name <wt>] [--model <id>] [--effort <level>] [--keep-open] --json`<br>`orca orchestration worker-show / worker-read --dispatch <dispatch_id> --json`<br>`orca orchestration worker-stop / worker-keep-open / worker-release --dispatch <dispatch_id> --json`<br>`orca orchestration worker-list --environment local [--run <run_id>] [--include-remote] --json` |
| **事件驱动信箱（`ask`/`reply`）** | `orca orchestration send --to <dispatch:id\|run:id\|@all> --subject '<主题>' --body-file <path> [--type <type>] --json`<br>`orca orchestration ask --question '<问题>' [--options <csv>] --json`<br>`orca orchestration reply --id <msg_id> --body '<答复>' --json`<br>`orca orchestration check [--peek] [--format] [--wait] --json`<br>`orca orchestration inbox [--run <run_id> \| --terminal run:<run_id>] [--limit 50] --json` |
| **Decision Gates 审批门禁** | `orca orchestration gate-create --task <task_id> --question '<审批问题>' [--options '<json_array>'] --json`<br>`orca orchestration gate-list [--status pending] [--run <run_id>] --json`<br>`orca orchestration gate-resolve --id <gate_id> --resolution '<决议>' --json` |
| **全局工作区编排总览** | `orca worktree ps [--limit <n>] [--agent-wait] [--json]` |

---

## 2. 编排拓扑与状态流可视化

在 Orca Orchestration 体系下，主会话扮演绑定了 **Run（`run:<id>`）** 的总协调者（**Coordinator**）。它将复杂需求拆解为有向无环任务图（**Task DAG**），向独立 Worktree 或不同模型派发受监督的执行者（**Supervised Workers，`dispatch:<id>`**），在零轮询的事件驱动信箱中通过 `ask`/`reply` 实时答疑，利用 **Decision Gate** 拦住高危迁移或发版节点，并在验收后通过 `worker-release` 归档转录记录、回收终端进程。

```mermaid
flowchart TD
    User["开发者 (/orchestration 或 CLI)"] --> Coord["Coordinator 主智能体 (绑定 run:id)"]
    Coord -->|"1. run-create 与 task-create"| DAG["Task DAG (并行任务规格 + 前后置依赖)"]
    DAG -->|"2. worker-start (new-child)"| WA["Worker A: Claude (隔离分支实现功能)"]
    DAG -->|"2. worker-start (独立审查)"| WB["Worker B: Codex (跨模型双盲对抗审查)"]
    WA -->|"3a. orchestration ask (结束当前轮次)"| Mailbox["事件驱动 Run 信箱 (零轮询)"]
    Mailbox -->|"Orca 自动唤醒 Coordinator"| Coord
    Coord -->|"3b. orchestration reply (唤醒 Worker A)"| WA
    WA -->|"4. send --type worker_done"| Mailbox
    WB -->|"4. send --type worker_done"| Mailbox
    DAG -->|"拦截高危迁移或发版任务"| Gate["Decision Gate 审批门禁 (gate-create / gate-resolve)"]
    Gate -->|"审批放行"| ReleaseTask["下游集成发布任务"]
    Coord -->|"5. worker-read 核验证据并 worker-release"| Archive["归档对话记录并回收 Worker 终端资源"]
```

---

## 3. 核心概念拆解

### 3.1 内置只读子智能体 vs 单向 Handoff vs Orca 监督式 Worker

在动手拆分任务前，先按“是否改冲突文件、是否跨模型、是否需要拿回执行结果”选对工具：

| 协作机制 | 最佳适用场景 | 工作区隔离度与生命周期归属 |
| :--- | :--- | :--- |
| **Agent 自带子智能体（Built-in Subagents）** | 当前工作区内的代码检索、文档阅读与并行只读调研，且无需切换底层模型。 | 共享当前 Agent 进程与同一个工作目录，不产生额外 Worktree 或 Orca 任务行。 |
| **单向全量交接（Full Handoff，`orca-cli`）** | “把这件事丢给另一个 Worktree 去做，我稍后去那边直接跟进，**原窗口不用等结果**”。 | `orca worktree create --no-parent --agent ... --prompt ...`；消息送达后原 Agent 立刻结束，严禁调用 `task-create` 留存跟踪状态。 |
| **Orca 监督式编排（Supervised Workers，`orchestration`）** | 多模块并行改代码（需独立 Worktree 防文件踩踏）、跨模型交叉审查（“让 Codex 审一下 Claude 的改动并汇报”）、DAG 分阶段流水线与审批门禁。 | Coordinator 持有 Run 与 Task 账本；每个 Worker 拥有独立 `dispatch:<id>` 句柄，完工后通过 `worker_done` 唤醒 Coordinator 并纳入终端资源记账。 |

### 3.2 跨模型异构协作：打破单一模型的思维盲区

让同一个模型左手写代码、右手审自己的 Diff，往往会顺着写代码时的错误假设一路滑过去。Orca 的编排层天然解耦了 Coordinator 与 Worker 的宿主 Agent：
- 你可以让 **Claude** 担任主窗口 Coordinator 统筹架构与实现，同时查询 `orca agent models --json`，派发一个独立的 **Codex**（或 Gemini、Antigravity、Cursor、OpenCode）Worker 执行**双盲对抗性代码审查（Blind Adversarial Review）**。
- 无论底层 Worker 按用户偏好是以结构化 Chat 标签页启动，还是以 Terminal TUI 窗格启动，Coordinator 始终使用完全相同的 `dispatch:<dispatch_id>`、`orchestration send` 与 `orchestration worker-read --source auto` 进行操控，彻底抹平形态差异。

### 3.3 Worker 的三重终态与终端资源记账机制

Orca 将“任务结论”、“会话存续”与“进程销毁”严格拆成三个独立维度，既不丢失审查证据，也杜绝僵尸终端失控膨胀：

1. **Settled（任务与派发结算）**：Worker 发送 `--type worker_done --outcome succeeded|failed` 结清当前 Dispatch 与对应 Task。
   - **`succeeded`（已完成）**：只要 Worker 顺利跑完了被交代的检查并产出了证据报告，**即便单测挂了或审查揪出了高危 Bug，也属于 `succeeded`**（发现的问题写在报告正文里呈交 Coordinator 决策）。
   - **`failed`（无法执行）**：仅当 Worker 因缺少仓库权限、环境损坏等客观障碍根本无法做完任务时才报 `failed`。
2. **Ended（会话休眠与自动回收计划）**：在支持自动回收的运行时上，收到 `worker_done` 后系统默认安排在约 2 分钟后自动释放终端（见 `worker-list` 中的 `autoReleaseAt`）；而使用 `new-child` / `new-top-level` 新建工作区的 Worker 或带了 `--keep-open` / `worker-keep-open` 的 Worker 会默认保持打开供人类查阅。即便已关闭，其上下文依然持久化：**同一个 Coordinator 会话直接向 `dispatch:<id>` 发送新邮件（`orchestration send`），即可原地唤醒或重开历史对话续做修复复核**！
3. **Destroyed（进程确认退出与显式 `worker-release`）**：运行 `orca orchestration worker-list --environment local --json` 可以查看每个 Worker 的终端资源状态（`active`、`reclaimable`、`retained`、`released`）。对确认无需人工再进去聊天的已结算 Worker，调用幂等的 `orca orchestration worker-release --dispatch <dispatch_id>` 即可归档转录记录，并精准关闭由该 Worker 创建的专属终端与启动附加标签页（绝不会误关用户手动保留或原本就存在的终端）。

> **静默安全红线**：暂时没声音、等待超时或存活状态显示 `unverifiable`，**绝不等于** Worker 进程已退出。遇到异常先跑 `worker-show` 核实；只要状态仍是 `unverifiable`，严禁往同一目录盲目再开第二个 Worker。

### 3.4 受派 Worker 的职责契约与零轮询唤醒机制

每个被 `worker-start` 拉起的 Worker，都会在首条指令导言（Preamble）中拿到自己的 **Task ID** 与 **Dispatch ID**，并遵守四条铁律：
- **严禁写轮询脚本**：无论是 Coordinator 还是 Worker，都绝对不要写 `while` 循环跑 `orca orchestration check`。外部脚本一旦运行不带 `--peek` 的普通 `check`，就会把信箱里的未读消息直接消费掉，导致 Orca 无法自动唤醒你的 Agent！派发完任务或提完问题后**直接结束当前轮次（End turn）**，消息到达时 Orca 会主动唤醒你。
- **遇阻即问（`ask` 后停手）**：遇到需求边界歧义时运行 `orca orchestration ask --question '...'` 并立即结束本轮；Coordinator 收到唤醒后调用 `orca orchestration reply --id <msg_id> --body '...'`，Orca 会自动带着答案唤醒 Worker 继续干活。
- **静默汇报阶段进度**：中途可通过 `orca orchestration task-update --note '已完成迁移脚本，正在跑集成测试'` 写入 500 字以内的被动进度备注，只更新任务面板而不打扰唤醒 Coordinator。
- **绝对禁止调用 `run-use`**：`run-use` 用于将 Coordinator 重新绑定到某个 Run 并解绑其他 Run，受派 Worker 严禁触碰该命令。

---

## 4. 递进式实战演练

### 演练 1：在聊天中用 `/orchestration` 一键启动并行拆解开发

**目标**：直接在主聊天窗口让 Agent 自动把跨模块需求拆成两个互不干扰的子 Worktree 并行开发，并汇总测试证据。

**步骤 1**：在项目的 Orca 聊天标签页中输入 `/orchestration` 加上并行任务说明（也可以直接复用配套模板 [`./coordinator-playbook.md`](./coordinator-playbook.md)）：

```text
/orchestration 将以下改造拆成两个隔离的子 Worktree 并行推进：
1. Worker `api-rate-limit`：在 `src/middleware/` 下实现令牌桶限流中间件并补齐单元测试。
2. Worker `docs-rate-limit`：在 `docs/api.md` 中补充 `X-RateLimit-*` 响应头说明与 429 错误码示例。
等两个 Worker 全部汇报完成后，核验它们的测试输出并汇总合并建议。
```

**底层自动发生的编排闭环**：
1. 主聊天 Agent 执行 `orca skills get orchestration` 获取与当前二进制完全匹配的编排规范。
2. 主 Agent 将两份自包含的任务规格分别写入独立文件（`--spec-file`），在**同一条后台并发 Shell 命令**中同时调用两次 `worker-start`（单批上限约 4 个，让每个 Agent 约 10 秒的启动就绪耗时彼此重叠）。
3. 派发成功后主 Agent **立即结束当前轮次**，在等待期间零 Token 消耗。
4. 两个子 Worktree 各自完工并发送 `worker_done` 后，Orca 自动唤醒主 Agent，通过 `worker-read` 核对测试日志并向你输出结构化验收报告。

---

### 演练 2：通过 CLI 手动创建 Run、编排前后置 Task DAG 并派发 Worker

**目标**：在终端中显式创建 Run，构建“两个并行前置任务 `T1` + `T2` 解锁下游集成任务 `T3`”的 DAG，筛选就绪任务并并发拉起 Supervised Workers。

**步骤 1**：加载第 05 章的 CLI 解析器，并在所有本地编排命令上显式固定 `--environment local`（防止环境变量 `ORCA_ENVIRONMENT` 把命令路由到其他远程机器）：

```bash
source ./zh/05-orca-cli-and-skills/resolve-orca-cli.sh
ORCA_BIN="$(resolve_orca_cli)"

RUN_JSON=$("$ORCA_BIN" orchestration run-create \
  --environment local \
  --objective "Webhook 重试流水线重构" \
  --json)
echo "$RUN_JSON"

# 随时查看当前协调会话绑定的 Run
"$ORCA_BIN" orchestration run-current --environment local --json
```

**步骤 2**：将多行任务规格写入独立文件（避开复杂的引号转义和容易挂死终端的 Heredoc），注册 `T1`、`T2` 以及依赖它们的 `T3`：

```bash
WORK_DIR="$(mktemp -d)"

cat <<'EOF' > "$WORK_DIR/t1-schema.md"
为 webhook_deliveries 表新增 idempotency_key 与 next_retry_at 字段迁移脚本。
交付物：迁移 SQL 文件 + Schema 单元测试通过输出。
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/t2-backoff.md"
在 src/webhooks/backoff.ts 中实现带随机抖动（Jitter）的指数退避计算模块。
交付物：覆盖第 1..6 次重试间隔边界的单元测试结果。
Placement: this machine (local), the user named it.
EOF

T1_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "Webhook 表结构迁移" --spec-file "$WORK_DIR/t1-schema.md" --json)
T2_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "指数退避算法模块" --spec-file "$WORK_DIR/t2-backoff.md" --json)

T1_ID=$(printf '%s' "$T1_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("task",{}).get("id") or d.get("result",d).get("id",""))')
T2_ID=$(printf '%s' "$T2_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("task",{}).get("id") or d.get("result",d).get("id",""))')

cat <<'EOF' > "$WORK_DIR/t3-verify.md"
联调表结构迁移与指数退避模块，运行完整的 Webhook 集成测试套件。
Placement: this machine (local), the user named it.
EOF

"$ORCA_BIN" orchestration task-create \
  --environment local \
  --task-title "Webhook 集成联调验证" \
  --spec-file "$WORK_DIR/t3-verify.md" \
  --deps "[\"$T1_ID\",\"$T2_ID\"]" \
  --json
```

**步骤 3**：用 `task-list --ready` 查看当前已解锁可执行的任务（此时 `T3` 因前置未完成不会出现在就绪列表中），并在一条并发命令中派发 `T1` 和 `T2`：

```bash
# 仅列出当前无阻塞、可立即启动的就绪任务
"$ORCA_BIN" orchestration task-list --environment local --ready --brief

# 并发拉起两个独立子 Worktree 的监督式 Worker，各自独立保存回执与错误日志
"$ORCA_BIN" orchestration worker-start --environment local --task "$T1_ID" --worktree new-child --name webhook-schema --agent claude --json >"$WORK_DIR/w1.out" 2>"$WORK_DIR/w1.err" & p1=$!
"$ORCA_BIN" orchestration worker-start --environment local --task "$T2_ID" --worktree new-child --name webhook-backoff --agent claude --json >"$WORK_DIR/w2.out" 2>"$WORK_DIR/w2.err" & p2=$!
wait "$p1" "$p2"
cat "$WORK_DIR/w1.out" "$WORK_DIR/w2.out"
```

> **`--deps` 依赖设计实战心法**：只要前置任务以 `worker_done --outcome succeeded` 正常交卷，**哪怕它在报告里列出了测试失败或问题，也会自动解锁 `--deps` 下游任务**！因此，凡是要求“必须等我先审阅完报告确认零问题才允许启动”的下游动作，不要硬绑在 `--deps` 上，而应由 Coordinator 读完 `worker-read` 确认无误后再手动触发。

---

### 演练 3：跨模型双盲对抗评审与信箱异步问答（`ask` / `reply`）

**目标**：主 Agent（如 Claude）写完代码后，派发一个独立的 Codex Worker 做只读双盲安全审查（不向审查者剧透实现思路，防止锚定效应），演示中途 `ask`/`reply` 答疑、修复后原地复用同一 Worker 复核，最后用 `worker-release` 释放终端。

**步骤 1**：查询本机已安装模型，编写自包含的双盲审查规格文件并启动 Codex Worker：

```bash
"$ORCA_BIN" agent models --json

REVIEW_SPEC="$(mktemp)"
cat <<'EOF' > "$REVIEW_SPEC"
对当前分支 `git diff origin/main...HEAD` 执行对抗性安全与并发正确性审查。
约束条件：纯只读审计，严禁修改任何源码文件。
重点排查：
1. 重试路径下的非幂等副作用与并发竞态条件；
2. 未校验外部输入、签名绕过或注入风险；
3. 异常分支漏掉的状态回滚。
交付物：按 High / Medium / Low 分级的问题清单，每项必须附精确的 `文件路径:行号` 证据。
Placement: this machine (local), the user named it.
EOF

REV_START=$("$ORCA_BIN" orchestration worker-start \
  --environment local \
  --task-title "Codex 双盲安全审查" \
  --spec-file "$REVIEW_SPEC" \
  --worktree current \
  --agent codex \
  --json)
echo "$REV_START"
```

**步骤 2**：当 Codex Worker 对某处业务边界有疑问时，通过 `ask` / `reply` 完成零轮询异步问答：

```bash
# [Worker 侧行为]：发出问题后立刻结束当前轮次，静候唤醒
# "$ORCA_BIN" orchestration ask --question 'Webhook 签名是在上游 API 网关已完成验签，还是必须在本服务内独立验签？' --json

# [Coordinator 侧操作]：使用 --peek 只读预览未读信箱（不误吞消息），或直接处理唤醒消息
"$ORCA_BIN" orchestration check --environment local --peek --format --json

# 按消息 ID 回复答案 —— Orca 会自动将答案投递并唤醒等待中的 Codex Worker
"$ORCA_BIN" orchestration reply \
  --environment local \
  --id "<msg_id>" \
  --body '必须在本服务内独立完成 HMAC 验签；任何缺失验签的入口请直接标为 High 级别漏洞。' \
  --json
```

**步骤 3**：收到 `worker_done` 后读取完整审查结论；修完 Bug 后直接向该已完成 Worker 的 `dispatch:<id>` 发送 Follow-up 邮件原地唤醒复核，彻底通过后调用 `worker-release` 归档释放：

```bash
DISPATCH_ID="<worker_start_返回的_dispatch_id>"

# 读取受限输出记录（--source auto 同时兼容 Chat 型和 Terminal 型 Worker）
"$ORCA_BIN" orchestration worker-read --environment local --dispatch "$DISPATCH_ID" --source auto --limit 80 --json

# 无需重开第二个审查 Worker！直接向已结算的 dispatch:<id> 发信即可原地续接复核任务
"$ORCA_BIN" orchestration send \
  --environment local \
  --to "dispatch:$DISPATCH_ID" \
  --subject '复核 HMAC 恒定时间比较修复' \
  --body '请重新检查最新提交后的 src/webhooks/verify.ts，确认 High-1 签名时序漏洞是否已彻底消除。' \
  --json

# 复核通过且不再需要人工进入该会话交互后，显式回收其终端资源
"$ORCA_BIN" orchestration worker-release --environment local --dispatch "$DISPATCH_ID" --json
```

---

### 演练 4：用 Decision Gates 卡控高危任务并用 `worktree ps` 全局巡检

**目标**：为高危的数据库旧列删除或生产发版任务挂上 **Decision Gate** 审批卡点，使用 `orca worktree ps` 全局巡检所有工作区动态，并在审批后放行门禁。

**步骤 1**：创建高危清理任务，并调用 `gate-create` 附加带结构化选项的阻塞门禁：

```bash
GATE_TASK_JSON=$("$ORCA_BIN" orchestration task-create \
  --environment local \
  --task-title "删除 legacy_webhook_tokens 历史字段" \
  --spec "在影子读零命中验证通过后执行旧字段清理迁移。" \
  --json)

GATE_TASK_ID=$(printf '%s' "$GATE_TASK_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("task",{}).get("id") or d.get("result",d).get("id",""))')

GATE_JSON=$("$ORCA_BIN" orchestration gate-create \
  --environment local \
  --task "$GATE_TASK_ID" \
  --question '过去 24 小时影子读旧字段命中为 0，是否批准执行 DROP COLUMN legacy_webhook_tokens？' \
  --options '["approve-drop","extend-shadow-24h","abort"]' \
  --json)
echo "$GATE_JSON"
```

**步骤 2**：列出所有待决审批门禁，并用 `orca worktree ps --agent-wait` 一眼巡检全局所有 Worktree 与 Worker 是否卡在等待人工输入提示符上：

```bash
# 查询当前 Run 下所有处于 pending 状态的审批门禁
"$ORCA_BIN" orchestration gate-list --environment local --status pending --json

# 跨所有工作区的紧凑编排总览（--agent-wait 会标注停在人类确认提示符上的会话）
"$ORCA_BIN" worktree ps --limit 20 --agent-wait --json

# 查看当前 Run 的 Worker 终端资源占用账本
"$ORCA_BIN" orchestration worker-list --environment local --json
```

**步骤 3**：架构师确认无误后通过 `gate-resolve` 放行门禁，并通过 `inbox` 回溯整场 Run 的完整通信审计轨迹：

```bash
GATE_ID=$(printf '%s' "$GATE_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("gate",{}).get("id") or d.get("result",d).get("id",""))')

"$ORCA_BIN" orchestration gate-resolve \
  --environment local \
  --id "$GATE_ID" \
  --resolution 'approve-drop' \
  --json

# 不影响任何未读队列，完整审计该 Run 下的全部收发信件历史
"$ORCA_BIN" orchestration inbox --environment local --run "<run_id>" --limit 30 --json
```

---

## 5. 本章配套模板导览

| 文件路径 | 适用场景与功能 | 一键复制 / 运行命令 |
| :--- | :--- | :--- |
| [`./coordinator-playbook.md`](./coordinator-playbook.md) | 可直接发给主 Agent 聊天的 `/orchestration` 高阶指挥官剧本：一键串起多子 Worktree 并行开发、跨模型双盲对抗评审、Decision Gate 审批与终端回收。 | `cp ./zh/06-multi-agent-orchestration/coordinator-playbook.md ./prompts/coordinator-playbook.md` |
| [`./fanout-review-dag.sh`](./fanout-review-dag.sh) | 基于真实 CLI 签名的多阶段编排脚本示例：演示 `--spec-file` 任务图构建、Decision Gate 创建、并发 Worker 拉起与 `worktree ps` 状态巡检（默认运行安全的 `--dry-run` 预览模式）。 | `bash ./zh/06-multi-agent-orchestration/fanout-review-dag.sh --dry-run` |

---

## 6. 最佳实践与避坑对照表（Do's & Don'ts）

| ✅ 推荐做法（Do's） | ❌ 常见误区（Don'ts） |
| :--- | :--- |
| 本地编排命令（`run-create`、`task-create`、`worker-start`、`worker-list`）统一显式加上 `--environment local`。 | 切勿在可能存在 `ORCA_ENVIRONMENT` 环境变量的 Shell 中省略 `--environment local`，否则极易把 Task 和 Worker 建到不同主机上。 |
| 将独立的任务规格写入 `--spec-file`，在**单条后台并发 Shell 命令**中同时拉起（每批最多约 4 个），随后**立即结束当前轮次**。 | 严禁编写后台轮询脚本循环调用不带 `--peek` 的 `orchestration check`——它会把未读邮件直接消费掉，导致 Orca 无法唤醒你的 Agent。 |
| 仅在 Coordinator 需要恢复接管某个历史 Run 时调用 `run-use --id <run_id>`；只读查看用 `run-show`。 | **受派 Worker 严禁调用 `orca orchestration run-use`** 抢夺或解绑 Coordinator 的 Run 归属权。 |
| 统一使用 `orca orchestration worker-read --dispatch <id> --source auto` 读输出，用 `orchestration send --to dispatch:<id>` 发指令。 | 不要假设每个 Worker 都有终端句柄，更不要用 `orca terminal send` 硬塞输入（Chat 型 Worker 根本没有终端句柄）。 |
| 多行 `--spec` 与 `--body` 一律写文件传 `--spec-file` / `--body-file`，简短主题和问题用单引号包裹防 `$()` 展开。 | 切勿在 Agent 的 Shell 工具调用中使用 Heredoc（`<<EOF`）或 Here-string（`<<<`），极易导致子进程挂起。 |
| 对新建子工作区（默认 `keepOpenByDefault`）且已验收完毕无需继续人工对话的 Worker，及时执行 `worker-release`。 | 不要在长周期编排后任由十几个已完工的 Worker 终端一直挂在后台占满内存。 |

---

## 7. 故障排查（Troubleshooting）

- **`worker-start` 报 `agent_readiness` 超时，或返回带有 `failedStage` 字段的失败回执**
  - **原因**：目标主机未安装 `--agent` 指定的 CLI、仓库 `orca.yaml` 的 `wait-for-setup` 钩子卡住，或创建中途某一步异常中断。
  - **解法**：先运行 `orca agent installed --json` 确认 Agent ID 拼写有效。**凡是回执中带有 `failedStage`，绝对禁止原样盲目重跑 `worker-start`**！请先执行 `orca orchestration worker-list --environment local --json` 与 `worker-show` 排查已创建的残留资源，对启动失败遗留的孤立终端用 `worker-release` 安全回收。
- **Coordinator 收到 `escalation` 告警：`stopReason: "lost"` 与 `stopReason: "exited"` 的区别处理**
  - **原因**：`exited` 代表已确证 Worker 进程尚未发送 `worker_done` 就退出了；而 `lost` 代表状态失联（例如窗格被关、客户端重启恢复未确证等），**原 Agent 此时可能仍在后台改文件**！
  - **解法**：遇到 `lost` 必须先跑 `orca orchestration worker-show --dispatch <id> --json`。只要 `liveness` 仍为 `unverifiable`，**立即停止自动恢复并向用户如实汇报不确定状态**，绝不能在同一目录拉起第二个 Agent 造成代码踩踏。只有确证 `exited` 后，才用 `worker-start --task <task_id> --retry-of <dispatch_id>` 重试（注意：同一 `--retry-of` 链条连续崩溃 3 次会触发 `circuit_broken` 熔断）。
- **向已完成的 Worker 发送后续任务时报错 `consumer_fenced` 或 `dispatch_inactive`**
  - **原因**：只有当初启动该 Worker 的同一个 Coordinator 聊天会话才有权原地重开它（否则触发 `consumer_fenced` 隔离保护）；或旧版配对远程服务器尚未支持远程 Worker 续接（`dispatch_inactive`）。
  - **解法**：改用 `orca orchestration worker-start --worktree <该工作区选择器> --agent <id> --spec-file ...` 在目标工作区启动一个新的监督式 Worker。
- **在 Windows `cmd.exe` 下执行 `orca.cmd orchestration send` 或 `reply` 被拒绝**
  - **原因**：Windows 批处理包装器 `orca.cmd` 无法安全转义任意复杂消息体，Orca 为防止消息损坏主动拦截。
  - **解法**：直接调用 `orca.exe`（或在 PowerShell / Git Bash 中执行），并通过 `--body-file <path>` 传入正文文件。

---

## 8. 课后自测与上下章导航

在 Orca 中打开本仓库，运行以下交互式闯关命令检验你对多智能体 DAG 编排与跨模型审查的掌握程度：

```text
/lesson-quiz 06-multi-agent-orchestration
```

- **官方文档参考**：[Orca 官方文档](https://orca.dev/docs)

[← 上一章：05. Orca CLI 与内置 Skills](../05-orca-cli-and-skills/README.md) | [下一章：07. Orca Bots 与定时自动化 →](../07-orca-bots-and-automations/README.md)
