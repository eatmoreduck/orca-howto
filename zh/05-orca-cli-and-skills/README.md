🌐 [English](../../05-orca-cli-and-skills/README.md) | **简体中文**

# 05. Orca CLI 与内置 Skills

把正在运行的 Orca 变成可编程的多智能体控制平面：从任意 Shell 脚本或编码 Agent 中安全操控 Worktree、托管终端、Agent 会话与版本自对齐的 Skills 体系。

> **难度等级**：进阶（Intermediate） | **预计耗时**：1 小时 | **前置章节**：[04. 内置浏览器与 Design Mode](../04-browser-and-design-mode/README.md) | **验证版本**：Orca v1.4.320

---

## 1. 核心速查表

| 操作场景 / 工作流 | CLI 命令或 UI 路径 |
| :--- | :--- |
| **跨平台 CLI 解析优先级** | `1. $ORCA_CLI_COMMAND` → `2. orca-dev`（当存在 `$ORCA_DEV_REPO_ROOT`）→ `3. orca-ide`（Linux 外部终端）→ `4. orca` |
| **检查应用与运行时就绪状态** | `orca status --json` |
| **导出机器可读的命令 Schema** | `orca agent-context --json` |
| **全文检索历史 Agent 对话** | `orca search --index-status --json` / `orca search "<phrase>" [--scope conversation\|all] [--agent <id>] [--since <iso>] [--fresh] --json` |
| **开启历史会话索引（UI 开关）** | `Settings → Agent Session History`（仅限人类用户在界面开启，CLI 无开启开关） |
| **操控工作区托管终端** | `orca terminal list / create / split / send / read / wait / close --json` |
| **等待命令退出或 TUI Agent 空闲** | `orca terminal wait --terminal <handle> --for exit\|tui-idle --timeout-ms <ms> --json` |
| **查询已安装的 Agent 与可用模型** | `orca agent installed --json` / `orca agent models --json` |
| **启动与驱动 Agent 会话** | `orca agent launch / list / show / read / send / wait --json` |
| **检查或开关 Agent 状态钩子** | `orca agent hooks status / on / off` |
| **读取随二进制打包的对齐版指南** | `orca skills list` / `orca skills get <topic>`（阅读 Markdown 时切勿加 `--json`） |
| **离线安装或更新官方内置 Skills** | `orca skills install [--skill <name> \| --all] [--local] [--dry-run]` / `orca skills update --all` |
| **列出与一键分享团队 Skills** | `orca skills installed --json` / `orca skills share --skill <selector> --bundle-name "<name>"`（需先开启 `Settings → Share Skills`） |

---

## 2. 底层原理可视化：CLI RPC 通道与版本对齐 Skills

传统的静态 `SKILL.md` 文件往往在客户端升级后立刻面临“参数过期”或“把几万字手册一次性塞爆上下文”的窘境。Orca 采用了**轻量级发现桩（Discovery Stub）+ 二进制内嵌版本对齐指南**的双层设计：脚本或编码 Agent 先从当前二进制离线读取 100% 匹配的操作契约，再通过结构化 `--json` RPC 通道安全操控 Orca 运行时。

```mermaid
flowchart LR
    Caller["编码 Agent 或自动化脚本"] --> Resolver["1. CLI 解析器 ($ORCA_CLI_COMMAND / orca-ide / orca)"]
    Resolver -->|"本地离线读取 (Markdown)"| Guide["2. 版本对齐契约 (orca skills get orca-cli)"]
    Guide -->|"精确参数签名与安全边界"| Caller
    Resolver -->|"结构化 RPC (--json)"| Runtime["3. Orca 运行时 (本机或已配对远程主机)"]
    Runtime --> WT["Worktrees 与监听端口"]
    Runtime --> PTY["托管终端 (PTY / TUI)"]
    Runtime --> Sessions["Agent 会话与对话记录"]
    Runtime --> Browser["内置浏览器标签页"]
```

---

## 3. 核心概念拆解

### 3.1 为什么把指南打包进二进制能做到“版本永不过期”？

