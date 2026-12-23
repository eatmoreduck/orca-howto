---
name: team-pr-preflight
description: >-
  在 Orca 托管终端内运行团队标准化的 PR 提交前质量预检，自动检查当前工作区监听端口，
  并同步更新 Orca 工作区卡片状态与检查点备注。当用户提到“PR 预检”、“提交前自检”、
  “跑一下 preflight”或“标记工作区待评审”时触发。
---

# 团队 PR 提交前质量预检（Orca 自定义 Skill 模板）

在 Orca 托管终端内执行确定性的提交前检查，并将结果实时反映在工作区卡片状态与备注上，方便团队与 Reviewer 一眼掌握进度。

## 1. 解析当前会话的 Orca CLI 并加载版本对齐契约

在当前会话中一次性解析出可执行文件，并在下方命令中替换 `ORCA` 占位符：

1. 若已设置环境变量 `$ORCA_CLI_COMMAND`，直接使用其值。
2. 否则，若存在 `$ORCA_DEV_REPO_ROOT`，使用 `orca-dev`。
3. 否则，在 Linux 非 Orca 托管外部终端中，使用 `orca-ide`（切勿直接调用裸 `orca`）。
4. 其余情况使用 `orca`。

在执行任何变更命令前，先以纯 Markdown 模式加载当前二进制内置的 CLI 规范（切勿添加 `--json`）：

```text
ORCA skills get orca-cli
```

## 2. 核实当前工作区上下文与监听端口

确认当前目录归属的 Orca Worktree，并检查是否已有本地开发服务正在监听端口：

```bash
ORCA worktree current --json
ORCA ports --worktree active --json
```

## 3. 在独立托管终端内执行预检测试套件

在后台新建专属预检终端标签页（不传 `--focus`，避免打断用户当前的编辑器视图），阻塞等待执行结束并读取输出：

```bash
# 将下方 --command 替换为你所在项目的实际 Lint 与单测命令
ORCA terminal create \
  --worktree active \
  --title "PR 质量预检" \
  --command "npm run lint && npm test" \
  --json

# 针对返回的终端句柄等待命令退出（上限 5 分钟）
ORCA terminal wait \
  --terminal <term_handle> \
  --for exit \
  --timeout-ms 300000 \
  --json

# 读取受限长度的执行日志；若全部通过则关闭该临时预检标签页
ORCA terminal read --terminal <term_handle> --limit 200 --json
ORCA terminal close --terminal <term_handle> --json
```

## 4. 更新工作区卡片状态与检查点备注

- **当全部检查通过时**：将工作区状态流转为 `in-review`，并写入简明清晰的检查点备注：

```bash
ORCA worktree set \
  --worktree active \
  --workspace-status in-review \
  --comment "预检通过：lint 与单元测试全绿，已可发起 PR 评审" \
  --json
```

- **当任一检查失败时**：保持 `--workspace-status in-progress`，在 `--comment` 中记录失败模块，保留该终端标签页方便排查，并向用户汇报具体的报错行与修复建议。
