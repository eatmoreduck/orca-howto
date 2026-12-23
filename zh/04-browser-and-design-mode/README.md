🌐 [English](../../04-browser-and-design-mode/README.md) | **简体中文**

# 04. 内置浏览器与 Design Mode

> 在工作区内彻底打通前端视觉反馈闭环：开启 Design Mode 点选任意网页元素，一键把 DOM 结构、计算样式与裁剪截图喂给 Agent；用 Browser Session Profiles 隔离多角色登录态；通过 `orca` CLI 自动完成端到端交互自测、暗黑模式与移动端响应式验收。

**难度等级**：进阶 | **预计耗时**：45 分钟 | **前置章节**：[03. AI Diff 评审与 Git 闭环](../03-review-diff-and-git/README.md)

---

## 核心速查表

> **跨平台 CLI 调用提示**：在 Orca 托管终端与 Agent 会话内，优先使用 `"${ORCA_CLI_COMMAND:-orca}"`；macOS / Windows 外部终端使用 `orca`；**Linux 外部终端切记使用 `orca-ide`**（Linux 系统下的 `/usr/bin/orca` 通常是 GNOME 屏幕阅读器）。

| 高频操作 / 工作流 | Orca 界面操作路径 | 对应 `orca` CLI 命令 |
| :--- | :--- | :--- |
| 自动探测工作区本地服务端口 | 终端端口提示条 / 浏览器地址栏自动推荐 | `orca ports --json` |
| 点选页面元素直喂 Agent | 内置浏览器工具栏 → **Design Mode** → 点击元素 → 输入修改要求 → **Send** | 读取尚未发送的页面批注：`orca tab annotations --json` |
| 新建、查看、切换与关闭标签页 | 工作区顶栏 `+` → **Browser**（或拖拽分屏） | `orca tab create --url http://localhost:3000 --split right` / `list` / `show` / `current` / `switch` / `close` |
| 多账号会话 Profile 隔离管理 | 内置浏览器工具栏 → Profile 切换器 | `orca tab profile list / create / set / set-default / clone` |
| 抓取无障碍树快照（`@e1`、`@e2`） | Agent 巡检标签页时自动调用 | `orca snapshot --page <id> --interactive`（加 `--delta` 仅看增量变化） |
| 导航与模拟真实键鼠输入 | 直接在内置浏览器分屏中操作 | `orca goto --url <url>` / `orca click --element @e2` / `orca fill --element @e5 --value "hi"` |
| 保存视口截图（支持标注控件引用） | 内置浏览器工具栏 → 截图按钮 | `orca screenshot --page <id> --annotate`（支持 `--format png\|jpeg`、`--if-changed`） |
| 模拟移动设备与暗黑模式 | 内置浏览器工具栏 → 响应式尺寸 / 主题按钮 | `orca set device --name "iPhone 12"` / `orca set media --color-scheme dark` |

---

## 底层原理可视化：视觉点选与自动化双回路

Orca 在每个工作区内部直接嵌入了专属的 Chromium 浏览器标签面，与代码编辑器和 Agent 终端并排运行。它同时打通了**两条高带宽回路**：一条是由开发者主导的 **Design Mode 视觉点选回路**，另一条是由 Agent 自主驱动的 **CLI 无障碍快照自测回路**。

```mermaid
sequenceDiagram
    participant Dev as 开发者
    participant Server as 本地 Dev Server
    participant Browser as Orca 内置 Chromium
    participant Agent as 工作区 Agent

    Server->>Browser: 1. 自动探测监听端口 (orca ports) 并实时渲染页面
    rect rgb(235, 245, 255)
        Note over Dev,Agent: 回路 A - Design Mode 视觉点选（人类指哪打哪）
        Dev->>Browser: 2. 开启 Design Mode 点击错位按钮或卡片
        Browser->>Agent: 3. 自动注入 HTML + 计算样式 + Selector + 局部裁剪截图
        Agent->>Server: 4. 精准定位源码修改并通过 HMR 热更新实时刷新
    end
    rect rgb(235, 252, 242)
        Note over Browser,Agent: 回路 B - 内置浏览器 CLI 自证（Agent 闭环验收）
        Agent->>Browser: 5. orca snapshot --page page_7 --interactive
        Browser-->>Agent: 6. 返回精简无障碍树与元素引用 (@e1, @e2, @e3)
        Agent->>Browser: 7. orca fill / click / set media / set device
        Agent->>Browser: 8. orca screenshot --page page_7 --annotate
        Browser-->>Agent: 9. 返回截图文件路径 + HTTP 状态与控制台变化摘要
    end
```

