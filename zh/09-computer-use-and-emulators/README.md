🌐 [English](../../09-computer-use-and-emulators/README.md) | **简体中文**

# 09. Computer Use 桌面操控与移动端模拟器

> 在不交出鼠标指针与键盘焦点的前提下，让 Agent 在后台静默操控原生桌面应用与外部已登录浏览器，并在 Orca 内嵌模拟器面板中实时验收 iOS Simulator 与 Android 应用。

| 难度等级 | 预计耗时 | 前置章节 | 验证版本 |
| :--- | :--- | :--- | :--- |
| **高阶 (Advanced)** | **1 小时** | [05. Orca CLI 与内置 Skills](../05-orca-cli-and-skills/README.md) | Orca `v1.4.320` |

> [!NOTE]
> **跨平台 CLI 可执行文件提示**
> - 在 Orca 托管终端与 Agent 会话内部，优先使用环境变量 `$ORCA_CLI_COMMAND`（或已注入 PATH 的 `orca`）。
> - 在 macOS 与 Windows 常规外部终端中，直接运行 `orca`。
> - **Linux 外部终端特别警示**：在非 Orca 托管终端中必须运行 `orca-ide`，切勿直接运行裸 `orca`（Linux 下 `/usr/bin/orca` 通常是 GNOME 屏幕阅读器）。

---

## 核心速查表

### 桌面应用后台操控 (`orca computer`)

| 操作目标 | 命令 / UI 入口 | 关键说明 |
| :--- | :--- | :--- |
| 查看平台操控能力 | `orca computer capabilities --json` | 查看 `supports.input.background`、`actions.typeTextElement` 等底层支持项 |
| 检查或申请系统权限 | `orca computer permissions [--id accessibility\|screenshots] --json` | 一键唤起系统“辅助功能（无障碍）”或“屏幕录制”权限配置引导 |
| 列出运行中桌面应用 | `orca computer list-apps --json` | 推荐优先使用返回的 Bundle ID（如 `com.apple.finder`）指定目标 |
| 后台静默启动应用 | `orca computer launch-app <app> --json` | 在后台拉起未打开的应用，不抢夺当前前台焦点（避免使用抢焦点的 `open -a`） |
| 列出目标应用窗口 | `orca computer list-windows --app <app> --json` | 返回 `--window-id` / `--window-index`，并标注 `isMinimized` 与 `isOffscreen` |
| 读取无障碍树快照 | `orca computer get-app-state --app <app> [--query <text>] --json` | 从 `result.snapshot.treeText` 读取元素索引；默认附带窗口截图（可加 `--no-screenshot`） |
| 事件驱动等待状态 | `orca computer wait --app <app> (--text <t> \| --enabled <t> \| --window-title <t>) --json` | 条件满足立即返回（默认 `10000` ms，上限 `--timeout 120000`）；严禁 `sleep` 轮询 |
| 点击元素或窗口坐标 | `orca computer click --app <app> (--element-index <n> \| --x <x> --y <y>) --json` | 支持 `--mouse-button right\|middle` 及修饰键 `--modifiers CmdOrCtrl+Shift` |
| 执行次级无障碍动作 | `orca computer perform-secondary-action --app <app> --element-index <n> --action <name> --json` | 执行控件公开的 `Invoke`、`Toggle`、`Expand`、`ScrollToVisible` 等语义动作 |
| 语义化写入控件值 | `orca computer set-value --app <app> --element-index <n> --value "text" --json` | 敏感信息请改用管道 + `--value-stdin`，避免明文落入 Shell 历史记录 |
| 向指定元素或焦点打字 | `orca computer type-text --app <app> [--element-index <n>] --text "text" --json` | 指定 `--element-index` 时可在后台直接写入光标处并自动回读校验，无需切焦点 |
| 发送单键或组合快捷键 | `orca computer press-key --app <app> --key Return --json` / `hotkey --key CmdOrCtrl+A` | 退出应用、锁屏、注销等高危快捷键会被 `system_shortcut_blocked` 安全拦截 |
| 通过原生剪贴板粘贴 | `orca computer paste-text --app <app> --text "text" --json` | 适合在已确认获得焦点的浏览器富文本编辑框（如邮件正文）中快速填入长文本 |
| 滚动视图或拖拽元素 | `orca computer scroll --app <app> --element-index <n> --direction down --json` | `orca computer drag` 支持按 `--from-element-index` / `--to-element-index` 或窗口坐标拖拽 |

