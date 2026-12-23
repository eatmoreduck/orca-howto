🌐 [English](../STYLE_GUIDE.md) | **简体中文**

# 写作与排版规范（Style Guide）

> 为保证 **Orca How-To** 在 GitHub 原生阅读、双语静态电子书网站以及离线 EPUB 阅读器中均具备一致的出版级品质，新增或修订内容请遵循以下规范。

---

## 1. 中英双语 1:1 镜像铁律

- **根目录（`01-` … `10-`）**：地道、简练的开发者技术英文。
- **`zh/` 目录（`zh/01-` … `zh/10-`）**：遵循中文原生技术表达习惯，自然克制、拒绝生硬机翻腔；核心官方术语保留英文原词（`Worktree`、`Design Mode`、`Orchestration`、`Computer Use`、`MCP`、`SOUL.md`）。
- **同批同步更新**：任何章节或模板变更必须在同一批次同步更新根目录与 `zh/` 对应文件，并通过 `uv run pytest scripts/tests/ -v` 对称性校验。
- **顶部双向语言切换栏**：所有顶层文档与章节 `README.md` 第一行必须包含 `🌐 [English](...) | **简体中文**` 互跳链接。

---

## 2. 目录与文件命名规范

- 章节目录采用**两位数字学习顺序前缀** + `kebab-case` 小写连字符命名（`01-quickstart-and-mental-model/` 至 `10-plugins-and-extensions/`），严禁按字母重排。
- 顶层全局导航文档使用全大写文件名（`README.md`、`LEARNING-ROADMAP.md`、`QUICK_REFERENCE.md`、`CATALOG.md`、`STYLE_GUIDE.md`）。
- 章节内配套可复制模板统一使用小写连字符命名（`SOUL.md`、`MEMORY.md` 等官方约定大写文件名除外），且中英两侧目录内的模板文件名必须 100% 一致。
- 图片与 SVG 矢量资产统一存放于根目录 `assets/`，`zh/` 下使用相对路径（如 `../../assets/...`）引用，严禁重复拷贝图片文件。

---

## 3. 单章 `README.md` 黄金九段式

每篇章节主教程严格按以下 9 个部分展开：

1. **标题与导语卡片**：H1 章节名 + 一句话痛点价值 + 元数据（难度等级、预计耗时、前置章节）。
2. **核心速查表（Quick Reference）**：紧凑汇总本章涉及的 UI 入口与 `orca` CLI 命令。
3. **底层原理可视化（Mermaid 架构图）**：至少 1 张合法的 Mermaid 图（`flowchart`、`sequenceDiagram` 或 `stateDiagram-v2`）。
4. **核心概念拆解**：面向零基础开发者讲透底层机制与设计初衷。
5. **递进式实战演练（3～5 个）**：从单步初体验到组合工作流，提供可直接复制运行的命令与预期结果。
6. **本章配套模板导览**：列出同目录下的可复制模板文件及一键 `cp` 命令。
7. **最佳实践与避坑对照表（Do's & Don'ts）**：用 `✅ 推荐做法` vs `❌ 常见误区` 点明高频踩坑点。
8. **故障排查（Troubleshooting）**：针对 `runtime_unavailable`、沙箱拦截、权限缺失等真实报错给出解法。
9. **课后自测与上下章导航**：提示运行 `/lesson-quiz <章节名>`，附上一章 / 下一章及 `https://orca.dev/docs` 官方参考链接。

---

## 4. 代码块、CLI 准确性与 Mermaid 安全语法

- **代码块必带语言标签**：所有代码围栏必须声明 `bash`、`yaml`、`json`、`typescript`、`markdown`、`mermaid` 或 `text`，严禁出现无语言标签的裸 ` ``` `。
- **严禁虚构 CLI 参数**：所有 `orca` 命令与选项必须经过 `orca --help` 或 `orca skills get <name>` 实机核实；涉及外部终端调用时必须提醒 Linux 用户使用 `orca-ide`。
- **Mermaid 安全语法**：节点文本只要含有括号 `()`、斜杠 `/`、冒号 `:` 等特殊字符，必须加英文双引号（如 `A["Orca 运行时 (本地 / SSH)"]`），严禁在节点标签内嵌入 `<br/>` 等原始 HTML 标签。

---

[← 返回指南首页](README.md)
