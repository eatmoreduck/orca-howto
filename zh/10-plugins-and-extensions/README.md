🌐 [English](../../10-plugins-and-extensions/README.md) | **简体中文**

# 10. 插件开发与 MCP 扩展

> 统一盘点与分发团队级 MCP Servers，并基于零构建步骤（No-Build-Step）架构从零开发、热重载调试、自动化截图验收与发布 `orca-plugin.json` 插件——覆盖主题语法、右侧边栏交互面板与事件驱动的 Node Worker。

| 难度等级 | 预计耗时 | 前置章节 | 验证版本 |
| :--- | :--- | :--- | :--- |
| **高阶 (Advanced)** | **1.5 小时** | [05. Orca CLI 与内置 Skills](../05-orca-cli-and-skills/README.md) | Orca `v1.4.320` |

> [!NOTE]
> **跨平台 CLI 可执行文件提示**
> - 在 Orca 托管终端与 Agent 会话内部，优先使用环境变量 `$ORCA_CLI_COMMAND`（或已注入 PATH 的 `orca`）。
> - 在 macOS 与 Windows 常规外部终端中，直接运行 `orca`。
> - **Linux 外部终端特别警示**：在非 Orca 托管终端中必须运行 `orca-ide`，切勿直接运行裸 `orca`（Linux 下 `/usr/bin/orca` 通常是 GNOME 屏幕阅读器）。

---

## 核心速查表

### MCP 查看与插件脚手架校验

| 操作目标 | 命令 / UI 入口 | 关键说明 |
| :--- | :--- | :--- |
| 列出主机已配置 MCP 服务 | `orca mcp list --json` | 输出 MCP 服务 ID、传输协议（`stdio` / HTTP）、来源插件 Key、Agent 排除项与工作区分配计数 |
| 从官方模板初始化插件 | `orca plugin create <dir> --template <name> --json` | 支持 10 种模板：`theme`、`terminal-theme`、`icon-theme`、`syntax`、`language-pack`、`editor`、`panel`、`components`、`worker-panel`、`hook` |
| 生成 TypeScript 类型定义 | `orca plugin types <dir> --json` | 将全表面类型写入 `.orca/types/`，由插件 `tsconfig.json` 自动继承（切勿手动修改 `.orca/`） |
| 校验清单、目录或插件源 | `orca plugin validate <dir\|orca-plugin.json\|orca-catalog.json> --json` | 按 Orca 真实加载器校验字段、`engines.orca` 版本下限及 `orca.host.call` 调用合法性（非法返回退出码 `2`） |
| 审计权限申请与内容哈希 | `orca plugin inspect <dir> --json` | 透明展示插件贡献项、所需 `execution` 级别、`capabilities` 列表与 SHA-256 内容哈希 |
| 预渲染面板与静态检查 | `orca plugin check [dir] --json` | 先执行 `validate`，再在模拟宿主上预渲染每个 `components` 面板场景，并对自定义编辑器做静态语法/导入检查 |
| 运行插件单元测试 | `orca plugin test [dir] --json` | 基于内置 `orca/testing`（`mount`、`mountWorker`、`mockHost`）运行插件自带测试用例 |
| 抓取真实渲染面板 PNG | `orca plugin shot <plugin-key\|dir> [--panel <id>] [--act '<json>'] [--out <png>] --json` | 按 Orca 真实绘制效果导出面板裁切 PNG，支持 `--theme light\|dark` 或 `--scenario <name>` |

### 本地热重载与 Worker 调试 (`plugin dev`)