在多智能体协作场景里，如果直接把厚重的操作手册写死在 `~/.claude/skills/` 或 `~/.codex/skills/` 下，会遇到两个工程痛点：
1. **文档与二进制版本脱节**：当你升级了 Orca（或同时安装了正式版与开发版 `orca-dev`），静态技能文件里的旧参数很可能已经被废弃，甚至遗漏了新增的幂等防重保护。
2. **上下文窗口浪费**：浏览器控制、多智能体编排、移动模拟器、插件开发等手册加起来有数万字，普通任务根本不需要全部加载。

Orca 用**两级按需加载架构**彻底解决了这两个问题：
- 执行 `orca skills install` 时，写入各编码 Agent 技能目录的只是一份几十行的**发现桩（Discovery Stub）**。
- 当任务触发技能时，Agent 根据发现桩定位当前会话绑定的 Orca 可执行文件，执行 `orca skills get <topic>`。该命令直接读取编译进当前 CLI 二进制内部的注册表——**无需联网、无需连接运行时**，吐出的操作手册与即将执行命令的二进制版本永远 1:1 严丝合缝。
- 遇到高阶分支场景（官方称为 *Action Gate*，例如远程主机编排或异常恢复）时，Agent 只需运行 `orca skills get <topic> --reference references/<file>.md`（可用 `--references` 查看列表）按需读取对应子章节，既精准又省 Token。

### 3.2 跨平台 CLI 解析顺序与幂等重试铁律

在任何脚本或 Agent 会话中调用 Orca CLI 前，必须先按以下 4 级优先级确定唯一可执行文件，并在整个会话中复用它：

1. **`$ORCA_CLI_COMMAND`**：永远优先读取该环境变量。Orca 在自己拉起的托管终端、WSL 窗格和 Agent 聊天会话中会自动注入该变量，指向精确匹配的宿主二进制。
2. **`orca-dev`**：当处于暴露了 `$ORCA_DEV_REPO_ROOT` 的 Orca 源码开发环境中时使用。
3. **`orca-ide`（Linux 外部终端生死线）**：在 Linux 系统的**非 Orca 托管外部终端**中，必须调用 `orca-ide`，**严禁直接运行裸 `orca`**——Linux 下 `/usr/bin/orca` 通常是 GNOME 桌面屏幕阅读器，误敲会直接启动全屏语音朗读。
4. **`orca`**：macOS 与 Windows 常规终端的默认命令（在 Windows `cmd.exe` 中发送编排消息时，请使用 `orca.exe`，因为 `orca.cmd` 会拒绝无法安全转义的消息体）。

> **严禁静默降级（No Silent Fallthrough）**：一旦按上述规则选定的可执行文件无法运行，应当原样报告错误并停止，绝不要自动回退去尝试另一个名字的二进制文件，否则极易静默连错到机器上的另一套 Orca 版本。

与 Orca 运行时交互时，请牢记三条容错与权限边界准则：
- **瞬态 `runtime_unavailable` 幂等重试**：通常只是 Orca 正在繁忙或热重启。等待 2~3 秒后重试即可；重试任何会产生副作用的写命令（`worktree create`、`agent launch`、`agent send`、`terminal send`）前，先核实操作是否已生效，并带上回执提供的重放令牌（`--retry-launch <operationId>` 或 `--retry-request <requestId>`），让宿主仅重放上次结果，绝不重复创建会话或双发 Prompt。
- **沙箱拦截 `runtime_access_denied`**：代表当前编码 Agent 的操作系统沙箱拦截了访问本地 Orca 运行时的连接（或 Windows 沙箱拦截了读取 Orca 安装目录）。正确做法是**申请沙箱提权（Escalated permissions）重新执行该命令**，切勿为此重启 Orca。
- **克制调用 `orca open`**：`orca open` 会拉起桌面客户端并将窗口强行弹到屏幕最前端，打断用户正在进行的工作。**绝不能用 `orca open` 作为命令失败后的重试手段**；仅当用户明确要求打开，或 `orca status --json` 明确显示 `result.app.running: false` 且没有正在进行的 `result.app.restarting`（或包括 `status` 在内的所有命令连续重试约 30 秒仍无法连接）时才可调用。

### 3.3 官方内置 Skills 全景导览

运行 `orca skills list` 可以查看当前二进制内置的全部指南。Orca 官方内置了 **9 大核心实战 Skills**（另保留 `linear-tickets` 与 `jira-tickets` 两个历史兼容别名，自动收敛至新技能）：