### 移动端模拟器联调 (`orca emulator`)

| 操作目标 | 命令 / UI 入口 | 关键说明 |
| :--- | :--- | :--- |
| 开启移动端模拟器支持 | `Orca Settings → Mobile Emulator` | 首次使用前需开启；未开启时调用命令会返回 `emulator_disabled` |
| 列出本机所有设备与 AVD | `orca emulator devices --json` | 跨后端列出已开机与关机状态的 iOS Simulator、Android AVD 及 `adb` 真机 |
| 查看当前工作区会话 | `orca emulator list [--worktree all] --json` | 列出当前 Worktree 已挂载的模拟器会话（`--worktree all` 仅用于全局查看） |
| 挂载并激活目标设备 | `orca emulator attach "<设备名或序列号>" [--focus] --json` | 若设备未开机则自动拉起，启动实时流 helper 并绑定为当前 Worktree 默认设备 |
| 归一化坐标单击 (`0..1`) | `orca emulator tap <x> <y> --json` | 左上角为原点的 `0..1` 归一化比例坐标；单次点击务必优先用 `tap` 而非 `gesture` |
| 输入文本 | `orca emulator type "text" --json` | 美式键盘字符直接按键输入，非 ASCII 字符（如中文）自动走模拟器剪贴板粘贴 |
| 多点轨迹滑动手势 | `orca emulator gesture '<json-points>' --json` | 含 2~64 个 `begin` / `move` / `end` 归一化坐标点的 JSON 数组，无需配置延迟字段 |
| 触发硬件实体按键 | `orca emulator button <name> --json` | iOS：`home`、`side_button`；Android：`home`、`back`、`recents`、`power`、`volume_up`、`volume_down` |
| 旋转设备横竖屏方向 | `orca emulator rotate <portrait\|landscape_left\|...> --json` | 旋转方向在后续点击与滑动手势中持续生效 |
| 导出移动端无障碍树 | `orca emulator ax --json` | iOS 输出 `serve-sim` 节点树（`0..1` 坐标，上限 500 节点）；Android 输出 `uiautomator` 树 |
| Android APK 专属指令 | `orca emulator install <apk> [--reinstall] --json` / `launch <pkg>` / `permissions` / `logcat` | 仅支持 Android 设备（在 iOS 上调用会返回 `emulator_unsupported`） |
| 底层指令直通透传 | `orca emulator exec --command "<子命令>" --json` | iOS 直通 `serve-sim`（不带前缀）；Android 直通 `adb -s <serial> shell <命令>` |
| 停止流服务 / 彻底关机 | `orca emulator kill --json` / `orca emulator shutdown --json` | `kill` 仅释放 helper 流句柄并保持模拟器开机；`shutdown` 同时关闭模拟器电源 |

---

## 底层原理可视化：自动化分流决策模型

传统的桌面 `Computer Use` 方案往往是“抢鼠标霸屏模式”——一旦 Agent 开始干活，目标窗口就会强制弹到最前面，你的物理鼠标到处乱飞，人只能停下手头一切工作干瞪眼。Orca 将桌面与移动端 GUI 操控定位为**高精度的“最后一公里”兜底利器**：能走代码与协议解决的绝不碰 GUI；必须走 GUI 的，在后台通过无障碍树与实时画面流静默完成。