| 操作目标 | 命令 | 关键说明 |
| :--- | :--- | :--- |
| 启动热重载 + 自动检查截图 | `orca plugin dev watch <dir> [--check] [--shot <out-dir>] [--approve <fp>] --json` | 持续输出逐行 JSON 事件流（`loaded`、`reloaded`、`log`、`check`、`shot`、`approval`），按 `Ctrl-C` 自动卸载退出 |
| 手动加载 / 触发重载 | `orca plugin dev load <dir> [--approve <fp>] --json` / `orca plugin dev reload [<dir>] --json` | 单次加载开发目录，或在权限调整后立即重新校验并热重载 |
| 打开面板 Chromium DevTools | `orca plugin dev inspect <plugin-key> --json` | 为当前打开的 HTML 面板或自定义文件编辑器唤起开发者调试工具 |
| 向 Worker 注入模拟事件 | `orca plugin dev emit <dir\|plugin-key> <event> [--data '<json>'] --json` | 主动触发 `agent.status.changed`、`workspace.created` 等测试事件，无需苦等真实工作区变化 |
| 调试生命周期拦截钩子 | `orca plugin dev hook <dir\|plugin-key> <hook> --data '<json>' --json` | 模拟执行 `contributes.hooks`（如 `terminal.send`、`agent.prompt.before`）并打印放行/拒绝结论 |
| 命令行直调 Worker RPC | `orca plugin dev request <dir\|plugin-key> <name> [--data '<json>'] --json` | 模拟面板的 `plugin.request` 直接调用 Worker 中 `orca.panels.handle` 注册的处理器 |
| 卸载开发态插件 | `orca plugin dev unload <dir\|plugin-key> --json` | 将本地开发目录从当前 Orca 实例中干净移除 |

### 插件安装启停、日志与发布管理

| 操作目标 | 命令 | 关键说明 |
| :--- | :--- | :--- |
| 开启 / 关闭宿主插件总开关 | `orca plugin system on --json` / `orca plugin system off --json` | 等效于 `Settings → Plugins → Turn on plugins` |
| 查看主机已安装插件 | `orca plugin list --json` | 显示插件标识（`<publisher>.<id>`）、启用状态与当前已授予权限级别 |
| 从目录、Git 或市场安装 | `orca plugin install <publisher.id\|owner/repo[@ref]\|git-url\|dir> [--approve <fp>] --json` | 含代码或宿主动作的插件首次执行会返回退出码 `3`（`approval_required`），用户确认后带 `--approve` 重跑 |
| 启用 / 禁用 / 更新 / 卸载 | `orca plugin enable <key> [--approve <fp>] --json` / `disable <key>` / `update [<key>\|--all]` | `orca plugin uninstall <key> --json` 彻底卸载已安装插件 |
| 打开侧边栏面板或查日志 | `orca plugin open <key> [--panel <id> \| --editor <file>] --json` / `orca plugin logs <key> --json` | `orca plugin restart <key> --json` 停止后台 Worker，待下次事件或请求时全新冷启动 |
| 管理插件目录源 (Catalog) | `orca plugin catalog list --json` / `catalog add <url> --approve <fp>` / `catalog rm <id>` | 挂载团队私有或社区公开的 `orca-catalog.json` 插件索引源 |
| 生成 Catalog 发布条目 | `orca plugin release-entry <dir> --json` | 离线校验并对 Git `HEAD` 提交内容计算哈希，生成可直接粘贴到 `orca-catalog.json` 的 `releases` JSON |

---

## 底层原理可视化：插件架构与全生命周期

Orca 的插件系统围绕两大工程哲学构建：**零前端打包配置**（直接加载 `.ts` / `.tsx` 源码，由 Orca 内核即时转译）与**最小权限显式分级**（在 `orca-plugin.json` 中声明精确的 `execution` 档位与 `capabilities`，绝不让第三方插件静默获取宿主机裸权限）。

```mermaid
flowchart TD
    Manifest["orca-plugin.json (manifestVersion: 2)"] --> Profile{"execution 权限档位分流"}
    Profile -- "data / declarative" --> Decl["免代码声明式扩展: 主题 / 语法 / 快捷键 / 状态栏按钮 / vmRecipes / mcpServers"]
    Profile -- "sandboxed-ui" --> UI["隔离 UI 表面: Components TSX 侧边栏面板 / HTML 面板 / 自定义编辑器 (禁外网)"]
    Profile -- "trusted-worker" --> Worker["独立进程 Node Worker: main activate(orca) / 事件订阅 / Hooks 拦截 / Storage 与宿主 API"]
    UI <-->|"类型安全 RPC: plugin.request / orca.panels.handle"| Worker
    Decl --> DevLoop["本地热重载闭环: orca plugin dev watch --check --shot"]
    UI --> DevLoop
    Worker --> DevLoop
    DevLoop --> Verify["自动化质量门禁: plugin validate + plugin test + plugin check + plugin shot --act"]
    Verify --> Ship["Git 提交打标 vX.Y.Z + 添加 orca-plugin 话题 + orca plugin release-entry 发布至 Catalog"]
```

