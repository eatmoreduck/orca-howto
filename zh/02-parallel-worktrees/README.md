🌐 [English](../../02-parallel-worktrees/README.md) | **简体中文**

# 02. 并行 Worktree 与隔离开发

> 在同一个代码仓库上同时并行推进 3 到 10 个编程 Agent，彻底杜绝文件互相覆盖、`.git/index.lock` 锁冲突与 `.env` 漏配，并让 Orca 自动接管本地预览端口探测与已合并分支的磁盘回收。
>
> **难度等级**：入门+ | **预计耗时**：45 分钟 | **前置章节**：[01. 快速上手与核心心智模型](../01-quickstart-and-mental-model/README.md) | **验证版本**：Orca v1.4.320

---

## 核心速查表

| 常见操作 | CLI 命令 | 核心参数与说明 |
| --- | --- | --- |
| 设置新建 Worktree 默认基线分支 | `orca repo set-base-ref --repo <selector> --ref origin/main` | 确保所有独立新任务统一从干净的远端主干切出 |
| 创建隔离 Worktree 并派发 Agent | `orca worktree create --name feat-auth --no-parent --agent claude --prompt "..."` | 可叠加 `--model`、`--effort`、`--setup run\|skip\|inherit` 或 `--activate` |
| 列出已托管的 Worktree | `orca worktree list [--repo <selector>] --json` | 返回 `<repoId>::<worktreePath>` 完整 ID、分支与关联元数据 |
| 跨工作区查看 Agent 紧凑摘要 | `orca worktree ps [--limit <n>] [--agent-wait] --json` | 一屏汇总所有 Worktree 与文件夹工作区的活跃 Agent 状态及寻址信息 |
| 查看当前或指定 Worktree 详情 | `orca worktree current --json` / `orca worktree show --worktree <selector>` | 选择器支持 `active`、`name:<名称>`、`branch:<分支>`、`id:<ID>`、`path:<路径>` |
| 在界面中聚焦/唤醒指定 Worktree | `orca worktree activate --worktree <selector>` | 切换到目标工作区（若绑定了休眠中的云端沙箱 Recipe 会自动将其唤醒） |
| 更新侧边栏状态卡片与备注 | `orca worktree set --worktree active --comment "..." --workspace-status in-review` | 状态支持 `todo`、`in-progress`、`in-review`、`completed`；支持 `--unread` / `--read` |
| 自动探测工作区监听端口 | `orca ports [--worktree <selector>] [--all] --json` | 免敲 `lsof`；直接返回该工作区的 `port`、`pid`、`processName` 与 `advertisedUrl` |
| 安全移除 Worktree | `orca worktree rm --worktree name:feat-auth [--run-hooks] [--force]` | 同步清理 Orca 状态与 Git 记录（出于安全保护拒绝传 `current`/`active`，须传明确选择器） |
| 查看或开关自动清理规则 | `orca workspace cleanup rules [--json]` / `rules set --rule merged --on` | 6 类规则：`merged`、`unchanged`、`inactive`、`bot-workspaces`、`automation-runs`、`orchestration-workers` |
| 预览、执行清理与查看审计报告 | `orca workspace cleanup preview` / `run` / `report` | `preview` 只读零删除，并逐条解释其余工作区被保留的具体判定原因 |

---

## 底层原理可视化：为什么并行 Agent 必须隔离

让两个以上的 Agent 挤在同一个工作目录里改代码，几乎必然酿成事故：Agent A 刚改到一半的 `schema.ts` 被 Agent B 顺手覆盖，其中一个执行 `git checkout` 瞬间撞上 `.git/index.lock` 报错，两边拉起的本地开发服务器还因为争抢 `3000` 端口双双崩溃。

Orca 将**托管式 Git Worktree** 深度集成进运行时底座：所有并行任务共享同一份底层 `.git` 对象库（秒级切出新目录，无需重复克隆几个 GB 的历史记录），但每个任务各自拥有独立的文件目录、`orca.yaml` 自动化初始化钩子、独立的监听端口追踪与独立的 Agent 会话。

