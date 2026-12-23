🌐 [English](../../01-quickstart-and-mental-model/README.md) | **简体中文**

# 01. 快速上手与核心心智模型

> 告别在传统代码编辑器里苦守单个终端标签页的低效模式。15 分钟完成 Orca 安装、零溢价接入你现有的 AI 编程订阅账号，并在原生 Chat 视图与 WebGL 分屏终端之间跑通第一个实战任务。
>
> **难度等级**：入门 | **预计耗时**：30 分钟 | **前置章节**：无 | **验证版本**：Orca v1.4.320

---

## 核心速查表

| 常见操作 | UI 入口 / CLI 命令 | 关键说明 |
| --- | --- | --- |
| macOS 安装 | `brew install --cask stablyai/orca/orca` | 必须写完整 tap `stablyai/orca/orca`；**切勿**运行裸 `brew install orca` |
| Windows / Linux 安装 | 访问 `https://orca.dev` 下载安装包 | 官方桌面端安装包与发行版软件包 |
| Orca 内部解析 CLI | `"${ORCA_CLI_COMMAND:-orca}"` | Orca 会在其托管的 Chat 与终端会话内自动注入 `ORCA_CLI_COMMAND` |
| Linux 外部终端调用 CLI | `orca-ide` | **高危提醒**：在 Linux 非托管终端直接运行裸 `orca` 会启动 GNOME 屏幕阅读器（`/usr/bin/orca`） |
| 启动桌面端并等待就绪 | `orca open` | 拉起 Orca 并等待本地运行时状态图（Runtime Graph）可连接 |
| 检查运行时健康状态 | `orca status --json` | 查看应用、运行时、状态图就绪情况及当前会话 `caller.orcaSessionId` |
| 导入本地项目仓库 | `orca repo add --path /abs/path/to/repo` | 默认按 `--kind git` 导入；普通目录可加 `--kind folder` |
| 查看本机已安装的 Agent | `orca agent installed --json` | 列出本机可用的 `--agent` ID（如 `claude`、`codex`、`antigravity`、`opencode` 等） |
| 添加受管订阅账号 | `orca account add --agent claude` | 支持 `claude`、`codex`、`opencode`、`devin`；Antigravity 在 `Settings > AI Provider Accounts` 中保存 |
| 查看与热切换多账号 | `orca account list` / `orca account select --agent claude --account <id>` | 在个人号、工作号或外部 `system` 登录态间秒切，对后续新启动会话立即生效 |
| 在当前工作区启动 Agent | `orca agent launch --agent claude --prompt "..."` | 按你的偏好或 `--surface chat\|terminal` 打开为原生 Chat 或 CLI 终端 |

---

## 底层原理可视化

传统编辑器只是在单一代码目录旁外挂了一个聊天侧边栏；Orca 则是一套构建在你现有 CLI Agent 之上的**多智能体 IDE 与运行时底座（Agent IDE & Runtime）**。它不拦截模型做中间商加价，而是把隔离工作区、原生结构化 Chat、Ghostty 级硬件加速终端以及内嵌浏览器统一编织进一张实时状态图中。

```mermaid
flowchart TD
    Dev["开发者 (桌面端 / SSH / 手机端)"] --> Runtime["Orca Agent IDE 与运行时 (orca / orca-ide)"]

    subgraph BYO["BYO 自带 AI 订阅 (零中间商溢价 / 多账号热切换)"]
        Claude["Claude Code (个人号 / 团队号)"]
        Codex["Codex (设备授权 / System 登录态)"]
        AGY["Antigravity / OpenCode / Devin"]
    end

    Runtime --> BYO

    subgraph Surfaces["统一工作区交互界面"]
        Chat["原生 Chat 视图 (文件图片拖拽 / 结构化审批 / Diff)"]
        Term["Ghostty 级 WebGL 分屏终端 (TUI Agent / 本地服务与测试)"]
        Browser["工作区绑定内嵌浏览器与行级 Diff 评审器"]
    end

    BYO --> Chat
    BYO --> Term
    Chat <-->|"共享运行时会话图 (orca_session_id)"| Term
    Term --> Browser
```

---

## 核心概念拆解

### 1. 为什么需要 Agent IDE，而不是在传统编辑器里开单终端？