---

## 核心概念拆解

### Skill、MCP Server 与 Orca Plugin 的选型边界

在动手扩展 Orca 之前，先明确**什么时候写 Skill、什么时候配 MCP Server、什么时候开发 Orca Plugin**：

| 对比维度 | Agent Skill (`SKILL.md`) | MCP Server (`orca mcp`) | Orca Plugin (`orca-plugin.json`) |
| :--- | :--- | :--- | :--- |
| **核心服务对象** | AI 编程智能体（Agent） | AI 编程智能体（Agent） | **人类开发者交互界面** + **Orca 宿主生命周期** |
| **扩展能力形态** | 沉淀领域 SOP、CLI 调用套路、检查清单与交互测验 | 通过 `stdio` 或 Streamable HTTP 向 Agent 暴露标准化外部工具与数据源 | 主题配色、语法高亮、右侧边栏交互面板、自定义文件编辑器、命令面板与快捷键、状态栏指示器、事件监听及前置/后置拦截 Hooks |
| **运行时开销** | 按需读取 Markdown，平时零开销 | 随 Agent 会话拉起子进程或维持 HTTP 会话 | `data`/`declarative` 零代码驻留；Node Worker 空闲时自动休眠，按事件或面板请求按需唤醒 |
| **典型落地场景** | 规范团队 PR 评审步骤，或像本仓库 `.agents/skills/` 一样提供章节闯关 | 让 Claude Code、Codex、OpenCode 直接查询 Sentry 报错、数据库 Schema 或内部文档库 | 在右侧边栏做团队专属可视化监控面板、用 `agent.prompt.before` 拦截敏感指令，或通过 `contributes.mcpServers` **随插件一键分发团队 MCP 服务** |

三者并不是互斥关系，而是可以丝滑组合：你可以写一个纯声明式（`declarative`）的 `orca-plugin.json`，把团队内部的远程 MCP Server（`contributes.mcpServers`）、常用工作区快捷键（`keybindings`）和状态栏按钮打包在同一个 Git 仓库里，新同事一行 `orca plugin install` 即可全套配齐！

### `orca-plugin.json` 四级权限模型与 `--approve` 显式授权机制

所有新版插件均采用第 2 版清单格式（`"manifestVersion": 2`），并遵循最小权限原则在顶层声明四个递增 `execution` 级别之一：

1. **`"data"`（纯静态资源，免审批即装即用）**：应用主题（`themes`）、终端配色（`terminalThemes`）、文件图标（`iconThemes`）、TextMate 语法高亮（`syntaxes`）、字体（`fonts`）与多语言界面包（`languagePacks`）。安装与启用完全无需 `--approve`。
2. **`"declarative"`（声明式动作配置，需审批但不运行自定义代码）**：绑定到 Orca 内置动作的命令面板项（`commands[].action`）、快捷键（`keybindings`）、底部状态栏项（`statusBarItems`）、云端沙箱配方（`vmRecipes`）以及共享 `mcpServers`。
3. **`"sandboxed-ui"`（沙箱隔离界面）**：右侧边栏面板（`panels`，支持原生语义组件 `"ui": "components"` 或独立网页 `"ui": "html"`）与自定义文件编辑器（`customEditors` / `newFiles`）。面板运行在严格隔离环境中：**禁止发起外部网络请求**，也不会暴露宿主机真实文件路径，更不能直接向终端注入按键。
4. **`"trusted-worker"`（独立进程受信任 Node Worker）**：允许声明 `main`（如 `src/worker.ts`）、监听工作区与 Agent 状态事件（`contributes.events`）、挂载前置/后置拦截钩子（`contributes.hooks`）、执行自定义代码命令，并按需申请最多 32 项细粒度 `capabilities`（如 `{ "kind": "agent:read" }`、`{ "kind": "workspace:read" }`、`{ "kind": "storage:own" }`、`{ "kind": "notifications:show" }`、`{ "kind": "terminal:send" }`）。