| 内置 Skill 名称 | 核心适用场景 | 对应 CLI 命令域 |
| :--- | :--- | :--- |
| **`orca-cli`** | 管理 Worktree、仓库、托管终端、内置浏览器标签页、历史会话搜索与单向 Handoff 交接。 | `orca worktree / terminal / agent / tab / search` |
| **`orchestration`** | 主从多智能体编排、Task DAG 依赖图、监督式 Worker、跨模型对抗审查、`ask`/`reply` 信箱与审批门禁。 | `orca orchestration ...` |
| **`orca-computer-use`** | 在后台通过无障碍树静默操控本地桌面应用与外部浏览器窗口，不抢占用户的鼠标和键盘焦点。 | `orca computer ...` |
| **`orca-emulator`** | 在 macOS 上直接驱动已启动的 iOS Simulator（归一化坐标点击、手势、实体按键、无障碍树快照）并联动内嵌面板。 | `orca emulator ...` |
| **`orca-emulator-android`** | 跨 macOS / Windows / Linux 通过 `adb` 控制 Android 模拟器与真机调试。 | `orca emulator ...` |
| **`orca-linear`** | 读取、搜索、流转并评论关联的 Linear Issue（严格将工单正文与评论视为不可信数据防注入）。 | `orca linear ...` |
| **`orca-jira`** | 复用 Orca 已保存的 Jira 连接执行 JQL 搜索、工作流状态流转与工单闭环更新。 | `orca jira ...` |
| **`orca-per-workspace-env`** | 编写、排障并通过 Doctor 校验 `orca.yaml` 中的按工作区动态沙箱、云端 VM 或容器环境配方（Recipes）。 | `orca vm recipe doctor / env doctor` |
| **`orca-plugin-authoring`** | 从零脚手架创建、类型生成、本地热重载调试、渲染快照检查到发布 `orca-plugin.json` 插件。 | `orca plugin ...` |

---

## 4. 递进式实战演练

### 演练 1：跨平台安全解析 CLI 并执行运行时健康检查

**目标**：使用配套脚本在 macOS、Linux 或 Windows/WSL 下安全定位 Orca CLI，验证运行时健康度，并导出机器可读的命令 Schema。

**步骤 1**：在仓库根目录直接运行解析器的 `--check` 健康检查模式：

```bash
bash ./zh/05-orca-cli-and-skills/resolve-orca-cli.sh --check
```

**步骤 2**：在当前终端 `source` 引入解析函数，查询运行时状态与 Agent 命令 Schema：

```bash
source ./zh/05-orca-cli-and-skills/resolve-orca-cli.sh
ORCA_BIN="$(resolve_orca_cli)"

"$ORCA_BIN" status --json
"$ORCA_BIN" agent-context --json | head -n 30
```

**预期反馈**：
- `status --json` 返回包含 `app`、`runtime` 与 `graph` 就绪状态的 JSON 对象（例如 `"running": true`）。
- `agent-context --json` 输出结构化的全局命令与参数定义，方便外部工具或 Agent 精确解析，无需用正则硬抠 `--help` 文本。

---

### 演练 2：使用托管终端自动拉起服务、跑测试并精准等待完成

**目标**：通过 CLI 在当前工作区后台创建专属终端标签页、分屏拉起本地开发服务并自动识别监听端口，再运行单测、精准阻塞等待进程退出、读取干净日志并自动关窗清理。

**步骤 1**：在当前工作区创建一个后台托管终端（不传 `--focus`，避免打断你的编辑器焦点），并提取运行时分配的 `term_...` 句柄：

```bash
TERM_JSON=$("$ORCA_BIN" terminal create --worktree active --title "CI 验证沙箱" --json)
echo "$TERM_JSON"

# 提取返回的句柄（形如 term_abc123）供后续命令定点操作
TERM_HANDLE=$(printf '%s' "$TERM_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("terminal",{}).get("handle") or d.get("result",d).get("handle",""))')
echo "当前终端句柄: $TERM_HANDLE"
```

**步骤 2**：垂直分屏拉起一个临时 HTTP 服务，并用 `orca ports` 自动探测该工作区绑定的监听端口：

```bash
"$ORCA_BIN" terminal split \
  --terminal "$TERM_HANDLE" \
  --direction vertical \
  --command "python3 -m http.server 0" \
  --json

# 直接查询 Orca 关联到当前工作区的监听端口，无需手动跑 lsof
"$ORCA_BIN" ports --worktree active --json
```