当你在普通代码编辑器的内置终端里运行 CLI 编程智能体时，很快会撞上三堵墙：

1. **现场互相踩踏**：Agent 正在大幅改写代码文件，你却想在同一目录跑测试、切分支或排查线上小修小补。
2. **多开终端失控**：一旦开了三个以上的终端标签页，你根本分不清哪个 Agent 卡在权限确认弹窗、哪个已经改完待审、又是哪个开发服务器占用了 `3000` 端口。
3. **交互形态割裂**：纯终端 TUI 不方便拖入设计图或逐行批注代码变更；而纯 GUI 聊天壳子又屏蔽了底层 Shell，一旦需要看实时构建日志或进交互式 REPL 就束手无策。

Orca 将仓库、Git Worktree、Chat 标签页、分屏终端和内嵌浏览器全部纳入统一的**实时状态图**，无论是你点击界面，还是由智能体通过 `orca` CLI 编程调度，操作的都是同一份真实状态。

### 2. BYO 自带订阅：零中间商溢价与多账号热切换

Orca **不绑定**私有模型代理，也**不收取**任何额外的 API Token 差价，彻底贯彻 **BYO（Bring Your Own，自带订阅与工具）** 理念：

- **原生兼容主流 CLI Agent**：只要本机装有 `claude`、`codex`、`antigravity`、`opencode` 或 `devin`，Orca 就能直接识别并托管启动。
- **多账号热切换不断流**：通过 `orca account add`，你可以在同一台电脑上同时托管个人订阅账号与公司团队账号。当某个账号触发速率限制（Rate Limit）时，在底部状态栏点选或执行一行 `orca account select` 即可切号——所有新拉起的 Agent 会话自动走新凭据，无需在系统终端反复退出重登。
- **随时回退 `system` 原生登录态**：传入 `--account system` 即可切回该 CLI 在 Orca 托管目录之外的系统默认登录态（注：Antigravity 账号通过 `Settings > AI Provider Accounts` 直接捕获当前 `agy` 登录，不设 `system` 选项）。

### 3. 原生 Chat 视图与 WebGL 分屏终端无损互切

在 Orca 中，你无需在“好用的图形界面”与“纯粹的命令行终端”之间二选一：

- **原生 Chat 视图（`--surface chat`）**：适合需求澄清、直接拖入截图与代码文件、阅读排版清爽的架构方案，以及直观审批工具调用。
- **WebGL 分屏终端（`--surface terminal`）**：采用 Ghostty 级别的 WebGL 渲染管线，高帧率运行原生 TUI Agent、自由水平/垂直分屏、常驻运行本地开发服务与单测监听。
- **统一会话身份标识**：无论 Agent 运行在 Chat 标签页还是终端分屏中，Orca 都会为其分配唯一标识 `orca_session_id:<id>`，随时可用 `orca agent list --json` 检索全局会话，或用 `orca agent read <id> --json` 跨界面调取完整对话记录。

---

## 递进式实战演练

### 演练 1：安装 Orca 并验证运行时就绪状态

按当前操作系统完成安装，并确认命令行工具能与桌面运行时正常握手。

**第 1 步 —— 安装 Orca 桌面端：**

```bash
# macOS（使用 Homebrew Cask —— 必须指定完整 tap 路径 stablyai/orca/orca）
brew install --cask stablyai/orca/orca
```

> Windows 与 Linux 用户请直接前往 `https://orca.dev` 下载对应平台的官方安装包。

**第 2 步 —— 认准当前终端环境下的 CLI 可执行文件名：**

- 在 Orca 内部的任意终端或 Agent 会话中，优先使用环境变量 `$ORCA_CLI_COMMAND`。
- 在 macOS 或 Windows 的外部终端中，运行 `orca`。
- 在 **Linux 的外部终端**中，务必运行 `orca-ide`（Linux 系统自带的 `/usr/bin/orca` 是 GNOME 桌面语音读屏器，切勿误敲）。

**第 3 步 —— 拉起运行时并检查本机可用 Agent：**

```bash
# 启动 Orca 并等待本地运行时就绪（以下以 macOS / Windows 外部终端为例）
orca open

# 查看应用、运行时与状态图就绪状态
orca status --json

# 列出 Orca 在本机检测到的所有可用 Agent CLI 及默认项
orca agent installed --json
```