> [!IMPORTANT]
> **`--approve <fingerprint>` 安全显式授权红线**
> 只要插件的 `execution` 高于 `"data"`，首次执行 `install`、`enable` 或 `dev watch` 时，Orca 都会在写入或运行任何代码前主动中止并返回**退出码 `3`**（`error.code === "approval_required"`）。返回的 JSON `error.data` 会完整列出该插件请求的执行档位、能力详情、发布者、源码仓库，以及一个与当前文件内容强绑定的加密指纹 `--approve <fingerprint>`。
> - **必须先将权限清单透明展示给用户确认**，仅在用户明确同意安装该插件并授予对应权限后，才带上 Orca 给出的真实 fingerprint 重新执行。
> - **严禁代用户静默审批，也严禁编造或复用旧指纹**。一旦插件后续修改新增了任何 `capabilities` 或命令，旧授权会立即失效（`approval_stale`）并触发新一轮指纹确认。

### 零构建隔离面板与独立进程 Node Worker 职责分离

开发 Orca 插件**完全不需要配置 Webpack、Vite 或 Rollup**：

- **源码直跑与强类型保障**：Orca 加载时直接剥离 TypeScript 类型并编译 JSX。运行 `orca plugin types <dir>` 即可在 `.orca/types/` 下生成全套类型声明，日常只需运行 `npx tsc -p .` 做纯类型校验。
- **Components 语义面板（`"ui": "components"`）**：所有组件与状态原语直接从 `'orca'` 导入（如 `Stack`、`Row`、`Card`、`Heading`、`Text`、`Badge`、`Button`、`Input`、`Table`、`RelativeTime`，以及响应式原子状态 `atom`、`derived`、`read`、`set`、`update`）。注意这里没有 React Hooks 也不写原生 HTML DOM 标签——带键名的 `atom('draft', '', { persist: 'plugin' })` 能在热重载与面板开关之间自动持久化状态；面板代码只能导入 `'orca'`、`'orca/*'` 与相对路径模块（如 `./protocol`）。
- **后台 Node Worker（`main`）**：入口模块**必须使用默认导出 `export default function activate(orca: OrcaWorkerApi)`**（写成具名导出 `export function activate` 将永远不会被调用！）。由于每次保存 `worker.ts` 都会重启 Worker 进程并清空内存变量，凡是需要跨保存或跨休眠保留的计数器与缓存，都应写入 `orca.storage`（需申请 `storage:own`）。面板与 Worker 之间通过在 `src/protocol.ts` 中声明共享接口，使用类型安全的 `plugin.request(...)` 与 `orca.panels.handle(...)` 双向通信。

---

## 递进式实战演练

### 实战 1：盘点主机 MCP Servers 与管理已安装插件

在编写自定义扩展前，先用 CLI 摸清当前 Orca 主机上已接入的 MCP 服务与插件目录生态。

**第 1 步：查询当前主机配置的全部 MCP Servers**

```bash
orca mcp list --json
```

**预期界面反馈**：输出的 JSON 会清晰列出每个 MCP 服务的 ID、名称、传输方式（本地 `stdio` 命令行或远程 Streamable HTTP URL）、`sourcePluginKey`（若是由插件通过 `contributes.mcpServers` 注入，在 `Settings → MCP servers` 中会归类在 *From plugins* 下）、排除的 Agent 列表及显式绑定的工作区数量。

**第 2 步：开启插件系统总开关，查看插件列表与安装流程**

```bash
orca plugin system on --json
orca plugin list --json
orca plugin catalog list --json
```

安装插件支持目录源 ID（`publisher.id`）、GitHub 仓库简写（`owner/repo[@ref]`）、Git URL 或本地文件夹。纯静态主题语法插件一步直装，而含代码或声明式动作的插件则遵循标准的“先看权限单，再带指纹授权”两步闭环：

```bash
# 1. 纯静态语法/主题插件（execution: "data"）：免审批一步安装启用
orca plugin install stablyai/orca-gleam-syntax --json

# 2. 声明式或含代码插件：首次执行返回退出码 3 (approval_required)，在 error.data 中列出权限清单与指纹
orca plugin install ./zh/10-plugins-and-extensions --json
# 向用户确认权限无误后，附带返回的真实指纹完成安装：
# orca plugin install ./zh/10-plugins-and-extensions --approve ap1-... --json
```

---

### 实战 2：使用 `plugin create` 与 `plugin types` 一键生成插件脚手架与类型定义