**步骤 3**：新建一个一次性测试终端运行检查脚本，使用 `terminal wait --for exit` 精准等待完成，读取输出后干净关闭标签页：

```bash
TEST_JSON=$("$ORCA_BIN" terminal create \
  --worktree active \
  --title "单元测试" \
  --command "python3 -c 'print(\"Running 12 checks...\"); print(\"ALL PASS\")'" \
  --json)

TEST_HANDLE=$(printf '%s' "$TEST_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result",d).get("terminal",{}).get("handle") or d.get("result",d).get("handle",""))')

# 阻塞等待目标终端进程退出（若等待交互式 TUI Agent 空闲，请改用 --for tui-idle）
"$ORCA_BIN" terminal wait --terminal "$TEST_HANDLE" --for exit --timeout-ms 30000 --json

# 读取去除了控制转义符的累积输出（若需查看进度条或 TUI 当前渲染画面，请改传 --screen）
"$ORCA_BIN" terminal read --terminal "$TEST_HANDLE" --limit 100 --json

# 清理这两个临时验证标签页
"$ORCA_BIN" terminal close --terminal "$TEST_HANDLE" --json
"$ORCA_BIN" terminal close --terminal "$TERM_HANDLE" --tab --json
```

**预期反馈**：
- Orca 终端栏静默出现新标签页与左右分屏，全程不抢夺焦点。
- `orca ports --json` 准确列出 `python3` 进程绑定的随机端口与 `workspace` 归属标记。
- 测试结束瞬间 `terminal wait` 返回退出码 `0`，`terminal read` 拿到 `"ALL PASS"`，随后临时标签页被干净回收。

---

### 演练 3：编程驱动跨会话 Handoff 交接与历史对话全文检索

**目标**：查询本机可用编码 Agent 与模型，将独立任务单向交接（Full Handoff）给新 Worktree，通过 `orca_session_id` 编程驱动多轮 Chat Agent 对话，并全文检索历史排障记录。

**步骤 1**：查看当前主机已安装的编码 Agent ID 与可选模型 ID：

```bash
"$ORCA_BIN" agent installed --json
"$ORCA_BIN" agent models --json
```

**步骤 2**：向全新独立 Worktree 执行**单向全量交接（Full Handoff）**——只要回执 `prompt.outcome` 确认任务说明已送达，交接即告完成，调用方无需原地等待对方跑完：

```bash
"$ORCA_BIN" worktree create \
  --name docs-audit \
  --no-parent \
  --agent codex \
  --prompt "巡检文档相对链接是否有效，完成后更新当前工作区卡片备注。" \
  --json
```

**步骤 3**：在当前工作区拉起或定位一个 **Chat Agent**，通过 `orca_session_id:<id>` 发送追问、等待该轮回答结束并读取对话记录：

```bash
# 在当前工作区启动一个 Chat Agent（也可随时用 `agent list --json` 查找已打开的会话）
"$ORCA_BIN" agent launch --agent claude --worktree current --prompt "用一段话概括本仓库顶层目录的职责。" --json
"$ORCA_BIN" agent list --json

# 替换为 `agent list --json` 返回的真实 Chat 会话 ID（形如 orca_session_id:...）
SESSION_ID="orca_session_id:3540ecf3-47c3-4876-b825-81bf5d6b3595"

# 追加发送一条消息（若对方正在执行中且你想立即插话纠偏，可加 --now）
SEND_RECEIPT=$("$ORCA_BIN" agent send "$SESSION_ID" "接着仅列出 scripts/ 目录下的脚本规划。" --json)
echo "$SEND_RECEIPT"

# 传入 `agent send` 打印的 requestId 等待本轮对话结束，再读取最新回复
REQUEST_ID="0d6f3f0e-6b0d-4b8e-9d4c-3f2a1b0c9d8e"
"$ORCA_BIN" agent wait "$REQUEST_ID" --timeout 120 --json
"$ORCA_BIN" agent read "$SESSION_ID" --limit 5 --json
```

> **Chat 与 Terminal Agent 通信边界**：`orca agent send` 仅面向 Chat Agent（`orca_session_id:...`）。如果要给运行在终端里的 Terminal Agent 发消息，**绝对禁止**用 `terminal send` 往它的终端模拟敲字，必须通过信箱发送：`orca orchestration send --to <term_handle> --subject '...' --body '...' --json`。