```mermaid
flowchart TD
    Start["任务需要跨应用操作或真实界面验收"] --> Q1{"能否通过 CLI、HTTP API、Git 或文件系统直接完成?"}
    Q1 -- "可以" --> FastPath["优先走 Shell、REST/GraphQL、SDK 或专用 CLI (最快、最确定)"]
    Q1 -- "不行" --> Q2{"目标是否为常规网页或本地前端开发服务?"}
    Q2 -- "是 (且无需复用外部浏览器专属登录态)" --> EmbeddedBrowser["走 Orca 内嵌浏览器 CLI (orca tab create -> orca snapshot -> orca click)"]
    Q2 -- "否" --> Q3{"目标是原生桌面应用，还是外部已登录浏览器?"}
    Q3 -- "是 (macOS / Linux / Windows 桌面窗口)" --> ComputerUse["走 orca computer (后台 delivery: background 不抢焦点 + 无障碍树 + 回读 verification)"]
    Q3 -- "否 (iOS 或 Android 原生移动应用)" --> MobileEmulator["走 orca emulator (挂载内嵌实时画面流 + 0..1 归一化触控与 ax / logcat 联调)"]
```

---

## 核心概念拆解

### 零打扰后台无感操控（`delivery: background`）

`orca computer` 最杀手级的设计在于**后台无感输入（Background Delivery）**。只要操作系统底层能力允许，Orca 会直接通过系统无障碍接口（Accessibility API / UI Automation / 窗口消息）驱动目标应用，既不把目标窗口拉到前台，也不挪动你的物理鼠标指针：

- 你可以在 Orca 编辑器里全神贯注敲代码、在终端查日志，与此同时 Agent 在后台操控 Finder、点检 Electron 测试包，或者读取你本机 Safari / Chrome / Edge 里已登录系统的页面状态。
- 每一次动作返回的 JSON 都会明确报告 `action.delivery`：
  - `"background"`：你的前台活动窗口、键盘焦点和物理鼠标完全未受打扰。
  - `"foreground"`：目标应用自行切换到了前台（例如部分 Windows WPF 控件或启动时强制自激活的 Electron 应用）。
- 启动未打开的桌面应用同样遵循零打扰原则：使用 `orca computer launch-app <app> --json` 会在 macOS 与 Windows 后台静默拉起进程，而不会像终端执行 `open -a` 或 `Start-Process` 那样瞬间抢走你的键盘输入焦点。
- 在 macOS 上，即便目标窗口处于最小化、隐藏（`Cmd+H`）、另一个全屏桌面（Space）甚至另一个台前调度（Stage Manager）分组中，`list-windows` 和 `get-app-state` 依然能照常读取状态，并后台执行 `click --element-index`、`set-value`、`type-text --element-index` 等语义级元素操作！

### 为什么绝不能擅自添加 `--restore-window`

正因为后台无感操控保护了开发者的心流，**`--restore-window` 在 Orca 中是一条严格的人机授权红线**：

- 一旦加上 `--restore-window`，Orca 就会把目标应用强制切到屏幕最前方，并临时接管你的屏幕视野、键盘焦点与物理鼠标指针。
- **核心铁律**：无论是编写自动化脚本还是引导 Agent 工作，**绝不能擅自添加 `--restore-window`**——不能为了“截一张没有遮挡的图”去加，不能为了观察后台窗口去加，**哪怕某条报错提示文案里提到了 `--restore-window`，也绝不能未经用户同意自动加上重试**。
- 当某个动作在后台受限并返回 `background_unavailable`（例如在 macOS 后台点击会弹出系统级悬浮菜单或 `Save…` 文件对话框的按钮、在 Windows/Linux 向非焦点窗口发送裸按键，或在 Electron 画布内拖拽）时，标准处理顺序是：
  1. **优先改用后台语义动作**：例如对原生下拉框或网页 `<select>` 直接执行 `set-value`；对输入框执行 `type-text --element-index <n>` 或 `set-value`；对支持扩展动作的控件执行 `perform-secondary-action`。
  2. **确需前台接管时先征求用户同意**：只有当所有语义动作均无法替代时，才停下来向用户清晰说明哪个具体动作需要前台焦点及原因，获得明确许可后再传入 `--restore-window`。