**预期反馈**：`orca agent installed --json` 会输出 JSON 数组，列出本机已就绪的 `agents[].id`（如 `claude`、`codex` 等），并用 `"default": true` 标出当前默认 Agent。

### 演练 2：导入首个项目仓库并探索工作区界面

把你手头正在开发的 Git 仓库（或者当前这本 `orca-howto` 实战手册仓库）通过命令行一键注册到 Orca。

```bash
# 将当前目录所在的 Git 仓库注册至 Orca
orca repo add --path "$(pwd)" --json

# 确认仓库已出现在 Orca 已注册项目列表中
orca repo list --json
```

切回 Orca 主窗口，花 1 分钟熟悉四大核心工作区域：

1. **左侧导航栏（Workspaces & Repos）**：集中展示已导入仓库、活跃 Worktree 分支、未读消息圆点及 Agent 实时运行状态。
2. **中央主画布（Tabs）**：承载原生 Chat 对话页、代码文件编辑器及并排 Diff 变更评审视图。
3. **分屏终端区（WebGL Terminal Panes）**：自动锁定在当前工作区目录下，支持自由拆分运行 TUI Agent 或构建脚本。
4. **底部状态栏（Status Bar）**：提供多账号快捷切换器、当前工作区监听端口提示以及 `Chat | CLI` 默认启动形态开关。

### 演练 3：配置并热切换 Claude / Codex 多账号

如果你同时拥有个人订阅号与公司研发号，提前把它们托管进 Orca，从此告别写代码到一半额度见底的尴尬。

```bash
# 1. 登录并托管一个新的 Claude 账号（小技巧：添加第二个账号时建议用浏览器无痕窗口完成授权）
orca account add --agent claude

# 2. 登录并托管一个 Codex 账号（自动采用设备码 Device Auth 授权流）
orca account add --agent codex

# 3. 查看当前主机已托管的全部账号 ID、邮箱与标签
orca account list --json
```

接下来体验毫秒级热切换后续新会话所使用的账号：

```bash
# 将后续新启动的 Claude 会话切换至公司账号（支持传入 ID、唯一邮箱或标签）
orca account select --agent claude --account dev@company.example --json

# 随时将 Codex 切回系统终端原有的外部登录态
orca account select --agent codex --account system --json
```

你也可以直接复用本章配套的 [`multi-account-switch.sh`](./multi-account-switch.sh) 脚本，用一条简短命令完成状态巡检与切号。

### 演练 4：15 分钟跑通首个任务，在 Chat 视图与分屏终端间无缝接力

下面我们用**原生 Chat 视图**负责只读架构摸底与微重构，同时在同一工作区拉起 **WebGL 分屏终端**实时跑测试与监控变更。

**第 1 步 —— 在原生 Chat 标签页拉起项目架构速览：**

```bash
orca agent launch \
  --agent claude \
  --surface chat \
  --focus \
  --prompt "用 5 条要点梳理当前仓库的顶层架构：核心入口、主要模块职责、本地构建与测试命令，并指出 1 个风险最低的代码清理或注释优化点。先不要修改任何文件。" \
  --json
```

Orca 会自动聚焦到新建的 Chat 标签页，流式输出结构清晰的仓库体检报告。

**第 2 步 —— 在同一工作区创建并垂直拆分 WebGL 终端：**

```bash
# 在当前活跃工作区新建一个终端标签页
orca terminal create \
  --worktree active \
  --title "Test Runner" \
  --focus \
  --json

# 将当前终端垂直拆分为左右两栏，右侧查看实时 Git 状态
orca terminal split \
  --direction vertical \
  --command "git status" \
  --json
```

**第 3 步 —— 让 Chat Agent 执行小步改动，并一键打开 Diff 视图验收：**

回到刚才的 Chat 标签页，直接回复：*“很好，请落地上面的低风险优化点，并运行现有测试确认无误。”* 待 Agent 执行完毕后，在终端执行以下命令把所有变更文件作为 Diff 标签页打开：

```bash
orca file open-changed --mode diff --focus --json
```

不到 15 分钟，你已经跑通了从安装验证、BYO 多账号托管，到 Chat 与 WebGL 分屏终端协同作业并检视 Diff 的完整闭环！

---

## 本章配套模板导览