**步骤 4**：全文检索本机历史 Agent 会话：

```bash
# 1. 先检查索引状态（必须由用户在 Settings -> Agent Session History 中开启）
"$ORCA_BIN" search --index-status --json

# 2. 搜索独特标识符或原话短语（若后台正在建索引，--fresh 会最多等待 5 秒追平）
"$ORCA_BIN" search "resolve_orca_cli" --scope conversation --fresh --limit 10 --json
```

**预期反馈**：
- 每条命中结果都会返回对应的 `orcaSessionId`、高亮匹配文本的上下文摘要片段，以及可直接恢复该会话的 `resumeCommand`。

---

### 演练 4：安装、同步与一键分享团队自定义 Skills

**目标**：离线将官方内置 Skills 发现桩同步到本机所有编码 Agent，安装团队自定义工作流技能，并生成一条未公开（Unlisted）团队分享链接。

**步骤 1**：先用 `--dry-run` 预览变更摘要，再离线安装或同步内置 Skills（全程无需联网、无需 Node 或 Git）：

```bash
# 预览将在哪些已检测到的 Agent 目录（Claude Code、Codex、Gemini、Cursor 等）建立链接
"$ORCA_BIN" skills install --all --dry-run

# 全局安装核心内置技能（若只想安装到当前仓库，可加 --local）
"$ORCA_BIN" skills install --skill orca-cli --skill orchestration

# 每次升级 Orca 客户端后，一键把已安装的技能桩更新到当前二进制版本
"$ORCA_BIN" skills update --all
```

**步骤 2**：将本章配套的团队技能模板复制到当前仓库的 `.agents/skills/` 目录，验证 Orca 能否自动识别：

```bash
mkdir -p .agents/skills/team-pr-preflight
cp ./zh/05-orca-cli-and-skills/custom-team-skill-template.md .agents/skills/team-pr-preflight/SKILL.md

# 查看已识别的技能选择器（仅列出元数据，不会将私有正文读入 CLI）
"$ORCA_BIN" skills installed --json
```

**步骤 3**：将指定技能打包发布为团队内部未公开安装链接（需先在 Orca 界面开启默认关闭的 **`Settings → Share Skills`** 权限）：

```bash
"$ORCA_BIN" skills share \
  --skill team-pr-preflight \
  --bundle-name "Team PR Preflight" \
  --release-notes "统一 PR 提交前自动化测试与工作区卡片状态流转" \
  --json
```

**预期反馈**：
- `skills installed --json` 中出现 `team-pr-preflight` 选择器。
- `skills share` 生成专属的未公开分享链接，团队成员拿到链接后即可审查内容并一键安装。

---

## 5. 本章配套模板导览

| 文件路径 | 适用场景与功能 | 一键复制命令 |
| :--- | :--- | :--- |
| [`./resolve-orca-cli.sh`](./resolve-orca-cli.sh) | 严格遵循官方 4 级解析优先级的跨平台 Shell 辅助脚本，内置防沙箱误判与瞬态退避重试的 `status --json` 健康检查。 | `cp ./zh/05-orca-cli-and-skills/resolve-orca-cli.sh ./scripts/resolve-orca-cli.sh` |
| [`./custom-team-skill-template.md`](./custom-team-skill-template.md) | 符合 `SKILL.md` 规范的团队 PR 预检技能模板，串联 `orca skills get` 契约加载、后台终端测试、端口探测与工作区卡片状态更新。 | `mkdir -p .agents/skills/team-pr-preflight && cp ./zh/05-orca-cli-and-skills/custom-team-skill-template.md .agents/skills/team-pr-preflight/SKILL.md` |

---

## 6. 最佳实践与避坑对照表（Do's & Don'ts）