### 动作验证状态机（`verified` vs `unverified`）

在桌面 GUI 自动化领域，“系统底层接口调用没有报错”**绝不等于**“界面真的按预期发生了变化”。为此，`orca computer` 将底层调用结果与动作后的状态回读校验（Verification）做了严格解耦：

| 验证状态 (`verification`) | 真实含义 | 标准应对策略 |
| :--- | :--- | :--- |
| `verified` | 已回读目标控件值，确认变更真实生效。 | 从本次返回的最新快照中读取下一个元素索引继续推进。 |
| `unverified (suspected noop)` | 无障碍调用返回成功，但约 1 秒后窗口无障碍树与窗口列表毫无变化（常见于忽略后台 AX 点击的 Web/Electron 自定义组件）。 | **切勿**对同一个 `--element-index` 死循环重复点击。先确认副作用是否发生在剪贴板或其他应用；若本窗口应有变化，基于最新截图按 `像素坐标 / screenshot.scale` 换算窗口局部坐标后尝试一次 `click --x --y`。 |
| `unverified (text mismatch)` | 输入或粘贴后回读焦点控件，发现实际文本与预期不一致（可能被自动格式化、自动补全，或被终端/Canvas 编辑器消费后清空了输入框）。 | 切勿盲目再敲一遍以免重复输入；先检查最新截图或 `get-app-state` 确认真实内容。 |
| `unverified (focus not text field)` | 打字时焦点停留在列表、标签页或按钮上，而非可编辑文本框（例如在列表上打字可能触发了跳行选中）。 | 对比动作前后的状态变化，先点击目标输入框并在 `treeText` 末尾确认其拿到焦点，再执行输入。 |
| `unverified (accessibility action unasserted)` | 无障碍动作已发出，但该类动作没有直接的值回读断言。 | 配合 `orca computer wait` 或 `get-app-state` 验证后续界面状态。 |

在解析 `result.snapshot.treeText` 时还需牢记两条底层机制：
1. **元素索引是稀疏且短生命周期的**：为剔除冗余噪音节点，`treeText` 中的数字编号往往不连续，因此**绝不能根据 `elementCount` 去推算编号**；界面滚动、弹窗、重绘后编号也会立即过期。每次操作后，Orca 会在位置无歧义时通过 `treeDiff` 只返回 `~` 变更行与 `-` 移除区间，未列出的元素保持原编号；一旦结构大改则返回完整树。
2. **绝不把 `unverified` 的外部副作用当成已成功汇报**：涉及提交表单、发送消息或删除数据时，若返回 `unverified`，必须先核实界面真实反馈，如实告知结果是否已获证实。

### 内嵌移动端模拟器与归一化 `0..1` 坐标体系

做 iOS 或 Android 开发时，在代码编辑器、独立 Simulator 悬浮窗、Android Studio 和 `adb` 终端之间来回切屏极易打断思路。`orca emulator` 把双端移动设备直接嵌进了 Orca 工作区：

- **按 Worktree 隔离绑定活跃设备**：打开右侧模拟器面板或运行 `orca emulator attach "<设备>"` 后，Orca 会为当前 Worktree 绑定一个实时画面流会话。后续不带 `--device` 的指令（`tap`、`type`、`rotate`、`ax`）都会自动发往该 Worktree 的活跃设备；不同并行 Worktree 可以同时挂载不同机型互不干扰。
- **跨机型通用的 `0..1` 归一化坐标**：无论是 iOS 还是 Android，所有坐标一律采用**左上角 `(0, 0)` 到右下角 `(1, 1)` 的归一化比例值**，彻底摒弃物理像素坐标！不管测试机是小屏 iPhone SE、高分屏 iPhone 16 Pro Max 还是 1440p 的 Pixel AVD，`orca emulator tap 0.5 0.85` 永远精准点在同一比例位置。配合 `orca emulator ax --json` 返回的节点边框，计算任意控件中心点只需一行公式：

