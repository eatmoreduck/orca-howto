# AGENTS.md — Orca How-To 实战指南协作规范

> **项目定位**：面向零基础到高阶开发者的 **Orca ([stablyai/orca](https://github.com/stablyai/orca)) 视觉化、示例驱动实战操作手册**。
> **设计对标**：参考 [luongnv89/claude-howto](https://github.com/luongnv89/claude-howto) 的渐进式书本架构、开箱即用配置模板（Copy-Paste Templates）、交互式自测体验与“单一 Markdown 事实源 → 静态电子书网站 / EPUB”构建体系。

---

## 一、核心理念与四种“运行/阅读”方式

本仓库不是生硬罗列参数的 API 字典，而是一本**能让从未接触过 Orca 的开发者在 15 分钟内跑通核心工作流、在数小时内进阶为多智能体指挥官的实战书（Playbook）**。

所有教程以仓库内的 `.md` 文件与配套模板作为**唯一事实源（Single Source of Truth）**，支持以下 4 种消费与运行方式：

1. **像书一样按序通读（GitHub / 本地 Markdown）**：通过 `01-` 到 `10-` 的编号目录由浅入深学习，配合 `LEARNING-ROADMAP.md` 规划学习进度。
2. **在 Orca 中克隆即实操（Interactive Repo-as-a-Playground）**：读者将本仓库直接导入 Orca，既能一键复制各章节下的 `orca.yaml`、Bot 记忆模板（`SOUL.md` / `MEMORY.md`）、CLI 脚本与插件脚手架，也能通过仓库内置的伴读 Skills（如 `/self-assessment` 定级自测、`/lesson-quiz` 章节闯关）边学边练。
3. **编译为独立静态电子书网站（部署至个人网站）**：通过构建脚本将全部章节渲染为带左侧目录树、右侧本页 TOC、上一章/下一章翻页、暗黑模式切换、全文搜索及客户端 Mermaid 图表渲染的纯静态站点（输出至 `site/`），支持自定义 `--base-url` 无缝挂载到个人网站域名或子路径。
4. **编译为离线 EPUB 电子书**：一键打包封面、目录与矢量 SVG 架构图，生成 `orca-howto-guide.epub`，适配 Apple Books、Kindle 与移动端阅读器。

---

## 二、AI 智能体双模协作协议

当你在本仓库中工作时，请先判断当前用户的意图属于**学习者**还是**作者/维护者**：

### 2.1 学习者伴读模式（Learner Mode）
当读者克隆本仓库用于学习 Orca（例如提问“怎么用并行 Worktree”、“考考我第 3 章”、“帮我按模板配置一个 Bot”）时：
- 扮演**耐心的 Orca 实战导师**，结合对应章节的图文与模板引导读者在自己的项目或沙箱目录中动手实验。
- **禁止**擅自修改本仓库的教程正文、构建脚本或配置 Git Hooks，除非用户明确要求编辑本仓库。
- 引导读者在本地创建 `.gitignore` 忽略的 `AGENTS.local.md` 或独立实验 Worktree 来存放个人练习数据。

### 2.2 作者与维护者模式（Author & Maintainer Mode）
当作者要求规划目录、撰写/润色章节、开发网站构建器、补充示例模板或提交代码时，**必须严格执行本文档以下全部架构与质量规范**。

---

## 三、仓库目录架构蓝图（中英双语 1:1 镜像）

> **铁律 1（学习顺序）**：模块文件夹的数字前缀 `01-` ~ `10-` 代表**渐进式学习顺序**（从入门到高阶），绝非按字母排序，不得随意打乱重排。
> **铁律 2（双语同步）**：采用对齐 `claude-howto` 与 `stablyai/orca` 的 **`根目录 (English)` + `zh/ (简体中文)` 1:1 镜像架构**。根目录面向全球开发者传播（最大化 GitHub Star 与官方推荐潜力），`zh/` 提供完整中文母语体验；任何章节新增或实质性修改**必须在同一批次同步更新中英双语版本**。

```text
orca-howto/
├── AGENTS.md                      # AI 智能体核心协作规范（本文件）
├── README.md                      # [EN] 指南总门户（顶部含 English | 简体中文 醒目切换栏）
├── LEARNING-ROADMAP.md            # [EN] 分阶段学习路线图（入门 / 进阶 / 高阶 + 预计耗时）
├── QUICK_REFERENCE.md             # [EN] Orca 快捷键、UI 入口与 orca CLI 一页速查表
├── CATALOG.md                     # [EN] 全仓库可复制模板、脚本与配置资产索引
├── STYLE_GUIDE.md                 # [EN] 章节排版、Mermaid 图表与文案风格细则
│
├── 01-quickstart-and-mental-model/ # [EN | 入门 | 30m] 安装、BYO 订阅账号管理、Chat vs WebGL 分屏终端、15 分钟首秀
├── 02-parallel-worktrees/          # [EN | 入门+ | 45m] 并行 Git Worktree 隔离开发、多 Agent 赛马对比、orca.yaml 与自动清理
├── 03-review-diff-and-git/         # [EN | 入门+ | 45m] 文件/图片拖拽投喂、AI Diff 行级批注打回、Commit/PR 与失败 CI 闭环
├── 04-browser-and-design-mode/     # [EN | 进阶 | 45m] 内嵌 Chromium、Session Profile 隔离、Design Mode 点选元素投喂与浏览器自动化
├── 05-orca-cli-and-skills/         # [EN | 进阶 | 1h]  orca CLI 核心控制流（worktree/terminal/agent）与官方内置 Skills 实战
├── 06-multi-agent-orchestration/   # [EN | 进阶+ | 1.5h] Coordinator-Worker 多智能体编排、Task DAG、跨模型协作与 Decision Gates
├── 07-orca-bots-and-automations/   # [EN | 进阶+ | 1.5h] Orca Bots（SOUL.md/MEMORY.md）、Slack/Linear/GitHub/飞书连接器与定时触发器
├── 08-remote-ssh-and-mobile/       # [EN | 进阶+ | 1h]  orca serve 无头运行时、SSH 远程主机、按工作区云端沙箱（Recipes）与手机 App 协同
├── 09-computer-use-and-emulators/  # [EN | 高阶 | 1h]  后台无感操控桌面应用（orca computer）与 iOS/Android 模拟器实时联调
├── 10-plugins-and-extensions/      # [EN | 高阶 | 1.5h] MCP 管理、orca-plugin.json 插件开发（主题/侧边栏面板/Worker 事件钩子）与发布
│
├── zh/                            # [ZH] 简体中文 1:1 完整镜像目录
│   ├── README.md                  # [ZH] 中文总门户（顶部含 English | 简体中文 切换栏）
│   ├── LEARNING-ROADMAP.md        # [ZH] 中文学习路线图
│   ├── QUICK_REFERENCE.md         # [ZH] 中文一页速查表
│   ├── CATALOG.md                 # [ZH] 中文可复制模板索引
│   ├── STYLE_GUIDE.md             # [ZH] 中文写作与排版规范
│   └── 01-quickstart-and-mental-model/ ... 10-plugins-and-extensions/
│                                  # [ZH] 与根目录完全对称的 10 大中文章节及中文注释/Prompt 模板
│
├── .agents/skills/                # 配套交互式学习 Skills（自动按用户提问语言切换中/英互动）
│   ├── self-assessment/           # 水平自测与个性化学习路径推荐
│   └── lesson-quiz/               # 各章节通关问答测验
│
├── assets/                        # 公共品牌 Logo、界面截图、动图与配图（根目录与 zh/ 共享引用，避免体积翻倍）
├── scripts/                       # Python uv 构建与质量校验工具链（非教程本体）
│   ├── pyproject.toml             # uv / pytest / ruff / mypy 依赖与配置
│   ├── build_website.py           # 双语静态电子书网站生成器（同时产出 site/ 与 site/zh/）
│   ├── build_epub.py              # EPUB 离线电子书生成器（支持 --lang {en,zh}）
│   ├── vendor_assets.py           # Tailwind Standalone CLI、字体与 Mermaid/Pele 本地缓存管理
│   ├── website_templates/         # Jinja2 网页模板（含同章节 EN/中文 一键切换、暗黑模式、搜索）
│   ├── check_bilingual_sync.py    # 校验根目录（EN）与 zh/（ZH）章节、模板文件及标题层级对称性
│   ├── check_links.py             # 内部交叉引用与外部链接可达性检查
│   ├── check_mermaid.py           # Mermaid 图表语法与渲染校验
│   └── tests/                     # 构建器与校验脚本单元测试
└── site/                          # 构建生成的双语纯静态网站产物（.gitignore 忽略）
```

### 3.1 双语文件组织细则
- **双向语言切换栏**：每篇顶层文档与章节 `README.md` 顶部第一行（或标题正下方）必须放置双向切换链接：
  - 英文页示例：`🌐 **English** | [简体中文](zh/README.md)`（章节内：`🌐 **English** | [简体中文](../zh/02-parallel-worktrees/README.md)`）
  - 中文页示例：`🌐 [English](../README.md) | **简体中文**`（章节内：`🌐 [English](../../02-parallel-worktrees/README.md) | **简体中文**`）
- **模板与媒体资产复用策略**：
  - **图片与动图**：统一存放在根目录 `assets/`，`zh/` 下通过相对路径（如 `../../assets/...`）直接引用，严禁重复拷贝二进制大图。
  - **可复制配置与 Prompt 模板**：含自然语言说明或注释的文件（如 `SOUL.md`、`MEMORY.md`、`orca.yaml`、Prompt 卡片、Shell 脚本注释）在英文目录与 `zh/` 对应章节下**分别提供地道英文版与地道中文版**，确保两侧读者复制即用。

---

## 四、单章内容与模板写作规范（Lesson Structure）

教程重在**可理解、可实操、可立刻复制产生价值**（Tutorial > Abstract Theory）。每个编号模块目录必须包含一篇主教程 `README.md` 及 2~6 个独立的可复制实战资产文件（如模板配置、示例脚本、Prompt 卡片）。

### 4.1 章节 `README.md` 黄金九段式
1. **标题与导语卡片**：H1 章节名 + 一句话讲清解决什么真实痛点 + 元数据徽章（难度等级、预计耗时、前置章节）。
2. **核心速查表（Quick Reference）**：用一张紧凑的 Markdown 表格汇总本章涉及的 UI 操作路径、快捷键与 `orca` CLI 命令。
3. **底层原理可视化（Mermaid 架构图）**：至少包含 1 张 Mermaid 图（`flowchart`、`sequenceDiagram` 或 `stateDiagram-v2`），帮助新手建立直观心智模型，理解 Orca 在背后帮开发者省去了哪些繁琐步骤。
4. **核心概念拆解**：面向零基础用户讲透概念（例如解释清楚“为什么并行 Agent 必须配独立 Worktree 而不是在同一个目录抢文件”）。
5. **递进式实战演练（Hands-on Examples，3~5 个）**：从最简单的单步操作到组合拳工作流，每步给出明确的操作路径、预期界面反馈和可直接复制的命令/配置。
6. **本章配套模板导览**：列出同目录下的模板文件清单、适用场景与一键复制命令（`cp ...`）。
7. **最佳实践与避坑对照表（Do's & Don'ts）**：用 `✅ 推荐做法` vs `❌ 常见误区` 表格点明真实使用中的高频踩坑点。
8. **故障排查（Troubleshooting）**：针对权限、运行时连接（如 `runtime_unavailable`、沙箱权限拦截）、环境配置等报错给出明确解法。
9. **课后自测与上下章导航**：提示运行 `/lesson-quiz <模块名>` 检验掌握程度，并提供上一章 / 下一章及 `https://orca.dev/docs` 对应官方文档链接。

### 4.2 双语行文风格与代码规范
- **双语平行创作（拒绝生硬机翻）**：
  - **`zh/` 中文版**：必须遵循中文原生表达习惯，自然、克制、零“AI 翻译腔”；核心专有名词保留官方英文原词（如 `Worktree`、`Design Mode`、`Orchestration`、`Computer Use`、`MCP`、`SOUL.md`）。
  - **根目录英文版**：采用地道、简练的开发者技术英文（Active voice, concise imperative steps），对标 `claude-howto` 原版阅读质感。
- **代码块规范**：
  - 所有代码围栏**必须声明语言标签**（`bash`、`yaml`、`json`、`typescript`、`markdown`、`mermaid`）；纯终端输出或目录树结构使用 `text`。
  - `scripts/` 工具链的 Python / JS 源码注释统一使用简洁清晰的**中文**；教程示例模板内的注释则随所在目录语言（根目录英文注释，`zh/` 目录中文注释）。
- **Mermaid 安全语法**：包含括号、斜杠或特殊字符的节点文本必须加英文双引号（例如 `A["Orca Runtime (Local / SSH)"]`），禁止在节点内写入原始 HTML 标签，确保网页端与 EPUB 端 100% 正常渲染。

---

## 五、Orca 事实准确性铁律（禁止幻觉）

编写任何与 Orca 相关的操作步骤、CLI 命令或配置文件时，**严禁凭空猜测参数或虚构 UI 按钮**：

1. **以真实 CLI 与内置指南为准**：本机已安装 Orca 时，编写 CLI 相关章节前必须通过 `orca --help`、`orca <subcommand> --help` 或 `orca skills get <skill-name>`（涵盖 `orca-cli`、`orchestration`、`orca-computer-use`、`orca-emulator`、`orca-emulator-android`、`orca-linear`、`orca-jira`、`orca-per-workspace-env`、`orca-plugin-authoring`）核实最新命令签名。
2. **跨平台 CLI 可执行文件提示**：教程中涉及终端调用 Orca CLI 时，必须向读者交代清楚平台差异：
   - Orca 托管终端与 Agent 会话内优先使用环境变量 `$ORCA_CLI_COMMAND`；
   - macOS / Windows 常规终端使用 `orca`（macOS Homebrew 安装命令必须写完整 tap：`brew install --cask stablyai/orca/orca`，切勿写成无关的 `brew install orca`）；
   - **Linux 外部终端特别警示**：在非 Orca 托管终端中必须使用 `orca-ide`，切勿直接运行裸 `orca`（Linux 下 `/usr/bin/orca` 通常是 GNOME 屏幕阅读器）。
3. **版本同步标注**：在根 `README.md` 与涉及新特性的章节底部标注验证过的 Orca 版本号或官方参考文档路径（`https://orca.dev/docs/...`），避免使用临时或易失效的外部短链。

---

## 六、网站构建、运行与个人网站部署约定（Python `uv` 引擎）

本项目复刻并升级 `claude-howto` 的 **Python `uv` + Jinja2 + Tailwind Standalone CLI + Mermaid/Pele** 单源构建架构：

1. **无侵入式单源构建**：
   - 严禁为了迁就网站渲染而在章节 `.md` 中塞入破坏 GitHub 原生阅读体验的私有语法。GitHub 直接点开要好看，编译成网站也要好看。
   - 内部章节跳转统一使用相对 Markdown 路径，由 `build_website.py` 在编译时自动重写为对应语言下的网页路由，并将非 `.md` 模板文件链接映射为代码预览或 GitHub 源文件链接。
2. **双语一体化静态站与标准构建命令**：
   - **构建双语静态网站**：`uv run scripts/build_website.py --output site [--base-url /orca-howto]`
     - 默认一次构建同时输出英文版（`site/...`）与中文版（`site/zh/...`），导航栏自带 **同章节 `EN / 中文` 一键无缝切换**、暗黑/亮色主题切换、左侧书本章节树、右侧本页 TOC 与上下章翻页。
     - 支持 `--lang en` 或 `--lang zh` 单独构建某一语言。
   - **本地预览**：`python3 -m http.server -d site 8000`
   - **构建离线 EPUB 电子书**：
     - 英文版：`uv run scripts/build_epub.py --lang en --output orca-howto-guide.epub`
     - 中文版：`uv run scripts/build_epub.py --lang zh --output orca-howto-guide.zh.epub`
   - **运行文档质量门禁**：`uv run pytest scripts/tests/ -v`（自动执行 `check_bilingual_sync.py` 双语对称性检查、死链/锚点交叉引用校验、代码块闭合与 Mermaid 渲染校验）。
3. **零依赖个人网站部署**：生成的 `site/` 目录为**零后端依赖、零运行时外部 CDN 强依赖**（字体、Tailwind CSS 与 Mermaid 渲染包均在构建期通过 `vendor_assets.py` 本地打包）的纯静态资源包，可直接挂载到作者个人网站的任意子路径或子域名（Nginx / Caddy / Cloudflare Pages / Vercel / GitHub Pages）。

---

## 七、维护者工作流与 Git 提交规范

1. **未经明确授权，禁止自动 `git commit` 或 `git push`**。
2. **双语与全局索引联动更新清单**：每当新增、拆分或修改章节模块时，必须在同一批次同步完成：
   - 根目录英文章节 `0X-xxx/` **与** `zh/0X-xxx/` 中文镜像章节及对应模板；
   - `README.md` 与 `zh/README.md`（模块导航表）；
   - `LEARNING-ROADMAP.md` 与 `zh/LEARNING-ROADMAP.md`（学习路径与耗时估算）；
   - `CATALOG.md` 与 `zh/CATALOG.md`（若新增了可复制配置/脚本模板）。
3. **最小改动原则**：修复错别字或更新单个 CLI 参数时保持最小 Diff，不要顺手重写整段无关文字。
4. **Git 提交信息规范**：使用中文，格式为 `<类型>(<模块作用域>): <简明描述>`。
   - 示例：`feat(02-worktrees): 新增并行 Worktree 教程与 orca.yaml 模板`
   - 示例：`feat(site): 支持自定义 base-url 以适配个人网站子路径部署`
   - 示例：`docs(roadmap): 更新零基础 15 分钟快速上手路线图`