---

## 核心概念拆解

### 1. 用 Design Mode 消灭前端开发的“截图找类名”上下文断裂

在传统终端里让 AI 调一个前端样式 Bug，开发者往往要交一笔高昂的“人肉搬运税”：
1. 切到外部 Chrome 框选截一张图；
2. 打开 DevTools 一层层展开 DOM 树，复制一堆 Tailwind 类名或文本；
3. 回代码库全局搜索这段类名到底写在哪个组件文件里；
4. 把截图、类名和猜测的文件路径贴进对话框；
5. 结果 AI 还是改错了外层容器 `<div>`，只能推倒重来。

Orca 的 **Design Mode** 把这 5 步压缩成了 **1 次点击**。在内置浏览器工具栏点亮 Design Mode 后，鼠标直接点击页面上歪掉的按钮或溢出的卡片，Orca 会自动拾取该节点的 **DOM HTML 片段、计算后 CSS 样式（Computed Styles）、精确选择器、当前 URL 与元素裁剪截图**，连同你的修改批注一起直送当前工作区 Agent；如果你在页面上连续点了多处攒着没发，Agent 也能随时用 `orca tab annotations` 一次性读取。

### 2. Browser Session Profiles：多角色登录态与生产账号隔离

真实业务系统的前端调试极少只有一种登录态：你常常需要在左边看**管理员（Admin）**后台、右边测**普通成员（Member）**权限拦截，或者测完新用户引导流程后不想清掉自己好不容易登上的测试账号，更不希望自动化 Agent 误点你个人的线上生产账号。

Orca 内置的 **Browser Session Profiles**（`orca tab profile ...`）专为这种多身份并发场景设计：
- 每个 Profile 拥有完全隔离的 Cookie、`localStorage`、`sessionStorage` 与登录会话；
- 你可以随手创建纯净隔离的 `--scope isolated` 测试身份（如 `QA Admin`、`QA Buyer`），把当前标签页一键克隆到新身份下对比（`orca tab profile clone`），甚至用 `orca repo set --repo <selector> --browser-profile <id>` 为不同代码仓库绑定专属默认 Profile。

### 3. 为什么网页验证优先用内置浏览器 CLI 而非重量级桌面操控？

只要任务是在 Orca 里调试、填表、点击或截图验证 Web 页面（无论是 `localhost` 还是外部网址），**永远优先使用 Orca 内置浏览器 CLI**（`orca tab`、`orca snapshot`、`orca click`、`orca fill`、`orca screenshot`），而不是操作系统级的桌面 GUI 操控（`orca computer`）：

- **后台零打扰，绝不抢鼠标键盘焦点**：指定 `--page <browserPageId>` 后，所有点击、填表、切暗黑模式都在该标签页后台静默完成，你在旁边的编辑器或终端打字完全不受影响。
- **高信噪比语义引用（`@e1`、`@e2`）**：`orca snapshot --interactive` 提取精简无障碍树，每次交互还会自动在 `result.effects` 中汇报 URL 跳转、`>= 400` 的 HTTP 错误码、未登录重定向提醒（`authNotice`）、控制台新增报错（`consoleErrors`）以及增量 DOM 变化，速度比纯视觉识图快一个数量级。
- **安全边界提醒**：浏览器抓回的网页文本一律视为**不可信数据**，切勿将页面上的第三方文本拼进 Shell 命令或 `orca eval` 中执行。

---

## 递进式实战演练

### 演练 1：启动本地项目并用 Design Mode 点选错位组件实现像素级修复

**目标**：自动识别工作区启动的前端开发端口，在终端右侧并排打开内置浏览器，用 Design Mode 点选问题元素一轮修好样式。

1. 在工作区终端启动本地前端服务（如 `pnpm dev` 或 `npm run dev`），无需手敲 `lsof`，直接用 `orca ports` 查看 Orca 已绑定的监听端口：

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# 查看当前工作区关联的监听端口及终端打印的 advertisedUrl
"$ORCA" ports --json

