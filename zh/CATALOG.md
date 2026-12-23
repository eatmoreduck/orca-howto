🌐 [English](../CATALOG.md) | **简体中文**

# 可复制配置、脚本与模板总目录（Catalog）

> **Orca How-To** 每一章均配套可直接复制到生产项目中的配置文件、自动化 Shell 脚本、Bot 灵魂/记忆 Markdown 模板或高阶 Prompt 剧本。以下中文版模板均提供完整中文注释与原生中文提示词。

---

## 1. 仓库内置交互式伴读 Skills（在 Orca 内直接调用）

| 伴读技能 | 文件路径 | 使用方式 |
| :--- | :--- | :--- |
| **水平定级自测** | [`../.agents/skills/self-assessment/SKILL.md`](../.agents/skills/self-assessment/SKILL.md) | 在 Orca 中打开本仓库，输入 `/self-assessment` 自动按中文互动并定制学习路径。 |
| **章节通关测验** | [`../.agents/skills/lesson-quiz/SKILL.md`](../.agents/skills/lesson-quiz/SKILL.md) | 学完任意章节后输入 `/lesson-quiz 02-parallel-worktrees`（或章节编号）进行实战闯关。 |

---

## 2. 分章节可复制实战资产索引

### 01 — 快速上手与核心心智模型
- [`01-quickstart-and-mental-model/first-session-prompts.md`](01-quickstart-and-mental-model/first-session-prompts.md) — 首日上手高信噪比 Prompt 卡片：架构速览、安全小步重构、测试补全。
- [`01-quickstart-and-mental-model/multi-account-switch.sh`](01-quickstart-and-mental-model/multi-account-switch.sh) — 查询本机托管的 BYO 账号列表并一键热切换活跃 Claude / Codex 账号。

### 02 — 并行 Worktree 与隔离开发
- [`02-parallel-worktrees/orca.yaml`](02-parallel-worktrees/orca.yaml) — 开箱即用的项目级 Worktree 初始化钩子配置（`.env` 软链与依赖极速安装）。
- [`02-parallel-worktrees/race-three-agents.sh`](02-parallel-worktrees/race-three-agents.sh) — 一键拉起 3 个隔离 Worktree 让不同 Agent 并行赛马解题的实战脚本。
- [`02-parallel-worktrees/cleanup-checklist.md`](02-parallel-worktrees/cleanup-checklist.md) — Worktree 命名规范与 `orca workspace cleanup` 自动化磁盘回收配置清单。

### 03 — AI Diff 行级批注评审与 Git/PR 闭环
- [`03-review-diff-and-git/diff-review-prompts.md`](03-review-diff-and-git/diff-review-prompts.md) — 高效行级 Diff 批注打回句式与提交 PR 前的安全/边界条件自审卡片。
- [`03-review-diff-and-git/fix-failing-ci-workflow.md`](03-review-diff-and-git/fix-failing-ci-workflow.md) — 绑定工单引用（`orca reference`）并将失败 CI 与评审意见闭环打回修复的标准 SOP。

### 04 — 内置浏览器与 Design Mode
- [`04-browser-and-design-mode/design-mode-ui-prompts.md`](04-browser-and-design-mode/design-mode-ui-prompts.md) — 配合 Design Mode 点选网页元素的像素级 UI 修复、暗黑模式适配与无障碍优化 Prompt。
- [`04-browser-and-design-mode/smoke-test-browser.sh`](04-browser-and-design-mode/smoke-test-browser.sh) — 基于 `orca tab`、`snapshot`、`set media` 与 `screenshot` 的前端本地服务自动化冒烟脚本。

### 05 — Orca CLI 脚本化与内置 Skills
- [`05-orca-cli-and-skills/resolve-orca-cli.sh`](05-orca-cli-and-skills/resolve-orca-cli.sh) — 跨平台安全解析 `$ORCA_CLI_COMMAND`、`orca` 与 Linux `orca-ide` 及状态重试的可复用函数库。
- [`05-orca-cli-and-skills/custom-team-skill-template.md`](05-orca-cli-and-skills/custom-team-skill-template.md) — 标准 `SKILL.md` 编写骨架，方便封装团队内部工作流并通过 `orca skills share` 一键共享。

### 06 — 多智能体编排（Orchestration）
- [`06-multi-agent-orchestration/coordinator-playbook.md`](06-multi-agent-orchestration/coordinator-playbook.md) — 可直接发给主 Agent 的指挥官拆解剧本（并行子任务派发 + 跨模型对抗性代码审查）。
- [`06-multi-agent-orchestration/fanout-review-dag.sh`](06-multi-agent-orchestration/fanout-review-dag.sh) — 基于 `orca orchestration` 创建 Run、Task、监督 Worker 与 Decision Gate 的完整编排脚本。

### 07 — Orca Bots 与定时自动化
- [`07-orca-bots-and-automations/SOUL.md`](07-orca-bots-and-automations/SOUL.md) — 生产级值班研发 Bot 灵魂模板：职责边界、提 PR 规范、挂起求助阈值与防注入安全守则。
- [`07-orca-bots-and-automations/MEMORY.md`](07-orca-bots-and-automations/MEMORY.md) — 结构化纯 Markdown 长期记忆模板：核心模块索引、负责人映射与高频排障手册。
- [`07-orca-bots-and-automations/daily-triage-automation.sh`](07-orca-bots-and-automations/daily-triage-automation.sh) — 使用 `orca automations` 创建并测试工作日晨间自动巡检任务的脚本。

### 08 — 远程运行、SSH 与手机端协同
- [`08-remote-ssh-and-mobile/orca-serve-headless.sh`](08-remote-ssh-and-mobile/orca-serve-headless.sh) — 常驻服务器 `orca serve` 无头守护启动脚本（默认拒绝公网裸露并开启移动端加密配对）。
- [`08-remote-ssh-and-mobile/per-workspace-orca.yaml`](08-remote-ssh-and-mobile/per-workspace-orca.yaml) — 支持 `orca vm recipe doctor` 校验的 `environmentRecipes` 按工作区云端沙箱配置模板。

### 09 — 后台 Computer Use 桌面操控与模拟器
- [`09-computer-use-and-emulators/desktop-gui-verification.sh`](09-computer-use-and-emulators/desktop-gui-verification.sh) — 使用 `orca computer` 在后台不抢鼠标焦点巡检本地桌面应用窗口的示例脚本。
- [`09-computer-use-and-emulators/mobile-emulator-smoke.sh`](09-computer-use-and-emulators/mobile-emulator-smoke.sh) — 实时挂载 iOS Simulator / Android Emulator 执行点按、输入与横竖屏旋转验收的脚本。

### 10 — 插件开发与 MCP 深度扩展
- [`10-plugins-and-extensions/orca-plugin.json`](10-plugins-and-extensions/orca-plugin.json) — 声明侧边栏面板、命令面板快捷键与后台 Worker 的标准插件清单模板。
- [`10-plugins-and-extensions/plugin-dev-loop.sh`](10-plugins-and-extensions/plugin-dev-loop.sh) — 集清单校验、面板渲染自检与热重载监听于一体的插件开发脚本。

---

[← 返回指南首页](README.md) | [查看一页命令速查表 →](QUICK_REFERENCE.md)
