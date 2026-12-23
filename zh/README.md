🌐 [English](../README.md) | **简体中文**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../assets/logo/orca-howto-logo-dark.svg">
  <img alt="Orca How-To" src="../assets/logo/orca-howto-logo.svg" width="640">
</picture>

# Orca How-To 实战操作手册

> **面向零基础到高阶开发者的 [Orca (`stablyai/orca`)](https://github.com/stablyai/orca) 视觉化、示例驱动实战指南** —— 从第一个 15 分钟并行 Worktree，一路进阶至多智能体编排、7×24 小时纯 Markdown 记忆 Bot、Design Mode 网页点选投喂、后台无感 Computer Use 与插件开发。

[![在线阅读电子书](https://img.shields.io/badge/%F0%9F%93%96%20%E5%9C%A8%E7%BA%BF%E7%94%B5%E5%AD%90%E4%B9%A6-orca.eatmoreduck.com-0F172A?style=flat-square)](https://orca.eatmoreduck.com/zh/)
[![Orca 版本验证](https://img.shields.io/badge/Orca-v1.4.320%2B-0284C7?style=flat-square)](https://github.com/stablyai/orca)
[![渐进章节](https://img.shields.io/badge/%E7%AB%A0%E8%8A%82-10%20%E5%A4%A7%E6%B8%90%E8%BF%9B%E6%A8%A1%E5%9D%97-0EA5E9?style=flat-square)](LEARNING-ROADMAP.md)
[![中英双语](https://img.shields.io/badge/%E8%AF%AD%E8%A8%80-English%20%7C%20%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87-10B981?style=flat-square)](../README.md)
[![MIT 许可证](https://img.shields.io/badge/License-MIT-334155?style=flat-square)](../LICENSE)
[![赞赏支持](https://img.shields.io/badge/%E2%98%95%20%E6%94%AF%E6%8C%81%E4%BD%9C%E8%80%85-%E8%AF%B7%E5%96%9D%E6%9D%AF%E5%92%96%E5%95%A1-F59E0B?style=flat-square)](https://www.creem.io/payment/prod_3Nlt8uO0YHeX69zuQ8kxJo)

---

## 为什么写这本指南？

[Orca](https://orca.dev) 是开源的多智能体 IDE 与 Bot 运行时：不绑定昂贵的中间商 API，直接接入**你自己已有的 CLI 订阅**（Claude Code、Codex、Antigravity、OpenCode、Grok、Gemini 等），横跨本地桌面、SSH 远程开发机、云端按需沙箱与手机 Companion App。

但绝大多数刚装上 Orca 的开发者只用到了它 10% 的功力——仅仅把它当成一个普通终端外壳，错过了它作为**多智能体特种部队指挥中心**的真正威力。

| 对比维度 | 自己零散摸索 | 官方功能参考文档 | **Orca How-To（本实战书）** |
| :--- | :--- | :--- | :--- |
| **内容组织** | 碎片化推文与口口相传 | 按孤立功能模块平铺查询 | **像书一样循序渐进的 10 章通关路线（`01` → `10`）** |
| **上手速度** | 踩坑数天才能理清概念 | 需自行拼凑完整工作流 | **15 分钟跑通第一个隔离并行实战闭环** |
| **底层心智模型** | 无 | 以文字参数说明为主 | **每章标配 Mermaid 原理架构图，知其然更知其所以然** |
| **开箱即用资产** | 从零手写配置 | 零散代码片段 | **复制即用的 `orca.yaml`、`SOUL.md`、CLI 脚本与插件清单** |
| **交互式伴读体验** | 无 | 无 | **内置 `/self-assessment` 定级自测与 `/lesson-quiz` 章节闯关** |
| **阅读与运行形态** | 零散网页标签 | 仅在线文档 | **GitHub 原生阅读 + 独立静态电子书网站 + 离线 EPUB 电子书** |

**[开启完整学习路线图 →](LEARNING-ROADMAP.md)** · **[一页命令速查表 →](QUICK_REFERENCE.md)** · **[可复制模板总目录 →](CATALOG.md)**

---

## 四种阅读与实操方式

1. **像看书一样按序通读（GitHub / 在线电子书站）**：按 `01-` 到 `10-` 编号顺序通关。每章严格包含速查表、Mermaid 架构图、概念拆解、递进实战演练与高频排障指南。
2. **直接克隆进 Orca 边学边练（Interactive Playground）**：把本仓库导入 Orca（`orca repo add .`），直接在对话框输入 `/self-assessment` 测出你的起点，一键复制各章模板到真实项目，学完一章运行 `/lesson-quiz 02` 检验掌握度。
3. **编译为独立双语静态电子书网站**：执行 `uv run scripts/build_website.py`，零运行时外部 CDN 依赖生成 `site/` 双语静态站（自带同章节 `EN / 中文` 一键切换、暗黑模式、全文搜索与客户端 Mermaid 渲染）。
4. **导出为离线 EPUB 电子书**：执行 `uv run scripts/build_epub.py --lang zh`，一键打包生成适配 Apple Books、Kindle 与平板阅读器的离线电子书。

---

## Orca 全景心智模型

```mermaid
flowchart TB
    Dev["开发者 (桌面端 IDE · Slack/Linear · 手机端 App)"]
    Runtime["Orca 运行时 (本地桌面 · 'orca serve' 无头服务 · SSH · 云端沙箱 Recipes)"]
    Subs["自带智能体订阅 BYO (Claude Code · Codex · Antigravity · OpenCode · 任意 CLI)"]

    subgraph Workspaces["并行隔离执行层"]
        WT1["Worktree A: 功能开发 (Chat UI <-> WebGL 终端无损互切)"]
        WT2["Worktree B: 跨模型独立审查 (Orchestration 监督 Worker)"]
        WT3["Bot 工作区: 7x24 值班响应 ('SOUL.md' + 'MEMORY.md')"]
    end

    subgraph Surfaces["交互评审与自动化触面"]
        Diff["AI Diff 行级批注打回 & Commit/PR/CI 闭环"]
        Browser["内嵌 Chromium + Design Mode 点选元素直喂"]
        CU["后台无感 Computer Use & iOS/Android 模拟器联调"]
    end

    Dev --> Runtime
    Subs --> Runtime
    Runtime --> Workspaces
    Workspaces --> Surfaces
```

---

## 不确定从哪一章开始？

按你当前的使用习惯直接切入，或在 Orca 中运行 `/self-assessment` 获取定制路线：

| 当前阶段 | 你目前已经会... | 推荐起点 | 阶段预计耗时 |
| :--- | :--- | :--- | :--- |
| **零基础入门** | 在普通终端里单开 Claude Code 或 Codex 聊天 | **[01. 快速上手与核心心智模型](01-quickstart-and-mental-model/README.md)** | ~2 小时（第 01–03 章） |
| **日常使用者** | 会在 Orca 里建基础对话和简单 Worktree | **[04. 内置浏览器与 Design Mode](04-browser-and-design-mode/README.md)** | ~3.5 小时（第 04–06 章） |
| **高阶 / 团队玩家** | 想脚本化驱动多 Agent 协作、常驻 Bot 与远程算力 | **[07. Orca Bots 与定时自动化](07-orca-bots-and-automations/README.md)** | ~4.5 小时（第 07–10 章） |

### 十大渐进式章节全景导航

| 顺序 | 章节模块 | 难度 | 预计耗时 | 本章配套可复制实战模板 |
| :---: | :--- | :---: | :---: | :--- |
| **01** | **[快速上手与核心心智模型](01-quickstart-and-mental-model/README.md)** | 入门 | 30 分钟 | 首秀高价值 Prompt 卡片、BYO 多账号热切换脚本 |
| **02** | **[并行 Worktree 与隔离开发](02-parallel-worktrees/README.md)** | 入门+ | 45 分钟 | 生产级 `orca.yaml`、3 Agent 赛马对比脚本、清理核查单 |
| **03** | **[AI Diff 行级批注评审与 Git/PR 闭环](03-review-diff-and-git/README.md)** | 入门+ | 45 分钟 | 行级 Diff 批注句式模板、失败 CI 自动修复 SOP |
| **04** | **[内置浏览器与 Design Mode](04-browser-and-design-mode/README.md)** | 进阶 | 45 分钟 | Design Mode 前端像素精修 Prompt、浏览器自动冒烟脚本 |
| **05** | **[Orca CLI 脚本化与内置 Skills](05-orca-cli-and-skills/README.md)** | 进阶 | 1 小时 | 跨平台 CLI 安全解析器、团队自定义 `SKILL.md` 模板 |
| **06** | **[多智能体编排（Orchestration）](06-multi-agent-orchestration/README.md)** | 进阶+ | 1.5 小时 | 指挥官任务拆解剧本、Task DAG 与跨模型交叉评审脚本 |
| **07** | **[Orca Bots 与定时自动化](07-orca-bots-and-automations/README.md)** | 进阶+ | 1.5 小时 | 值班研发 Bot `SOUL.md`、`MEMORY.md`、早 9 点巡检脚本 |
| **08** | **[远程运行、SSH 与手机端协同](08-remote-ssh-and-mobile/README.md)** | 进阶+ | 1 小时 | `orca serve` 无头守护脚本、云端按需沙箱 `orca.yaml` |
| **09** | **[后台 Computer Use 桌面操控与模拟器](09-computer-use-and-emulators/README.md)** | 高阶 | 1 小时 | 后台无感桌面 GUI 巡检脚本、iOS/Android 模拟器冒烟脚本 |
| **10** | **[插件开发与 MCP 深度扩展](10-plugins-and-extensions/README.md)** | 高阶 | 1.5 小时 | `orca-plugin.json` 清单模板、本地热重载调试脚本 |

---

## 15 分钟快速上手

> [!IMPORTANT]
> **跨平台 CLI 必读避坑提示**：
> - **macOS (Homebrew)**：安装时必须使用完整 tap 名称 `brew install --cask stablyai/orca/orca`（切勿运行裸 `brew install orca`，那是一个无关的图表旧包）。
> - **Linux 外部终端**：在非 Orca 托管的外部终端中，必须运行 **`orca-ide`**，严禁直接运行裸 `orca`（Linux 下 `/usr/bin/orca` 默认是 GNOME 屏幕阅读器，会直接开始语音播报）。在 Orca 内部终端或 Agent 会话中优先使用 `"${ORCA_CLI_COMMAND:-orca}"`。

```bash
# 1. 安装 Orca（以 macOS Homebrew 为例，Windows/Linux 可前往 https://orca.dev/download 下载）
brew install --cask stablyai/orca/orca

# 2. 克隆本实战手册并导入 Orca
git clone https://github.com/eatmoreduck/orca-howto.git
cd orca-howto
"${ORCA_CLI_COMMAND:-orca}" repo add . --json

# 3. 将现成的 Worktree 初始化配置模板复制到你自己的项目中
cp zh/02-parallel-worktrees/orca.yaml /path/to/your-project/orca.yaml

# 4. 一键为你的项目拉起隔离 Worktree 并派发智能体开始干活
"${ORCA_CLI_COMMAND:-orca}" worktree create \
  --name spike-refactor \
  --repo /path/to/your-project \
  --agent claude \
  --prompt "快速梳理当前仓库核心架构，并给出 3 个低风险高价值的测试改进建议。" \
  --json
```

---

## 本地编译电子书静态站与离线 EPUB

本仓库采用零语法侵入的 Python `uv` 单源双语构建管线：

```bash
# 一键编译双语静态电子书网站至 site/（英文位于 /，中文位于 /zh/，内置一键同章互切）
uv run scripts/build_website.py --output site

# 本地启动预览（访问 http://localhost:8000/zh/ ）
python3 -m http.server -d site 8000

# 编译离线 EPUB 电子书（中文版与英文版）
uv run scripts/build_epub.py --lang zh --output orca-howto-guide.zh.epub
uv run scripts/build_epub.py --lang en --output orca-howto-guide.epub

# 运行双语对称性、链接可达性与 Mermaid 图表质量门禁
uv run pytest scripts/tests/ -v
```

---

## 支持与赞赏

**Orca How-To** 完全开源免费，并紧跟 Orca 官方高频迭代持续更新。如果这本手册帮你省下了几小时摸索时间，或让你的多智能体工程效率翻倍，欢迎请作者喝杯咖啡支持后续章节与电子书更新：

- **[☕ 请作者喝杯咖啡 / 成为支持者（支持全球信用卡 · Apple Pay · Google Pay）](https://www.creem.io/payment/prod_3Nlt8uO0YHeX69zuQ8kxJo)**

---

## 参与贡献与开源协议

非常欢迎提交错别字修正、实战 `orca.yaml` 配方与 Bot 模板 PR！提交前请阅读 [中文写作与排版规范](STYLE_GUIDE.md)，确保根目录英文版与 `zh/` 中文版保持 1:1 同步。

本项目采用 [MIT 许可证](../LICENSE) 自由开源。

---

**已验证 Orca 版本**：`v1.4.320` · **Orca 官方文档**：[https://orca.dev/docs](https://orca.dev/docs) · **Orca 源码仓库**：[stablyai/orca](https://github.com/stablyai/orca)
