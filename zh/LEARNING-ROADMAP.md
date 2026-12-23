🌐 [English](../LEARNING-ROADMAP.md) | **简体中文**

# 学习路线图（Learning Roadmap）

> **约 10 小时从首次安装进阶为多智能体特种部队指挥官** —— 拆解为三大实战里程碑，每步都有可验证的交付产出。

---

## 课程依赖与进阶拓扑图

```mermaid
flowchart LR
    subgraph P1["里程碑 1：核心基石 (~2 小时)"]
        M01["01. 快速上手与心智模型 (30m)"]
        M02["02. 并行 Worktree (45m)"]
        M03["03. AI Diff 评审与 Git (45m)"]
        M01 --> M02 --> M03
    end

    subgraph P2["里程碑 2：脚本化与军团编排 (~3.25 小时)"]
        M04["04. 浏览器与 Design Mode (45m)"]
        M05["05. Orca CLI 与内置 Skills (1h)"]
        M06["06. 多智能体编排 (1.5h)"]
        M03 --> M04
        M03 --> M05 --> M06
    end

    subgraph P3["里程碑 3：常驻 Bot、远程算力与深度扩展 (~5 小时)"]
        M07["07. Orca Bots 与定时自动化 (1.5h)"]
        M08["08. 远程、SSH 与手机协同 (1h)"]
        M09["09. Computer Use 与模拟器 (1h)"]
        M10["10. 插件开发与 MCP 扩展 (1.5h)"]
        M06 --> M07 --> M08
        M05 --> M09
        M05 --> M10
    end
```

---

## 2 分钟水平自测（定位你的起点）

如果你已在 Orca 中打开本仓库，直接在对话框输入 `/self-assessment` 即可进入交互式定级问答；或者勾选下列你已经熟练掌握的技能：

- [ ] 我已安装 Orca，接入了自己的 Claude / Codex 订阅账号，并能在 Chat UI 与 WebGL 分屏终端间自由切换。*（可跳过第 01 章）*
- [ ] 我习惯为每个任务创建隔离 Git Worktree 并配置 `orca.yaml`，不再让多个任务在同一个分支排队抢文件。*（可跳过第 02 章）*
- [ ] 我会在 AI 生成的 Diff 具体行上写批注打回返工，并能把失败的 CI 检查一键发回 Agent 修复。*（可跳过第 03 章）*
- [ ] 我会使用内嵌浏览器多 Profile 隔离登录态，并用 **Design Mode** 点选网页元素直喂 Agent。*（可跳过第 04 章）*
- [ ] 我能在脚本中规范解析 `"${ORCA_CLI_COMMAND:-orca}"` 并通过 `orca skills get` 读取版本对齐的官方指南。*（可跳过第 05 章）*
- [ ] 我能使用 `orca orchestration` 派发监督型 Worker、构建跨模型代码评审流水线并设置决策门禁。*（可跳过第 06 章）*

---

## 里程碑 1：核心基石（约 2 小时）

**阶段目标**：告别“单终端盯一个 Agent 干等”的手工作坊模式，建立隔离并行开发与高质量代码行级把关的日常习惯。

| 章节 | 预计耗时 | 学完你将亲手落地的成果 |
| :--- | :---: | :--- |
| **[01. 快速上手与核心心智模型](01-quickstart-and-mental-model/README.md)** | 30 分钟 | 接入自带 BYO 订阅、配置多账号免重登热切换，打通 Chat UI 与终端无损接力。 |
| **[02. 并行 Worktree 与隔离开发](02-parallel-worktrees/README.md)** | 45 分钟 | 为项目编写 `orca.yaml`，用 3 个隔离 Worktree 跑多模型赛马对比，并配好自动磁盘清理规则。 |
| **[03. AI Diff 行级批注评审与 Git/PR 闭环](03-review-diff-and-git/README.md)** | 45 分钟 | 用行级 Diff 批注精准指挥返工，一键起草 PR，将失败 CI 日志发回 Agent 完成全绿合并。 |

**阶段通关自测**：在 Orca 中运行 `/lesson-quiz 03-review-diff-and-git`。

---

## 里程碑 2：脚本化与多智能体军团编排（约 3.25 小时）

**阶段目标**：打通前端视觉上下文直喂、CLI 自动化编排，学会一人统筹多模型 Worker 协同攻坚。

| 章节 | 预计耗时 | 学完你将亲手落地的成果 |
| :--- | :---: | :--- |
| **[04. 内置浏览器与 Design Mode](04-browser-and-design-mode/README.md)** | 45 分钟 | 用 Design Mode 点选 DOM 实现像素级 UI 精修，配合 Session Profile 编写自动化前端冒烟脚本。 |
| **[05. Orca CLI 脚本化与内置 Skills](05-orca-cli-and-skills/README.md)** | 1 小时 | 用 CLI 自动化控制终端与 Agent 会话交接、全文搜索历史对话，封装并分享团队专属 Skill。 |
| **[06. 多智能体编排（Orchestration）](06-multi-agent-orchestration/README.md)** | 1.5 小时 | 构建 Coordinator-Worker 任务 DAG，实现“Claude 写代码 + Codex 独立审计”与高危动作门禁拦截。 |

**阶段通关自测**：在 Orca 中运行 `/lesson-quiz 06-multi-agent-orchestration`。

---

## 里程碑 3：常驻 Bot、远程算力与深度定制（约 5 小时）

**阶段目标**：让智能体在合上笔记本后依然 7×24 小时运转，突破纯代码边界操控原生桌面与模拟器，并深度扩展 Orca。

| 章节 | 预计耗时 | 学完你将亲手落地的成果 |
| :--- | :---: | :--- |
| **[07. Orca Bots 与定时自动化](07-orca-bots-and-automations/README.md)** | 1.5 小时 | 用纯 Markdown 编写 `SOUL.md` 与 `MEMORY.md`，接入 Slack/Linear/Google 连接器与工作日定时巡检。 |
| **[08. 远程运行、SSH 与手机端协同](08-remote-ssh-and-mobile/README.md)** | 1 小时 | 部署无头 `orca serve`、连接远程 SSH 或按需云沙箱，配对手机 App 随时随地审批放行。 |
| **[09. 后台 Computer Use 桌面操控与模拟器](09-computer-use-and-emulators/README.md)** | 1 小时 | 不抢鼠标焦点在后台操控原生桌面软件（`orca computer`），实时挂载联调 iOS 与 Android 模拟器。 |
| **[10. 插件开发与 MCP 深度扩展](10-plugins-and-extensions/README.md)** | 1.5 小时 | 管理主机 MCP 服务，从零脚手架开发、热重载调试、截图校验并发布自定义 Orca 插件。 |

**毕业通关自测**：在 Orca 中运行 `/lesson-quiz 10-plugins-and-extensions`。

---

[← 返回指南首页](README.md) | [开始第 01 章：快速上手与核心心智模型 →](01-quickstart-and-mental-model/README.md)