```text
tap_x = frame.x + (frame.width / 2)
tap_y = frame.y + (frame.height / 2)
```

- **宿主运行时架构边界**：模拟器指令在运行 Orca Runtime 的那台机器上执行。macOS 主机可同时驱动 Apple Simulator（依赖 Xcode Command Line Tools）和 Android 设备；Linux 与 Windows 主机（包括远端无头 `orca serve` 与 SSH 开发机）则通过 `adb` 驱动 Android Emulator（AVD）与 USB 调试真机。

---

## 递进式实战演练

### 实战 1：检查权限并在后台局部检索原生应用无障碍树

在操控任何桌面窗口前，先探测当前系统的底层支持度，并在完全不切焦点的状态下精准检索目标应用控件。

**第 1 步：检查平台能力与系统权限**

```bash
orca computer capabilities --json
orca computer permissions --json
```

如果在 macOS 上发现缺少“辅助功能”或“屏幕录制”权限，可按 ID 直接唤起对应的权限设置面板：

```bash
orca computer permissions --id accessibility --json
orca computer permissions --id screenshots --json
```

**第 2 步：发现运行中应用并用 `--query` 局部检索大窗口**

获取精确的 Bundle ID，查看目标应用的可见/最小化窗口列表，并用 `--query`（大小写不敏感）仅输出包含关键词的控件及其祖先路径：

```bash
orca computer list-apps --json
orca computer list-windows --app com.apple.finder --json
orca computer get-app-state --app com.apple.finder --query Downloads --max-elements 30 --json
```

**预期界面反馈**：Finder 全程留在后台，你的光标与当前窗口没有任何闪烁。`result.snapshot.treeText` 只打印包含 `Downloads` 的节点及其父级容器，且节点编号与全量树完全一致。如果某个深层容器达到单次快照上限并提示 `... N more not shown (snapshot limit)`，只需把该父容器的编号传给 `--element-index` 即可单独展开其完整子树：

```bash
orca computer get-app-state --app com.apple.finder --element-index 48 --no-screenshot --json
```

---

### 实战 2：不抢鼠标焦点，后台驱动外部应用填表与状态等待

假设你的外部桌面浏览器 Microsoft Edge（`com.microsoft.edgemac`）或 Safari（`com.apple.Safari`）已经登录了公司内部预发后台，现在你希望一边在 Orca 写代码，一边让脚本在后台打开指定配置页、安全填入测试字段并确认保存成功。

**第 1 步：后台读取浏览器地址栏索引**

```bash
orca computer get-app-state --app com.microsoft.edgemac --query "Address and search bar" --json
```

假设从返回的 `treeText` 中看到地址栏的元素编号为 `14`。

**第 2 步：后台写入 URL 跳转并用 `wait` 事件驱动等待（严禁 `sleep`）**

使用 `set-value` 直接修改地址栏内容，发送 `Return` 回车（macOS 下全程后台完成），随后用 `orca computer wait --text` 等待页面渲染出目标表单标题：

```bash
orca computer set-value \
  --app com.microsoft.edgemac \
  --element-index 14 \
  --value "http://localhost:3000/settings/profile" \
  --json

orca computer press-key --app com.microsoft.edgemac --key Return --json

orca computer wait \
  --app com.microsoft.edgemac \
  --text "Profile Settings" \
  --timeout 15000 \
  --json
```

**第 3 步：通过 `--value-stdin` 安全写入表单并校验后台投递状态**

涉及凭证或敏感测试文本时，通过标准输入管道配合 `--value-stdin` 传值，确保内容不会留在 Shell 历史记录中，点击保存后再次用 `wait` 捕捉成功提示：