下面我们动手开发一个实用的 **Agent Pulse（Agent 待办脉搏）** 插件：当任意终端里的 Agent 进入 `blocked` 或 `waiting`（等待人工介入）状态时，后台 Node Worker 自动在持久化存储中累加提醒次数，实时推送给右侧边栏面板，并提供一个命令面板一键清零入口。

**第 1 步：在临时实验目录使用 `worker-panel` 模板初始化工程**

*（提示：当 `engines.orca >= 1.4.246` 时无需传 `--publisher`，Orca 在本地文件夹开发时自动推导为 `local`，在 GitHub 发布安装时自动按仓库 Owner 推导。）*

```bash
mkdir -p /tmp/orca-plugin-lab
orca plugin create /tmp/orca-plugin-lab/agent-pulse \
  --template worker-panel \
  --id agent-pulse \
  --name "Agent Pulse" \
  --json

orca plugin types /tmp/orca-plugin-lab/agent-pulse --json
```

**第 2 步：编辑 `orca-plugin.json`，声明面板、命令与 `agent.status.changed` 事件订阅**

将 `/tmp/orca-plugin-lab/agent-pulse/orca-plugin.json` 更新为：

```json
{
  "manifestVersion": 2,
  "id": "agent-pulse",
  "name": "Agent Pulse",
  "version": "0.1.0",
  "description": "在右侧边栏实时统计进入 blocked 或 waiting 状态、等待人工决策的 Agent 次数。",
  "engines": {
    "orca": ">=1.4.246"
  },
  "execution": "trusted-worker",
  "pluginApi": 1,
  "main": "src/worker.ts",
  "contributes": {
    "panels": [
      {
        "id": "pulse",
        "title": "Agent 脉搏",
        "icon": "activity",
        "entry": "src/panel.tsx",
        "ui": "components"
      }
    ],
    "commands": [
      {
        "id": "pulse.reset",
        "title": "Agent 脉搏：清零待处理计数",
        "when": "global"
      }
    ],
    "events": [
      {
        "on": "agent.status.changed"
      }
    ]
  },
  "capabilities": [
    { "kind": "agent:read" },
    { "kind": "storage:own" },
    { "kind": "notifications:show" }
  ]
}
```

**第 3 步：编写共享协议 `src/protocol.ts`、后台 `src/worker.ts` 与组件面板 `src/panel.tsx`**

在 `src/protocol.ts` 中声明面板与 Worker 共享的强类型通信契约：

```typescript
export interface PulseState {
  blockedCount: number
  lastUpdatedAt: number | null
}

declare module 'orca' {
  interface PluginRequests {
    'pulse.get': { output: PulseState }
    'pulse.reset': { output: PulseState }
  }
  interface PluginPanelEvents {
    'pulse.updated': PulseState
  }
}
```

在 `src/worker.ts` 中实现持久化计数、RPC 响应、命令注册与事件监听：

```typescript
import type { OrcaWorkerApi } from 'orca/worker'
import type { PulseState } from './protocol'

const STORAGE_KEY = 'pulseState'

// 从插件专属存储读取状态，确保热重载重启 Worker 后数据不丢失
async function readState(orca: OrcaWorkerApi): Promise<PulseState> {
  const saved = await orca.storage.get(STORAGE_KEY)
  if (saved && typeof saved === 'object' && 'blockedCount' in saved) {
    return saved as PulseState
  }
  return { blockedCount: 0, lastUpdatedAt: null }
}

export default function activate(orca: OrcaWorkerApi): void {
  orca.panels.handle('pulse.get', async () => readState(orca))

  const resetCounter = async (): Promise<PulseState> => {
    const next: PulseState = { blockedCount: 0, lastUpdatedAt: Date.now() }
    await orca.storage.set(STORAGE_KEY, next)
    orca.panels.post('pulse.updated', next)
    return next
  }

  orca.panels.handle('pulse.reset', resetCounter)
  orca.commands.register('pulse.reset', async () => {
    await resetCounter()
  })

  orca.events.on('agent.status.changed', async (event) => {
    if (event.state !== 'blocked' && event.state !== 'waiting') return
    const current = await readState(orca)
    const next: PulseState = {
      blockedCount: current.blockedCount + 1,
      lastUpdatedAt: event.receivedAt
    }
    await orca.storage.set(STORAGE_KEY, next)
    orca.panels.post('pulse.updated', next)
  })
}
```