```mermaid
flowchart TB
    subgraph Bad["反面模式：单目录多开 Agent 混战"]
        SingleDir["单一检出目录 (/repo)"]
        BadA["Agent A (重构登录模块)"] -->|"直接覆盖未提交文件"| SingleDir
        BadB["Agent B (修复账单 Bug)"] -->|"争抢 .git/index.lock 与 3000 端口"| SingleDir
    end

    subgraph Good["Orca 模式：托管式并行 Git Worktree"]
        GitStore["共享底层 .git 对象库 (秒级创建 / 零重复克隆体积)"]

        GitStore --> WT1["Worktree 1: feat-auth (Claude + 端口 3001)"]
        GitStore --> WT2["Worktree 2: fix-billing (Codex + 端口 3002)"]
        GitStore --> WT3["Worktree 3: spike-cache (Antigravity + 单测隔离)"]

        Setup["orca.yaml (scripts.setup: 自动软链 .env 与缓存装包)"] -.-> WT1
        Setup -.-> WT2
        Setup -.-> WT3
    end
```

---

## 核心概念拆解

### 1. Orca 托管 Worktree 与原生 Git Worktree 的区别

手动敲 `git worktree add` 只是在磁盘上多检出了一个文件夹；而通过 `orca worktree create` 创建的**托管 Worktree** 是 Orca 状态图中的一等公民：

- **双段式唯一寻址 ID**：采用 `<repoId>::<worktreePath>` 标准格式（如 `repo-8f2a::/Users/me/orca/workspaces/app/feat-auth`），同时支持 `name:feat-auth`、`branch:feat-auth`、`issue:273` 或 `active` 等语义化选择器。
- **完整上下文绑定**：每个 Worktree 独立保存归属它的 Chat 标签页、WebGL 分屏终端布局、内嵌浏览器标签页、关联的 PR / Linear / Jira 链接（`--pr`、`--linear-issue`、`--reference`）以及侧边栏进度备注卡片（`--comment` 与 `--workspace-status`）。
- **默认后台静默并发**：传入 `--agent` 创建 Worktree 时，新 Agent 默认在后台静默启动干活，不会强行打断你当前正在阅读或编码的窗口（除非你主动传入 `--activate`）。

### 2. Worktree 血缘关系：独立顶层任务与父子派生任务

当并行工作区变多时，Orca 通过血缘关系（Lineage）让左侧导航树保持井井有条：

- **独立顶层任务（`--no-parent`）**：适用于互不依赖的新需求、线上 Bug 修复或多方案“赛马对比”。此时不传 `--base-branch`，Orca 会自动基于仓库设定的默认主干基线（可通过 `orca repo set-base-ref --repo <selector> --ref origin/main` 固定）创建干净分支。
- **父子派生任务（`--parent-worktree active`）**：适用于把当前正在开发的大特性拆出子调研任务或关联评审工作区，侧边栏会自动将其挂载在父工作区下方。注意 `--no-parent` 控制的是 Orca 导航树层级；仅当你确实需要基于某个未合并分支继续堆叠提交（Stacked PRs）时，才显式传入 `--base-branch <ref>`。

### 3. 用 `orca.yaml` 实现新建 Worktree 零手工初始化

全新检出的 Git Worktree 里默认没有被 `.gitignore` 忽略的 `.env` 密钥文件，也没有 `node_modules/` 或 `.venv/`。只需在项目根目录提交一份 `orca.yaml`，即可彻底消除每次新建工作区后的手工搬砖：

- **`scripts.setup`**：新 Worktree 创建后自动执行的初始化脚本。Orca 会自动注入三个极其实用的内置路径变量——`$ORCA_ROOT_PATH`（主仓库检出根目录）、`$ORCA_WORKTREE_PATH`（当前新建 Worktree 的路径）与 `$ORCA_WORKSPACE_NAME`（工作区名称），一行软链即可把主目录的 `.env` 共享过来并执行离线缓存装包。
- **`setupAgentStartupPolicy`**：推荐设为 `wait-for-setup`，让随工作区一同启动的 Agent 等待 `scripts.setup` 把依赖装完后再开始跑编译和单测，避免因依赖尚未装好而陷入“误报缺失模块”的无效排错（若纯读文档调研也可设为 `start-immediately`）。
- **`scripts.archive`**：工作区归档或执行 `orca worktree rm --run-hooks` 移除前触发的清理钩子，适合自动停掉该分支专属的本地容器或删除临时数据库 Schema。