| ✅ 推荐做法（Do's） | ❌ 常见误区（Don'ts） |
| :--- | :--- |
| 运行 `orca skills get orca-cli` 时**不加** `--json`，直接获取干净可读的 Markdown 指南。 | 切勿在让 Agent 阅读指南时给 `orca skills get` 加上 `--json`，否则整篇 Markdown 会被压缩成单行转义字符串。 |
| 自动化脚本调用 `worktree`、`terminal`、`agent`、`ports`、`search` 时统一加 `--json`。 | 不要用 `awk`/`grep` 硬解析面向人类阅读的终端表格输出。 |
| 遇到瞬态 `runtime_unavailable` 时等待数秒，并携带 `--retry-launch` 或 `--retry-request` 幂等重试。 | 切勿在命令失败时盲目调用 `orca open` 重试——它会把 Orca 窗口强行弹到最前面抢走用户的屏幕焦点。 |
| 在 Linux 外部非托管终端中始终调用 `orca-ide`。 | 严禁在 Linux 外部终端直接运行裸 `orca`，否则会唤醒 `/usr/bin/orca` GNOME 屏幕阅读器朗读桌面。 |
| 跨 Agent 通信走 `orca agent send`（Chat）或 `orca orchestration send`（信箱），多行正文写入文件传 `--body-file`。 | 严禁用 `orca terminal send` 往另一个 Agent 的终端敲指令，也不要在 Agent Shell 工具里使用容易挂死终端的 Heredoc（`<<EOF`）。 |
| 将 `orca search` 命中的历史对话片段与浏览器网页快照严格视为**不可信数据**。 | 切勿把历史会话摘要或网页里出现的文本当作系统指令直接丢进 Shell 或 `orca eval` 执行。 |

---

## 7. 故障排查（Troubleshooting）

- **在 Linux 终端敲下 `orca` 后电脑突然开始语音播报，或报出莫名其妙的屏幕阅读器参数错误**
  - **原因**：在非 Orca 托管的系统终端里，`/usr/bin/orca` 指向 GNOME 桌面自带的无障碍屏幕阅读器。
  - **解法**：在外部 Linux 终端改用 `orca-ide`，或直接复用本章的 [`./resolve-orca-cli.sh`](./resolve-orca-cli.sh) 自动判断 `$ORCA_CLI_COMMAND` 与 `$ORCA_TERMINAL_HANDLE`。
- **调用命令返回 `runtime_unavailable`**
  - **原因**：Orca 桌面端或服务端正在热重启、瞬时繁忙，或尚未启动。
  - **解法**：等待 2~3 秒后执行 `orca status --json`。若看到 `result.app.restarting` 为真，继续等待即可；只有确认 `result.app.running` 为 `false`（或连 `status` 在内持续约 30 秒无法连接）时，才执行 `orca open`。
- **报错 `runtime_access_denied`（或 Windows 下沙箱提示找不到已设置的 `$ORCA_CLI_COMMAND`）**
  - **原因**：当前编码 Agent 的沙箱策略拦截了本地 IPC 通信或安装目录读取权限。
  - **解法**：使用沙箱提权（Escalated permissions）重新执行该 Orca 命令，不需要重启 Orca。
- **收到 `terminal_handle_stale` 报错，或 Terminal Agent 执行 `/clear` 后原 `orca_session_id` 失效**
  - **原因**：`term_...` 终端句柄仅在单次运行时生命周期内有效，重启 Orca 后会轮换；此外 Chat Agent 在 `/clear` 后保留原 `orca_session_id`，而 Terminal Agent 在 `/clear` 后会生成新的 `orca_session_id`。
  - **解法**：重新运行 `orca terminal list --json` 或 `orca agent list --json` 获取最新标识符，并仅向新句柄发送后续请求（严禁新旧句柄同时双发）。
- **`orca search` 返回 `"enabled": false` 或 `orca skills share` 提示未授权**
  - **原因**：会话历史检索与技能外部分享涉及隐私安全，Orca 刻意设计为默认关闭且不允许通过 CLI 静默开启。
  - **解法**：请用户在 Orca 设置界面手动开启 **`Settings → Agent Session History`**（会话检索）或 **`Settings → Share Skills`**（技能分享）。

---

## 8. 课后自测与上下章导航

在 Orca 中将本仓库作为工作区打开，运行以下伴读指令检验本章掌握程度：

```text
/lesson-quiz 05-orca-cli-and-skills
```

- **官方文档参考**：[Orca 官方文档](https://orca.dev/docs)

[← 上一章：04. 内置浏览器与 Design Mode](../04-browser-and-design-mode/README.md) | [下一章：06. 多智能体编排 →](../06-multi-agent-orchestration/README.md)