在 `src/panel.tsx` 中用 Orca 原生组件绘制侧边栏面板（使用 `<RelativeTime />` 自动跳秒，无需任何轮询定时器）：

```tsx
import {
  atom,
  Badge,
  Button,
  Card,
  Heading,
  plugin,
  read,
  RelativeTime,
  Row,
  set,
  Stack,
  Text,
  type PanelContext
} from 'orca'
import type { PulseState } from './protocol'

const pulse = atom<PulseState>({ blockedCount: 0, lastUpdatedAt: null })

async function clearCount(): Promise<void> {
  const next = await plugin.request('pulse.reset')
  set(pulse, next)
}

export function setup(ctx: PanelContext): void {
  ctx.subscriptions.push(plugin.on('pulse.updated', (next) => set(pulse, next)))
  void plugin.request('pulse.get').then((initial) => set(pulse, initial))
}

export default function PulsePanel() {
  const state = read(pulse)
  return (
    <Stack gap="md">
      <Row justify="between" align="center">
        <Heading level={2}>Agent 脉搏</Heading>
        <Badge tone={state.blockedCount > 0 ? 'warning' : 'success'}>
          {state.blockedCount} 次待介入
        </Badge>
      </Row>
      <Card title="人工介入监控器" description="自动统计进入 blocked 或 waiting 状态的 Agent 会话。">
        <Stack gap="sm">
          {state.lastUpdatedAt !== null ? (
            <Text muted size="xs">
              最近更新于 <RelativeTime at={state.lastUpdatedAt} />
            </Text>
          ) : (
            <Text muted size="xs">暂无阻塞事件记录。</Text>
          )}
          <Button variant="outline" icon="refresh" onPress={clearCount}>
            清零计数器
          </Button>
        </Stack>
      </Card>
    </Stack>
  )
}
```

---

### 实战 3：启动 `dev watch` 热重载开发面板，并用 `dev emit` 模拟事件调试 Worker

代码写好后无需打包编译，直接挂载到运行中的 Orca 实时热重载，并通过 CLI 注入模拟事件验证全链路。

**第 1 步：启动带自动检查与实时面板截图的 `dev watch`**

```bash
orca plugin dev watch /tmp/orca-plugin-lab/agent-pulse \
  --check \
  --shot /tmp/orca-plugin-lab/agent-pulse/.orca/shots \
  --json
```

首次运行会返回退出码 `3`（`approval_required`），清晰列出 `trusted-worker` 与 `agent:read`、`storage:own`、`notifications:show` 权限及 `--approve <fingerprint>`。确认无误后附带该指纹重跑并保持终端常驻监听。

**第 2 步：唤起右侧边栏面板，并用 `dev emit` 与 `dev request` 极速联调**

打开第二个终端，将面板展示在 Orca 右侧边栏，然后直接向 Worker 发射一条模拟的 `agent.status.changed` 事件并读取 RPC 返回值：

```bash
# 在 Orca 右侧边栏打开刚加载的面板
orca plugin open local.agent-pulse --panel pulse --json

# 模拟发射一条 Agent 进入 blocked 状态的事件（无需等待真实 Agent 卡住）
orca plugin dev emit /tmp/orca-plugin-lab/agent-pulse agent.status.changed \
  --data '{"workspaceId":null,"paneKey":"tab-1:pane-1","state":"blocked","receivedAt":1735000000000}' \
  --json

# 从命令行直接像面板一样调用 Worker 的 pulse.get 处理器
orca plugin dev request /tmp/orca-plugin-lab/agent-pulse pulse.get --json
```

**预期界面反馈**：`dev request` 立即返回 `{"blockedCount": 1, "lastUpdatedAt": 1735000000000}`，Orca 右侧边栏里的徽章瞬间变为橙色警告态 `1 次待介入`；此后你每次在编辑器修改并保存 `src/panel.tsx`，`dev watch` 终端都会实时吐出 `reloaded`、`check` 通过报告以及最新渲染出的 PNG 截图路径！

---

### 实战 4：运行 `validate`、`check`、`shot` 截图验收并生成 `release-entry` 发布

在将插件交付给团队或发布到社区插件目录之前，跑通完整的离线校验与视觉截图验收流水线。

**第 1 步：执行全套质量门禁与真实渲染截图验收**