```bash
# 重新读取新页面的最新控件索引
orca computer get-app-state --app com.microsoft.edgemac --query "Display Name" --json

# 假设输入框索引为 108，保存按钮索引为 115
printf '%s' "Orca Staging QA" | orca computer set-value \
  --app com.microsoft.edgemac \
  --element-index 108 \
  --value-stdin \
  --json

orca computer click --app com.microsoft.edgemac --element-index 115 --json
orca computer wait --app com.microsoft.edgemac --text "Saved" --timeout 10000 --json
```

**预期界面反馈**：每一步返回的 JSON 均显示 `"delivery": "background"` 与 `"verification": "verified"`（或 `wait` 匹配到的最新控件树）。从头到尾你的物理鼠标一像素都没动过，Edge 窗口也从未弹到你的编辑器前面。

---

### 实战 3：挂载 iOS Simulator 完成构建安装、触控输入与横竖屏验收

在开启了 **Settings → Mobile Emulator** 且装有 Xcode Command Line Tools 的 macOS 主机上，你可以将 `xcodebuild` / `simctl` 与 `orca emulator` 串联成完整的 iOS 自动化真画面验收闭环。

**第 1 步：查看本机模拟器列表并挂载到当前 Worktree**

```bash
orca emulator devices --json
orca emulator attach "iPhone 16 Pro" --json
```

（若 `"iPhone 16 Pro"` 当前处于关机状态，`attach` 会自动冷启动模拟器、拉起流式 helper 并将其设为当前 Worktree 的活跃设备；默认不会强行切走你的当前面板，仅在传入 `--focus` 时才主动聚焦到模拟器视图。）

**第 2 步：使用 `simctl` 安装并启动刚编译好的 `.app` 包**

```bash
xcrun simctl install booted ./build/Build/Products/Debug-iphonesimulator/AcmeApp.app
xcrun simctl launch booted com.acme.iosapp
```

**第 3 步：读取 `0..1` 无障碍树，执行点击、输入与横竖屏旋转测试**

```bash
# 获取归一化 0..1 节点树（最多 500 个节点）
orca emulator ax --json

# 点击邮箱输入框中心（例如归一化坐标 x=0.5, y=0.34）并输入测试账号
orca emulator tap 0.5 0.34 --json
orca emulator type "ios-review@example.com" --json

# 旋转为左横屏检查响应式布局，验收后再切回竖屏
orca emulator rotate landscape_left --json
orca emulator ax --json
orca emulator rotate portrait --json

# 验收完毕释放 helper 流句柄（模拟器本身保持开机，方便下次秒连）
orca emulator kill --device "iPhone 16 Pro" --json
```

---

### 实战 4：连接 Android Emulator 或 `adb` 真机执行手势、权限授予与日志联调

在 macOS、Linux 或 Windows 主机（包括远程 SSH 开发机）上，Android 后端基于 `adb` 与 SDK `emulator` 提供了开箱即用的 APK 安装、运行时权限控制与 `logcat` 抓取能力。

**第 1 步：挂载 AVD 模拟器或已开启 USB 调试的 Android 真机**

```bash
orca emulator devices --json
orca emulator attach emulator-5554 --json
```

*（小贴士：如果某个 AVD 处于 `shutdown` 状态，直接运行 `orca emulator attach Pixel_8_API_35 --json` 即可自动冷启动该 AVD 并完成挂载。）*

**第 2 步：覆盖安装测试 APK、授予运行时权限并拉起指定 Activity**

```bash
orca emulator install ./app/build/outputs/apk/debug/app-debug.apk --reinstall --json
orca emulator permissions grant com.acme.app android.permission.CAMERA --json
orca emulator launch com.acme.app --activity .MainActivity --json
```

**第 3 步：发送多点 `0..1` 滑动手势，并结合 `ax` 与 `logcat` 联合排障**