本章目录下提供了两份开箱即用的实战资产，可直接复制到你的项目或个人工具箱中：

| 文件名 | 适用场景 | 一键复制 / 运行命令 |
| --- | --- | --- |
| [`first-session-prompts.md`](./first-session-prompts.md) | 首日上手高价值 Prompt 卡片集（架构全景扫描、安全小步重构、边界单测补全）及配套 `orca agent launch` 命令 | `cp zh/01-quickstart-and-mental-model/first-session-prompts.md ./` |
| [`multi-account-switch.sh`](./multi-account-switch.sh) | 跨平台多账号巡检与快速热切换脚本（内置 `$ORCA_CLI_COMMAND` / `orca-ide` / `orca` 安全解析） | `cp zh/01-quickstart-and-mental-model/multi-account-switch.sh ~/bin/orca-acct && chmod +x ~/bin/orca-acct` |

---

## 最佳实践与避坑对照表

| ✅ 推荐做法 | ❌ 常见误区 |
| --- | --- |
| macOS 安装务必写完整 tap：`brew install --cask stablyai/orca/orca` | 直接敲裸 `brew install orca`（会装上完全无关的同名包） |
| 编写脚本优先读取 `$ORCA_CLI_COMMAND`，Linux 外部终端一律用 `orca-ide` | 在 Linux 普通终端直接运行 `orca`（会唤醒 GNOME 桌面语音读屏器朗读屏幕） |
| 在自动化脚本或 Agent 调用中始终加上 `--json` 获取结构化输出 | 用脆弱的正则去裁剪人类可读的终端文本表格 |
| 趁额度充裕时用 `orca account add` 提前绑好备用账号 | 在会话中途手动覆盖 `~/.claude` 或 `~/.codex` 下的认证缓存文件 |
| 后台排查连接状态使用安静的 `orca status --json` | 在脚本重试循环里无脑调 `orca open`（会把 Orca 窗口强行弹到最前台打断工作） |

---

## 故障排查

### 1. 在 Linux 终端敲下 `orca` 后电脑突然开始语音朗读屏幕

**原因**：在非 Orca 托管的常规 Linux 桌面终端中，系统路径 `/usr/bin/orca` 指向的是 **GNOME Orca 辅助功能屏幕阅读器**。
**解法**：按 `Ctrl+C` 停止（若仍在朗读可执行 `killall orca`），随后在 Linux 外部终端改用 `orca-ide`；在脚本中统一使用 `"${ORCA_CLI_COMMAND:-orca-ide}"`。

### 2. 执行命令时返回 `runtime_unavailable`

**原因**：Orca 后台运行时正处于高负载处理或版本更新重启的短暂窗口期。
**解法**：等待 3~5 秒后重试原命令（若报错返回了操作 ID，重试时带上 `--retry-launch` 或 `--retry-request` 避免重复派发）。**切勿**一报错就执行 `orca open` 抢占窗口焦点——仅当 `orca status --json` 明确显示 `result.app.running: false` 且无重启进程，或连 `orca status` 都连续约 30 秒无法连通时，再运行 `orca open`。

### 3. 在 Agent 会话内调用 CLI 报 `runtime_access_denied`

**原因**：当前 Agent CLI 自带的命令执行沙箱拦截了访问本地 Orca 运行时的 IPC Socket 连接。
**解法**：在 Agent 的权限确认提示中批准提权执行该 `orca` 命令；重启 Orca 或执行 `orca open` 无法解除沙箱侧的拦截。

### 4. `orca account select` 使用邮箱切换时被拒绝

**原因**：同一 Agent 服务商下托管了多个共用相同邮箱的账号配置，传入邮箱会产生歧义。
**解法**：先运行 `orca account list --agent claude --json`，复制目标账号唯一的 `id`（或自定义 `label`），再传给 `--account <id>`。

---

## 课后自测与章节导航

如果你已在 Orca 中打开本仓库，直接输入以下伴读测验指令检验本章核心概念掌握度：

```text
/lesson-quiz 01-quickstart-and-mental-model
```

- **官方文档参考**：[Orca Docs](https://orca.dev/docs)

[← 返回指南首页](../README.md) | [下一章：02. 并行 Worktree 与隔离开发 →](../02-parallel-worktrees/README.md)