```bash
orca plugin validate /tmp/orca-plugin-lab/agent-pulse --json
orca plugin inspect /tmp/orca-plugin-lab/agent-pulse --json
orca plugin check /tmp/orca-plugin-lab/agent-pulse --json
orca plugin test /tmp/orca-plugin-lab/agent-pulse --json

# 导出 Orca 实际绘制的面板 PNG 截图进行视觉验收
orca plugin shot local.agent-pulse \
  --panel pulse \
  --out /tmp/orca-plugin-lab/agent-pulse/.orca/shots/verified-panel.png \
  --json
```

*（进阶技巧：当 Orca 主窗口处于隐藏或最小化状态时，还可以给 `plugin shot` 传入 `--act '[{"press":{"text":"清零计数器"}}]'` 与 `--theme dark` / `--theme light`，在不干扰桌面的前提下自动完成点击交互后的亮/暗双主题截图验收！）*

**第 2 步：提交 Git 版本标签并生成 Catalog `release-entry`**

插件发布是公开行为并绑定你的 GitHub 身份，请仅在准备正式发布时推送远端仓库：

```bash
cd /tmp/orca-plugin-lab/agent-pulse
git init && git add .
git commit -m "feat(plugin): 初始化 agent-pulse 状态监控插件"
git tag v0.1.0

# 基于当前 Git HEAD 提交离线生成带精确哈希的目录发布条目
orca plugin release-entry . --json
```

将仓库推送到 GitHub，为仓库添加 `orca-plugin` Topic 标签，再把 `orca plugin release-entry` 输出的 JSON 粘贴进团队或社区的 `orca-catalog.json`，即可支持所有人一键安装！

---

## 本章配套模板导览

本章目录下提供了 2 个开箱即用的实战模板文件——其中 `orca-plugin.json` 采用零外部源码依赖的 `declarative` 架构，你克隆本仓库后**无需创建任何额外文件即可直接通过 `orca plugin validate` 实机校验**：

| 模板文件 | 适用场景 | 一键复制命令 |
| :--- | :--- | :--- |
| [orca-plugin.json](./orca-plugin.json) | 严格符合 `manifestVersion: 2` 规范的声明式团队工作流插件清单：一次性打包命令面板快捷项、`Mod+Shift+J` 快捷键、底部状态栏入口与团队共享 `mcpServers`。 | `cp zh/10-plugins-and-extensions/orca-plugin.json ./my-team-pack/` |
| [plugin-dev-loop.sh](./plugin-dev-loop.sh) | 插件本地质量门禁与热重载一键脚本（支持 `validate` / `gate` / `watch` 三种模式，自动串联 `types`、`validate`、`inspect`、`check`、`test` 与 `dev watch --check --shot`）。 | `cp zh/10-plugins-and-extensions/plugin-dev-loop.sh ./my-plugin/` |

现在就可以在终端用本机 Orca CLI 直接校验本章附带的清单模板：

```bash
chmod +x ./zh/10-plugins-and-extensions/plugin-dev-loop.sh
./zh/10-plugins-and-extensions/plugin-dev-loop.sh validate ./zh/10-plugins-and-extensions
```

---

## 最佳实践与避坑对照表

| ✅ 推荐做法 | ❌ 常见误区 |
| :--- | :--- |
| **始终选用够用的最低 `execution` 级别**（`data` → `declarative` → `sandboxed-ui` → `trusted-worker`），并只申请真正用到的 `capabilities`。 | **切勿不管什么插件都配成 `trusted-worker`** 或顺手塞十几个无关权限——用户审批时会看到每一项敏感授权请求。 |
| **在 `manifestVersion: 2`（`engines.orca >= 1.4.246`）中省略已弃用的 `publisher` 字段**，使用简洁的 kebab-case 作为 `id`。 | **切勿以 `orca-` 作为插件 `id` 前缀**，也不要占用 `stablyai`、`official`、`anthropic`、`openai`、`github` 等保留发布者名称（非官方源安装会被直接拒绝）。 |
| **在 `components` 面板中使用带键名的 `atom('draft', '', { persist: 'plugin' })` 与 `<RelativeTime at={ms} />`**，且仅在交互回调中调用 `set`/`update`。 | **严禁在组件渲染函数执行期间调用 `set()` / `update()`**，不要用 `setInterval` 轮询刷新相对时间，也不要在面板里写 `fetch('https://...')`（隔离面板无外网权限）。 |
| **Worker 入口一律使用默认导出 `export default function activate(orca)`**，并将需要跨保存保留的状态存入 `orca.storage`。 | **切勿写成具名导出 `export function activate`**（Orca 永远不会调用它），也不要指望模块全局变量能在 Worker 热重载重启后存活。 |
| **遇到退出码 `3` (`approval_required`) 时先通过 `orca plugin inspect` 向用户透明展示权限清单**，获得明确同意后再传入 `--approve <fingerprint>`。 | **严禁未经用户许可代为静默审批**，也不要在修改权限后强行复用旧指纹或自己伪造指纹字符串。 |

