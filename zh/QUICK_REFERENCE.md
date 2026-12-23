🌐 [English](../QUICK_REFERENCE.md) | **简体中文**

# Orca 一页命令与操作速查表

> **基于 Orca `v1.4.320` 实机核验**。建议收藏本页作为日常 CLI 编排与快捷键速查字典。

---

## 1. 跨平台 `orca` 可执行文件安全解析

| 运行环境 | 应调用的命令 | 核心避坑铁律 |
| :--- | :--- | :--- |
| **Orca 托管终端 / Agent 会话内** | `"${ORCA_CLI_COMMAND:-orca}"` | Orca 自动注入与当前会话版本严格匹配的二进制路径，最安全可靠。 |
| **macOS / Windows 系统外部终端** | `orca` | macOS 通过 Homebrew 安装必须写全 `brew install --cask stablyai/orca/orca`。 |
| **Linux 系统外部终端** | **`orca-ide`** | **严禁在外部终端运行裸 `orca`**（Linux 下 `/usr/bin/orca` 是 GNOME 屏幕阅读器）。 |

---

## 2. 运行时状态、多账号切换与内置 Skills

```bash
# 检查桌面应用、Runtime 与状态图就绪情况（脚本调用优先加 --json）
orca status --json

# 仅在 status 确认应用未运行时启动窗口（切勿用来盲目重试，以免弹窗抢占屏幕焦点）
orca open --json

# 管理自带订阅账号（Claude Code、Codex 等）并免重登热切换默认账号
orca account list --json
orca account add --agent claude --json
orca account select --agent claude --account <id|email|system> --json

# 查看并打印与当前二进制版本匹配的官方内置技能指南（注意：`skills get` 不要加 --json）
orca skills list
orca skills get orca-cli
orca skills install
orca skills update
```

---

## 3. 仓库管理、并行 Worktree 与磁盘自动清理

```bash
# 注册本地仓库并设置新建 Worktree 的默认基线分支
orca repo add /path/to/repo --json
orca repo list --json
orca repo set-base-ref --repo <selector> --ref origin/main --json

# 创建隔离 Worktree 并直接启动指定 Agent 执行初始任务
orca worktree create --name feat-billing --agent claude --prompt "实现支付回调签名校验与单测" --json
orca worktree list --json
orca worktree current --json
orca worktree ps --json
orca ports --json
orca worktree rm <selector> --json

# 预览并执行过期工作区自动清理规则
orca workspace cleanup rules --json
orca workspace cleanup preview --json
orca workspace cleanup run --json
```

---

## 4. 文件标签页、AI Diff 评审与工单引用绑定

```bash
# 在 Orca 中打开文件或变更 Diff 标签页（默认不抢当前视图焦点，加 --focus 则跳转）
orca file open path/to/file.ts --json
orca file diff path/to/file.ts --json
orca file open-changed --json

# 为当前工作区绑定或反查 GitHub PR、Linear 工单或 Jira Issue
orca reference add https://github.com/org/repo/pull/42 --json
orca reference list --json
orca reference find PROJ-123 --json
```

---

## 5. WebGL 分屏终端、Agent 会话控制与全文检索

```bash
# 编程驱动受管终端会话
orca terminal create --json
orca terminal send --terminal <id> --input "npm test\n" --json
orca terminal wait --terminal <id> --condition exit --json
orca terminal read --terminal <id> --json

# 启动、发消息、等待并读取 Agent 会话
orca agent installed --json
orca agent models --json
orca agent launch --agent codex --prompt "独立审计鉴权中间件边界条件" --json
orca agent list --json
orca agent send --session <id> --message "重点检查刷新令牌并发竞态" --json
orca agent wait --session <id> --json
orca agent read --session <id> --json

# 跨历史会话毫秒级全文搜索
orca search "JWT refresh race condition" --scope conversation --json
```

---

## 6. 内嵌浏览器与 Design Mode 自动化

```bash
# 管理内嵌 Chromium 标签页与隔离登录态 Session Profile
orca tab create --url http://localhost:3000 --json
orca tab list --json
orca tab profile create --name staging-admin --json
orca tab profile set --profile staging-admin --json

# 获取无障碍快照引用（@e1, @e2...）、模拟交互、切换暗黑/移动设备视口并截图
orca snapshot --json
orca click --element @e1 --json
orca fill --element @e2 --value "test@example.com" --json
orca set media --color-scheme dark --json
orca set device --name "iPhone 12" --json
orca screenshot --format png --json
```

---

## 7. 多智能体编排（Orchestration）

```bash
# Coordinator 核心闭环：创建 Run -> 拆解 Task -> 启动监督 Worker -> 决策门禁 -> 归档释放
orca orchestration run-create --json
orca orchestration task-create --title "实现核心接口" --json
orca orchestration worker-start --task <task-id> --agent claude --json
orca orchestration worker-list --json
orca orchestration worker-read --worker <id> --json
orca orchestration check --json
orca orchestration gate-create --task <task-id> --reason "高危数据库表结构变更需人工确认" --json
orca orchestration gate-resolve --gate <gate-id> --decision approve --json
orca orchestration worker-release --worker <id> --json
```

---

## 8. Orca Bots、连接器与定时自动化

```bash
# 查看已绑定的服务连接器（Slack、Google Gmail/日历/云盘/文档/表格、Linear、Jira）
orca bot connectors --json
orca google status --json
orca slack find --name "#eng-alerts" --json

# 管理定时调度自动化任务与运行历史
orca automations list --json
orca automations create --help
orca automations run <id> --json
orca automations runs --json
```

---

## 9. 远程无头服务、后台 Computer Use、模拟器与插件开发

```bash
# 启动无头 Orca 服务端与远程主机配对
orca serve --refuse-public --mobile-pairing --supervise
orca environment add --name dev-box --pairing-code <code> --json
orca vm recipe doctor --json

# 后台无感操控本地桌面应用 GUI（macOS 下默认后台送达，不抢鼠标和窗口焦点！）
orca computer capabilities --json
orca computer list-windows --app com.google.Chrome --json
orca computer get-app-state --app com.google.Chrome --query "Submit" --json
orca computer set-value --app com.google.Chrome --element-index 42 --value "hello" --json
orca computer click --app com.google.Chrome --element-index 43 --json

# 内嵌面板实时操控 iOS Simulator 与 Android Emulator
orca emulator list --json
orca emulator attach <device> --json
orca emulator tap 0.5 0.3 --json

# 插件脚手架初始化、类型同步、清单与渲染校验、热重载调试
orca plugin create my-orca-plugin
orca plugin types --path ./my-orca-plugin
orca plugin validate ./my-orca-plugin --json
orca plugin check ./my-orca-plugin --json
orca plugin dev watch ./my-orca-plugin
```

---

[← 返回指南首页](README.md) | [查看可复制模板总目录 →](CATALOG.md)