### 4. 端口自动探测与磁盘生命周期自动回收

- **免 `lsof` 端口感知（`orca ports`）**：只要开发服务器在托管 Worktree 内启动，Orca 就会通过进程工作目录（`cwd`）或命令行自动把监听端口归属到该工作区，并提取终端输出的预览地址 `advertisedUrl`。运行 `orca ports --worktree name:feat-auth --json` 即可精准拿到任一并行分支的本地服务地址。
- **带护栏的磁盘自动回收（`orca workspace cleanup`）**：高频并行一周往往会攒下几十个 Worktree。Orca 内置了 6 类主机级自动清理规则（`merged` 已合并、`unchanged` 无改动、`inactive` 长期闲置、`bot-workspaces`、`automation-runs`、`orchestration-workers`）。随时执行 `orca workspace cleanup preview` 即可在不删一分一毫的前提下，看清哪些过期工作区可被回收，以及未合并/有未提交改动的活跃工作区为何被安全保护（`evaluation`）。

---

## 递进式实战演练

### 演练 1：一行命令创建带初始任务与指定 Agent 的隔离 Worktree

在已注册的仓库中，先固定一次默认基线分支，再派发一个在后台独立推进特性的 Claude 工作区。

```bash
# 1. 将仓库未来的新 Worktree 默认切出基线固定为 origin/main
orca repo set-base-ref --repo name:my-app --ref origin/main --json

# 2. 创建独立 Worktree 并在后台直接启动 Claude 执行任务
orca worktree create \
  --name feat-auth \
  --no-parent \
  --agent claude \
  --prompt "审查现有会话鉴权中间件，为鉴权失败路径补齐 request-id 结构化日志，并运行相关单元测试验证。" \
  --comment "补充鉴权失败 request-id 日志" \
  --json
```

你会发现当前窗口焦点丝毫未受干扰——`feat-auth` 已经在后台独立目录开工了！随时可在终端全局巡检进度或切过去验收：

```bash
# 一屏查看所有并行 Worktree 中 Agent 的实时状态
orca worktree ps --limit 10

# 更新侧边栏卡片状态并标上未读红点提醒自己评审，随后切入该工作区
orca worktree set --worktree name:feat-auth --workspace-status in-review --unread --json
orca worktree activate --worktree name:feat-auth --json
```

### 演练 2：“赛马模式”——把同一棘手 Bug 同时交给 3 个 Agent 并行求解

遇到难以定位的并发竞态 Bug 或没有标准答案的重构方案时，最高效的打法是**用空间换确定性**：把同一份需求同时发给 3 个完全隔离的 Worktree，让不同模型或不同技术约束同时“赛马”，最后横向择优。

```bash
PROMPT="修复结算表单快速双击提交时的并发竞态 Bug，补充可稳定复现与验证的回归测试，并启动本地开发服务供我验证。"

# 选手 A：Claude Code 常规解法
orca worktree create --name race-checkout-claude --no-parent \
  --agent claude --prompt "$PROMPT" --comment "赛马 A：Claude" --json

# 选手 B：Codex 开启高强度推理（--effort high）
orca worktree create --name race-checkout-codex --no-parent \
  --agent codex --effort high --prompt "$PROMPT" --comment "赛马 B：Codex (High)" --json

# 选手 C：限定使用显式有限状态机且零新增依赖
orca worktree create --name race-checkout-fsm --no-parent \
  --agent claude --prompt "$PROMPT 要求采用显式有限状态机（FSM）Reducer 实现，禁止引入任何新依赖。" \
  --comment "赛马 C：显式状态机方案" --json
```

> 本章配套的 [`race-three-agents.sh`](./race-three-agents.sh) 脚本已将上述多路并发派单封装为一条命令，开箱即用！