---

## 故障排查

| 报错代码 / 现象 | 常见原因 | 解决方案 |
| :--- | :--- | :--- |
| `plugin_system_disabled` | 当前 Orca 主机的插件总开关尚未开启。 | 运行 `orca plugin system on --json`，或前往 `Orca Settings → Plugins` 点击 **Turn on plugins**。 |
| `approval_required` / `approval_stale`（退出码 `3`） | 插件首次申请执行代码/宿主动作，或编辑代码后新增了 `capabilities` 与命令导致旧授权过期。 | 查看 `--json` 输出中 `error.data` 列出的完整授权项，向用户确认同意后，复制最新给出的 `--approve <fingerprint>` 重新执行对应命令。 |
| `plugin_invalid`（退出码 `2`） | 清单存在未知字段、`engines.orca` 低于某字段要求的最低版本、入口文件缺失，或 `orca.host.call('...')` 调用了当前权限表面不支持的宿主方法。 | 运行 `orca plugin validate <dir> --json` 逐条对照 `error.data.errors` 修复（例如使用 `mcpServers` 或 `statusBarItems[].alignment` 时将 `engines.orca` 提升至 `">=1.4.300"`）。 |
| `plugin_check_failed`（退出码 `1`） | `components` 面板在无头预渲染时抛错，或面板/自定义编辑器里写了裸 npm 包导入（如 `import React from 'react'`）。 | 面板脚本仅允许导入 `'orca'`、`'orca/*'` 及相对路径文件；如需引入第三方工具库，请将其 ESM 文件拷入插件目录或提前打包并标记 `--external:orca --external:'orca/*'`。 |
| `unknown_method` 或 `shot` 返回 `pendingRequests > 0` | 面板调用了 `plugin.request('foo')`，但 Worker 未注册对应的 `orca.panels.handle('foo', ...)`，或把入口误写成了具名导出 `export function activate`。 | 检查 `src/worker.ts` 确保使用 `export default function activate(orca)`，通过 `orca plugin logs <plugin-key> --json` 查看异常日志，并用 `orca plugin dev request <dir> foo --json` 单独验证处理器。 |
| `plugin install` 报 `git_auth_failed` | Orca 所在主机的 Git 凭据助手或 SSH Agent 无权拉取目标私有仓库（出于安全规范，Orca 拒绝在 URL 中明文夹带账号或 Token）。 | 在运行 Orca 的主机上配置好 Git 认证（如 `gh auth setup-git`、`osxkeychain` 或 SSH Agent）后重试安装。 |

---

## 课后自测与上下章导航

恭喜你学完《Orca 实战操作手册》的全部十大章节！现在可以在 Orca 中运行最后一关交互测验，检验你对 MCP 服务治理、`orca-plugin.json` 四级权限模型与零构建插件研发闭环的掌握度：

```text
/lesson-quiz 10-plugins-and-extensions
```

想全面回顾 `01` ~ `10` 章的综合段位并查漏补缺？随时运行水平自测：

```text
/self-assessment
```

- **官方文档参考**：[https://orca.dev/docs](https://orca.dev/docs)
- **本机插件开发完整手册**：在终端运行 `orca skills get orca-plugin-authoring`（以及 `--reference references/manifest.md` / `references/components.md` / `references/testing.md`）可随时查阅与当前客户端完全同步的宿主 API 字典。

---

[← 上一章：09. Computer Use 桌面操控与模拟器](../09-computer-use-and-emulators/README.md) | [返回完整学习路线图 →](../LEARNING-ROADMAP.md)