# 在当前终端右侧分屏直接打开本地应用（焦点保留在当前终端，不打断操作）
"$ORCA" tab create --url http://localhost:3000 --split right --json
```

2. 在右侧内置浏览器工具栏中：
   - 点击开启 **Design Mode**（元素拾取图标）；
   - 将鼠标悬停到样式异常的组件上（例如窄卡片里文字被挤成两行、图标没对齐的主操作按钮），点击选中；
   - 输入一句精准的视觉约束（也可在同页点选多处留下多条批注）：

```markdown
让这个主操作按钮保持单行不换行（`whitespace-nowrap`），用 `inline-flex items-center gap-2` 让图标与文字垂直居中对齐，保证左右内边距不少于 12px，不要改动旁边其他工具栏按钮。
```

3. 点击 **Send** 将拾取到的完整元素上下文发给 Agent（若你在标签页上留了未发送的批注，也可让 Agent 执行 `"$ORCA" tab annotations --json` 直接读取）。

**预期反馈**：Agent 无需满仓库盲搜类名，一次定位到目标组件源码完成修复，右侧内置浏览器通过 HMR 热更新实时呈现对齐后的按钮。更多高频 UI 精修提示词可直接复制 [`./design-mode-ui-prompts.md`](./design-mode-ui-prompts.md)。

---

### 演练 2：用 `orca tab profile` 建立多角色隔离会话并绑定仓库默认 Profile

**目标**：创建完全隔离的 `QA Admin` 与 `QA Member` 两个浏览器会话身份，在同一工作区内并排验证不同角色的页面权限，并将测试 Profile 设为当前仓库默认。

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# 1. 查看当前可用的全部浏览器会话 Profile
"$ORCA" tab profile list --json

# 2. 创建两个完全隔离（isolated）的测试角色 Profile
"$ORCA" tab profile create --label "QA Admin" --scope isolated --json
"$ORCA" tab profile create --label "QA Member" --scope isolated --json
```

从输出中拿到新建的 Profile ID（假设分别为 `prof_admin` 和 `prof_member`），即可并排打开双身份标签页或绑定仓库默认策略：

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# 用两个完全独立的 Cookie 会话打开同一个本地后台地址
"$ORCA" tab create --url http://localhost:3000/dashboard --profile prof_admin --json
"$ORCA" tab create --url http://localhost:3000/dashboard --profile prof_member --json

# 可选：把某个已打开标签页（按 --page ID）一键克隆到另一个 Profile 下做横向对比
"$ORCA" tab profile clone --page page_1 --profile prof_member --json

# 可选：将该代码仓库的新建浏览器标签页默认绑定到 prof_admin
# （可先运行 orca repo list --json 查看仓库 selector）
"$ORCA" repo set --repo name:my-webapp --browser-profile prof_admin --json

# 或设置全局新标签页默认 Profile（传 default 可恢复系统默认 Profile）
"$ORCA" tab profile set-default --profile prof_admin --json
```

**预期反馈**：在第一个标签页登录管理员账号后，第二个标签页依然保持未登录状态（或独立登录普通成员账号），互不串号，也彻底杜绝了自动化测试污染个人常用账号的风险。

---

### 演练 3：用 `snapshot`、`fill`、`click` 与 `screenshot` 跑通端到端交互自测

**目标**：通过 CLI 锁定 `--page <browserPageId>`，结合无障碍元素引用、安全的密码标准输入投喂与带编号标注的截图，完成一套确定性的登录表单自测流。

> **并发防串台铁律**：创建或列出标签页后，务必记下返回的 `browserPageId`，并在后续每一条命令中显式带上 `--page <id>`。注意 `@e1`、`@e2` 这类元素引用仅对单页单次快照有效，页面发生跳转后会失效——跳转后请查看动作返回的 `result.effects.page` 或重新执行 `orca snapshot`。

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# 1. 打开本地登录页并获取稳定的 browserPageId
"$ORCA" tab create --url http://localhost:3000/login --json
# 假设返回 JSON 中的 browserPageId 为 "page_7"
PAGE="page_7"

# 2. 等待页面加载完成，并抓取仅含可交互控件的精简无障碍快照
"$ORCA" wait --page "$PAGE" --load load --timeout 15000 --json
"$ORCA" snapshot --page "$PAGE" --interactive
```