等待几分钟后，并行查看三位选手的完成状态及各自绑定的本地预览端口：

```bash
# 查看三路工作区的 Agent 执行进展
orca worktree ps

# 直接读取各分支开发服务器自动分配的监听端口与预览 URL
orca ports --worktree name:race-checkout-claude --json
orca ports --worktree name:race-checkout-codex --json
```

挑出最优雅的一路合并后，其余两路实验分支用 `orca worktree rm` 秒级销毁，主工作区全程一尘不染。

### 演练 3：编写 `orca.yaml` 自动软链 `.env` 并安装依赖

在你的**主仓库检出根目录**新建一份 `orca.yaml` 并提交到主分支，从此以后每一个新建 Worktree 打开即具备完整运行环境。

```yaml
# orca.yaml — 项目级 Worktree 生命周期自动化钩子
setupAgentStartupPolicy: wait-for-setup

scripts:
  setup: |
    set -euo pipefail
    echo "==> 正在初始化 Worktree: $ORCA_WORKSPACE_NAME"

    # 若主检出目录存在 .env，则自动软链到新建 Worktree 中
    if [ -f "$ORCA_ROOT_PATH/.env" ] && [ ! -e "$ORCA_WORKTREE_PATH/.env" ]; then
      ln -s "$ORCA_ROOT_PATH/.env" "$ORCA_WORKTREE_PATH/.env"
      echo "已从主工作区软链 .env"
    fi

    # 自动识别锁文件并优先利用本地缓存极速安装依赖
    if [ -f "pnpm-lock.yaml" ]; then
      pnpm install --frozen-lockfile --prefer-offline
    elif [ -f "package-lock.json" ]; then
      npm ci --prefer-offline --no-audit
    elif [ -f "uv.lock" ]; then
      uv sync --frozen
    fi

  archive: |
    echo "==> 正在归档清理 Worktree: $ORCA_WORKSPACE_NAME"
```

立刻用 `--setup run` 新建一个测试工作区检验自动化效果：

```bash
orca worktree create --name test-orca-yaml --no-parent --setup run --activate --json
```

Orca 会自动执行 `scripts.setup` 完成 `.env` 软链与依赖就绪，并在环境完全绿灯后才放行 Agent 启动。

### 演练 4：用 Workspace Cleanup 规则与预览安全回收过期 Worktree

迭代收尾时，无需逐个目录排查哪些分支已合并，直接交给 Orca 的清理引擎做带安全护栏的批量回收。

```bash
# 1. 查看当前主机的 6 类自动清理规则与保护阈值
orca workspace cleanup rules

# 2. 开启“已合并工作区（merged）”自动清理规则
orca workspace cleanup rules set --rule merged --on

# 3. 执行只读预览：看清哪些工作区会被清理，以及其余工作区为何被保护保留
orca workspace cleanup preview --json

# 4. 确认无误后立即执行一次安全清理，并查看清理记录报告
orca workspace cleanup run --json
orca workspace cleanup report
```

如果想立刻定点删除刚才用于测试的单个工作区，并触发 `orca.yaml` 中的 `archive` 钩子：

```bash
orca worktree rm --worktree name:test-orca-yaml --run-hooks --json
```

---

## 本章配套模板导览

本章目录下提供了 3 份可直接复用到实际工程中的模板与脚本：

| 文件名 | 适用场景 | 一键复制 / 运行命令 |
| --- | --- | --- |
| [`orca.yaml`](./orca.yaml) | 生产级 Worktree 初始化与归档钩子配置（自动软链 `.env` / `.env.local`，智能适配 pnpm / npm / yarn / bun / uv 缓存装包） | `cp zh/02-parallel-worktrees/orca.yaml /path/to/your-repo/orca.yaml` |
| [`race-three-agents.sh`](./race-three-agents.sh) | 一键并发拉起 3 个隔离 Worktree 进行多 Agent / 多策略“赛马对比”的自动化脚本 | `cp zh/02-parallel-worktrees/race-three-agents.sh ./ && chmod +x ./race-three-agents.sh` |
| [`cleanup-checklist.md`](./cleanup-checklist.md) | 团队并行 Worktree 命名规范、`workspace cleanup` 推荐规则矩阵与删除前安全核对清单 | `cp zh/02-parallel-worktrees/cleanup-checklist.md ./` |