```bash
# 从屏幕中下部 (0.5, 0.80) 平滑上滑至 (0.5, 0.20)
orca emulator gesture '[{"type":"begin","x":0.5,"y":0.80},{"type":"move","x":0.5,"y":0.45},{"type":"end","x":0.5,"y":0.20}]' --json

# 导出 uiautomator 节点树与最近 120 行 logcat 日志排查渲染异常或崩溃堆栈
orca emulator ax --json
orca emulator logcat --lines 120 --json

# 结束联调后释放 helper
orca emulator kill --json
```

---

## 本章配套模板导览

本章目录下内置了 2 个跨平台安全的实战脚本，你可以直接运行或复制到自己的工程仓库中作为 GUI 与移动端冒烟基线：

| 模板文件 | 适用场景 | 一键复制命令 |
| :--- | :--- | :--- |
| [desktop-gui-verification.sh](./desktop-gui-verification.sh) | 后台零打扰桌面窗口巡检（串联 `capabilities` → `list-apps` → `list-windows` → `get-app-state --query`），绝不抢夺焦点。 | `cp zh/09-computer-use-and-emulators/desktop-gui-verification.sh ./scripts/` |
| [mobile-emulator-smoke.sh](./mobile-emulator-smoke.sh) | 跨 iOS/Android 模拟器自动化冒烟脚本（串联 `list` → `attach` → `ax` → `tap` → `type` → `rotate`，内置 `EXIT` 陷阱自动执行 `emulator kill`）。 | `cp zh/09-computer-use-and-emulators/mobile-emulator-smoke.sh ./scripts/` |

现在就可以在终端跑一次无感 Finder 后台巡检体验效果：

```bash
chmod +x ./zh/09-computer-use-and-emulators/desktop-gui-verification.sh
./zh/09-computer-use-and-emulators/desktop-gui-verification.sh com.apple.finder Downloads
```

---

## 最佳实践与避坑对照表

| ✅ 推荐做法 | ❌ 常见误区 |
| :--- | :--- |
| **一律使用 `orca computer wait`（`--text` / `--enabled` / `--window-title`）** 等待异步保存、弹窗或按钮激活，条件达成即刻返回。 | **严禁在命令之间塞 `sleep 5` 盲目轮询**——既拖慢执行节奏，又容易在界面加载稍慢时产生竞态失败。 |
| **坚守后台无感执行（`delivery: background`）**，确需前台接管时必须先向用户讲清原因并获得明确同意。 | **严禁擅自添加 `--restore-window`** 来绕过报错或截取无遮挡画面，这会直接抢走用户的屏幕和鼠标键盘。 |
| **网页表单遇到 `value_not_settable` 时按序处理**：先点击或用 `Tab` 将焦点移入目标框并在返回状态中确认焦点，再配合 `type-text` 或 `paste-text` 输入并回读校验。 | **切勿对不支持直接赋值的控件死循环重试 `set-value`**，也不要在焦点未确认时盲打（容易导致字符落入列表或触发页面快捷键，返回 `unverified (focus not text field)`）。 |
| **遵守最轻量化路由原则**：Shell/API/Git → Orca 内嵌浏览器（`orca snapshot`）→ 只有必须操控外部原生窗口或已登录桌面浏览器时才用 `orca computer`。 | **切勿用 `orca computer` 去操控 Orca 自己的内嵌浏览器**（内嵌网页应直接使用第 04 章介绍的 `orca tab` / `orca snapshot` / `orca click`）。 |
| **模拟器单击一律用 `orca emulator tap <x> <y>`（`0..1` 归一化坐标）**，并在测试结束后运行 `orca emulator kill` 释放流服务。 | **切勿传入物理像素坐标**（如 `tap 540 1200`），不要用两点 `gesture` 代替单击（WebSocket 开销易被识别为长按），也不要忘记 `kill` 导致 helper 一直占用设备。 |
| **使用截图坐标点击桌面窗口前先换算缩放倍率**（`action_x = pixel_x / screenshot.scale`），或抓取时传 `--screenshot-scale 1`。 | **切勿把 Retina 2x 截图上量出的原始像素坐标直接传给 `click --x --y`**，否则点击位置会偏移一倍。 |