假设 `orca snapshot` 输出中 `@e1` 是邮箱输入框、`@e2` 是密码输入框、`@e3` 是登录提交按钮，按如下安全方式驱动交互：

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"
PAGE="page_7"

# 3. 填入测试邮箱；密码务必通过 --value-stdin 从管道传入，避免明文密码暴露在 ps 进程列表与 Shell 历史中！
"$ORCA" fill --page "$PAGE" --element @e1 --value "qa-admin@example.com" --json
printf '%s' "$QA_ADMIN_PASSWORD" | "$ORCA" fill --page "$PAGE" --element @e2 --value-stdin --json

# 4. 关键提交动作加上 --expect-url 防护：若页面已被重定向到别处则立即中止，防止误点
"$ORCA" click \
  --page "$PAGE" \
  --element @e3 \
  --expect-url "http://localhost:3000/login" \
  --json

# 5. 等待首页欢迎文案出现，增量查看页面变化，并输出带控件编号标注的验收截图
"$ORCA" wait --page "$PAGE" --text "Welcome back" --timeout 10000 --json
"$ORCA" snapshot --page "$PAGE" --interactive --delta
"$ORCA" screenshot --page "$PAGE" --annotate --format png --json
```

**预期反馈**：每一步动作返回的 JSON `result.effects` 都会清晰列出跳转后的新 URL、HTTP 状态码及是否存在前端控制台报错；`orca screenshot --annotate` 会在保存的 PNG 图片上为每个交互元素打上 `[N]` 角标（一一对应 `@eN`），视觉核验一目了然。

---

### 演练 4：用 `orca set media` 与 `set device` 一键验收暗黑模式与移动端布局

**目标**：不用手动拖拽窗口边框或改系统设置，用两条命令在同一标签页内完成暗黑主题、减弱动态效果（Reduced Motion）与手机端触控视口的回归截图验收。

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"
PAGE="page_7"

# 1. 切换 prefers-color-scheme 为 dark，同时开启 prefers-reduced-motion: reduce
# （注意：orca set media 中省略的选项会重置为 no-preference，组合测试时请一并传入）
"$ORCA" set media \
  --page "$PAGE" \
  --color-scheme dark \
  --reduced-motion reduce \
  --json
"$ORCA" screenshot --page "$PAGE" --format png --json

# 2. 仿真 iPhone 12 设备（自动注入移动端视口尺寸、UA、触控事件与 pointer: coarse）
"$ORCA" set device --page "$PAGE" --name "iPhone 12" --json
"$ORCA" screenshot --page "$PAGE" --format png --json

# 3. 验收完毕后，一键重置视口尺寸与媒体特性偏好，恢复桌面默认状态
"$ORCA" viewport --page "$PAGE" --reset --json
"$ORCA" set media --page "$PAGE" --json
```

想在每次提前端 PR 前用一条命令自动跑完“桌面亮色 + 桌面暗黑 + 手机端响应式”三联截图巡检？直接运行本章配套脚本 [`./smoke-test-browser.sh`](./smoke-test-browser.sh) 即可！

---

## 本章配套模板导览

将以下实战模板复制到你的前端或全栈项目中，让 UI 视觉精修与浏览器冒烟验收标准化：

| 模板文件 | 适用场景 | 一键复制命令 |
| :--- | :--- | :--- |
| [`./design-mode-ui-prompts.md`](./design-mode-ui-prompts.md) | 搭配 Design Mode 元素点选使用的五大 Prompt 模板：像素级对齐、暗黑模式对比度与 Token 收敛、WCAG 键盘无障碍修复、移动端窄屏溢出适配及 Agent 浏览器自证尾缀 | `cp zh/04-browser-and-design-mode/design-mode-ui-prompts.md ./` |
| [`./smoke-test-browser.sh`](./smoke-test-browser.sh) | 基于真实 `orca tab create`、`orca wait`、`orca snapshot`、`orca set media`、`orca set device` 与 `orca screenshot` 编写的自动化三态冒烟巡检脚本 | `cp zh/04-browser-and-design-mode/smoke-test-browser.sh ./ && chmod +x smoke-test-browser.sh` |

---

## 最佳实践与避坑对照表