---

## 最佳实践与避坑对照表

| ✅ 推荐做法 | ❌ 常见误区 |
| --- | --- |
| 始终通过 `orca worktree create` 与 `orca worktree rm` 增删工作区，保持状态图一致 | 当着 Orca 打开的终端直接手动 `rm -rf` 目录或跑裸 `git worktree remove` |
| 在 `orca.yaml` 的 `scripts.setup` 中从 `$ORCA_ROOT_PATH` 软链本地 `.env` | 把明文 API Key 或私密 Token 直接硬编码写进要提交到 Git 的 `orca.yaml` 中 |
| 在强依赖编译/类型检查的项目中配置 `setupAgentStartupPolicy: wait-for-setup` | 让 Agent 在 `node_modules` 还没装完时就开跑单测，导致误判环境损坏反复折腾 |
| 批量派发后台或赛马任务时不加 `--activate`，保持当前工作视线不被打断 | 在循环创建脚本里加 `--activate` 或旧版 `--run-hooks`（每建一个都会强行切一次界面标签） |
| 批量清理前养成先跑 `orca workspace cleanup preview` 核对 `evaluation` 的习惯 | 未确认是否有未推送本地提交前，盲目给 `orca worktree rm` 加上 `--force` |

---

## 故障排查

### 1. 新建的 Worktree 启动报错提示缺少 `.env` 环境变量

**原因**：`.env` 被列入了 `.gitignore`，Git 检出新 Worktree 时不会自动携带未跟踪文件。
**解法**：在主分支的 `orca.yaml` `scripts.setup` 中加入 `ln -sf "$ORCA_ROOT_PATH/.env" "$ORCA_WORKTREE_PATH/.env"`，并确保新建分支所基于的主干分支上已包含该 `orca.yaml`。

### 2. 执行 `orca worktree rm --worktree current` 被直接拒绝

**原因**：为了防止脚本或 Agent 在当前终端里“自杀式”误删自己所在的工作目录，`orca worktree rm` 显式禁止传入 `current` 或 `active`。
**解法**：复制报错信息中提示的精确选择器（如 `id:<repoId>::<path>` 或 `name:<名称>`），切回主工作区终端执行删除。注意：如果确实在被删工作区自己的会话里对该精确 ID 执行删除，Orca 返回 `stopsCaller: true` 后会立即终止当前会话以完成卸载。

### 3. 之前用原生 `git worktree add` 建的目录没显示在 Orca 侧边栏

**原因**：非 Orca 创建的外部 Worktree 可能被仓库或全局可见性策略隐藏。
**解法**：执行以下命令开启该仓库的外部 Worktree 显示：

```bash
orca repo set --repo name:my-app --external-worktree-visibility show --json
```

后续建议统一使用 `orca worktree create`，一步到位完成检出、跑 `orca.yaml` 钩子与启动 Agent。

### 4. 明明起了本地服务，`orca ports` 却返回空列表

**原因**：该服务进程的工作目录不在当前 Worktree 路径下，或者当前是一个普通文件夹工作区（`--kind folder`，Orca 不会将端口单独绑定到普通文件夹）。
**解法**：加上 `--all`（`orca ports --all --json`）扫描当前主机上的全部监听端口；日常开发尽量在目标 Git Worktree 的 Orca 终端内启动服务，以便自动捕获 `advertisedUrl`。

---

## 课后自测与章节导航

想检验自己对并行 Worktree 血缘关系、`orca.yaml` 环境变量以及自动清理规则的掌握程度？直接在 Orca 中运行本章闯关测验：

```text
/lesson-quiz 02-parallel-worktrees
```

- **官方文档参考**：[Orca Docs](https://orca.dev/docs)

[← 上一章：01. 快速上手与核心心智模型](../01-quickstart-and-mental-model/README.md) | [下一章：03. AI Diff 评审与 Git 闭环 →](../03-review-diff-and-git/README.md)