---

## 故障排查

| 报错代码 / 现象 | 常见原因 | 解决方案 |
| :--- | :--- | :--- |
| `accessibility_error` | 系统未授予“辅助功能（无障碍）”权限，或目标应用控件在响应无障碍指令时返回异常。 | 运行 `orca computer capabilities --json` 与 `orca computer permissions --id accessibility --json` 完成授权。若是在执行点击等动作时报错，**重试前务必先跑一次 `get-app-state`**：该动作很可能已经生效，盲目重发第二次点击反而会把开关又关掉。 |
| `screenshot_failed` | 缺少系统“屏幕录制”权限，或目标窗口处于最小化、隐藏（`Cmd+H`）及其他 Stage Manager 舞台。 | 若仅靠无障碍树即可判断状态，加上 `--no-screenshot`；若确实需要截图且提示权限缺失，运行 `orca computer permissions --id screenshots --json` 授权。切勿为了截图擅自添加 `--restore-window`。 |
| `background_unavailable` | 当前动作无法在后台静默完成（如点击会弹出系统菜单/`Save…` 对话框的按钮、Windows/Linux 下无焦点发裸按键、或跨应用坐标拖拽），此时未发送任何输入。 | 优先替换为后台语义动作（下拉框/`<select>` 用 `set-value`，文本框用 `type-text --element-index`）。若操作必须依赖真实前台鼠标或键盘，先向用户说明情况并征得同意后再使用 `--restore-window`。 |
| `element_not_found` | 界面刷新、滚动或导航导致 `--element-index` 过期失效，或误用 `elementCount` 猜测了不存在的索引。 | 重新执行 `orca computer get-app-state --app <app> --json`，直接从最新返回的 `result.snapshot.treeText` 中读取有效编号。 |
| `app_not_found`（如传了 `--app Gmail`） | 把网页名称当成了桌面应用选择器，或应用显示名存在歧义。 | 运行 `orca computer list-apps --json`，改用承载该网页的桌面浏览器 Bundle ID（如 `com.google.Chrome` 或 `com.apple.Safari`）。 |
| `emulator_disabled` / `emulator_no_active` | Orca 设置中未开启 Mobile Emulator 开关，或当前 Worktree 尚未挂载任何活跃设备。 | 在 Orca Settings 中开启 **Mobile Emulator**，并在执行 `tap` / `type` / `ax` 前先运行 `orca emulator attach "<设备>" --json`（或打开模拟器侧边栏面板）。 |
| `emulator_input_blocked`（iOS） | macOS 后台运行的 Xcode **Device Hub** 拦截了发往 iOS Simulator 的触控与键盘事件。 | 退出 Xcode Device Hub（模拟器会随之关机），随后重新运行 `orca emulator attach "<设备>" --json` 拉起并挂载即可恢复。 |

---

## 课后自测与上下章导航

在 Orca 中运行内置交互式闯关命令，检验你对后台零打扰边界、动作回读验证状态机与 `0..1` 模拟器坐标体系的掌握程度：

```text
/lesson-quiz 09-computer-use-and-emulators
```

- **官方文档参考**：[https://orca.dev/docs](https://orca.dev/docs)
- **本机权威命令契约**：随时可在终端运行 `orca skills get orca-computer-use`、`orca skills get orca-emulator` 或 `orca skills get orca-emulator-android` 查阅与当前客户端版本匹配的完整指南。

---

[← 上一章：08. 远程运行、SSH 与手机端协同](../08-remote-ssh-and-mobile/README.md) | [下一章：10. 插件开发与 MCP 扩展 →](../10-plugins-and-extensions/README.md)