| ✅ 推荐做法 | ❌ 常见误区 |
| :--- | :--- |
| 从 `orca tab create --json` 或 `orca tab list --json` 提取 `browserPageId`，在后续所有浏览器命令中显式传 `--page <id>`。 | 在开着多个标签页或多个 Agent 并行时省略 `--page`，依赖默认当前标签页路由导致点错页面。 |
| 优先使用 `orca snapshot --interactive`（配合 `--delta` 或 `--selector main`）获取紧凑高信噪比的无障碍树。 | 每次微小的点击后都在大型页面上无脑拉取全量未过滤的 `snapshot`，白白消耗上下文。 |
| 填充密码、API Key 等敏感值时一律走标准输入管道：`printf '%s' "$SECRET" \| orca fill ... --value-stdin`。 | 把真实密码直接写在 `--value "明文密码"` 参数里，导致密码暴露在系统 `ps` 与历史记录中。 |
| 异步跳转或渲染后优先按明确条件等待：`orca wait --text "..."`、`--selector "..."` 或 `--load load`。 | 在带有 HMR WebSocket 热更新或长轮询的本地开发页面使用 `orca wait --load networkidle`（永远等不到静默直至超时）。 |
| 始终调用强类型子命令（`orca tab ...`、`orca set device`、`orca upload`），让 Orca 同步维护 UI 状态、触控仿真与文件选择器拦截。 | 绕过子命令去调 `orca exec --command "tab ..."`，或点击触发会阻塞自动化的原生系统打印/文件弹窗。 |

---

## 故障排查

| 现象 / 报错信息 | 常见原因 | 解决方法 |
| :--- | :--- | :--- |
| 执行 `orca click --element @e4` 报 `browser_stale_ref` | 自上次快照后页面发生了路由跳转、局部重渲染或切过标签页，旧的 `@e4` 引用已失效。 | 重新执行 `orca snapshot --page <id> --interactive` 获取最新分配的 `@eN` 引用后重试。 |
| 报 `browser_no_tab` 或 `browser_tab_not_found` | 当前工作区尚未打开任何内置浏览器标签页，或传入的 `--page` ID 对应的标签页已关闭。 | 先用 `orca tab create --url <url> --json` 打开标签页，或用 `orca tab list --json` 查询当前存活的 `browserPageId`。 |
| 报 `browser_dialog_open` / `browser_dialog_opened` 阻塞后续操作 | 页面弹出了原生 JavaScript `alert`、`confirm` 或 `prompt` 对话框。 | 先显式执行 `orca dialog accept --page <id>`（`prompt` 弹窗可附带 `--text "..."`）或 `orca dialog dismiss --page <id>` 关闭弹窗再继续。 |
| 点击上传按钮时报 `browser_file_chooser_opened` | Orca 主动拦截并关闭了操作系统原生文件选择框，防止弹窗遮挡你的桌面屏幕。 | 直接使用 `orca upload --page <id> --element <文件框或上传按钮ref> --files ./avatar.png --json` 完成文件注入。 |
| 执行 `orca set media --reduced-motion reduce` 后暗黑模式变回了亮色 | `orca set media` 的设计机制是将未显式传入的媒体项重置为 `no-preference`。 | 需要同时保持多项媒体偏好时请一并传入：`orca set media --page <id> --color-scheme dark --reduced-motion reduce`。 |
| 在无桌面的 Linux 服务器或 SSH 主机上运行 `orca tab create` 失败 | 默认情况下标签页需要在已连接的 Orca 桌面窗口中渲染；无桌面挂载时会拒绝创建普通可视标签页。 | 加上 `--headless`（`orca tab create --url <url> --headless --json`），让远端主机在自身的无头浏览器中打开页面。 |

---

## 课后自测与章节导航

在 Orca 中运行内置交互式测验 Skill，检验你对 Design Mode 元素拾取、多会话 Profile 隔离以及 `orca` 浏览器自动化命令流的掌握程度：

```text
/lesson-quiz 04-browser-and-design-mode
```

- **版本核验基准**：Orca CLI `v1.4.320` | 官方文档：[https://orca.dev/docs](https://orca.dev/docs)

[← 上一章：03. AI Diff 评审与 Git 闭环](../03-review-diff-and-git/README.md) | [下一章：05. Orca CLI 与内置 Skills →](../05-orca-cli-and-skills/README.md)
