# 并行 Worktree 命名约定与自动清理配置清单

当团队或个人每天在 Orca 中并行拉起 10 个以上隔离 Worktree 时，遵循这套轻量级约定可确保侧边栏清晰有序、固态硬盘空间永不爆满。

---

## 1. 并行 Worktree 推荐命名规范

统一的 `--name` 前缀能让 `orca worktree ps` 的输出一目了然，也便于快速筛选清理：

| 命名前缀 | 适用场景 | 推荐血缘参数 | 典型生命周期 |
| --- | --- | --- | --- |
| `feat-<短名>` | 独立新功能或模块开发 | `--no-parent`（基于 `origin/main`） | 1~5 天（PR 合并后自动回收） |
| `fix-<单号或短名>` | 线上 Bug 修复或紧急热修 | `--no-parent` 搭配 `--issue` / `--linear-issue` | 数小时至 1 天 |
| `race-<短名>-<a\|b\|c>` | 多 Agent 并行“赛马对比”候选分支 | `--no-parent` | 30~90 分钟（留 1 路胜出，淘汰其余 2 路） |
| `sub-<父功能>-<子项>` | 从当前特性拆出的子任务或堆叠分支 | `--parent-worktree active` | 随父功能周期同步 |
| `review-pr-<编号>` | 独立检出同事 PR 进行本地运行与评审 | `--no-parent` 搭配 `--pr <编号>` | 评审完毕当场销毁 |
| `spike-<主题>` | 抛弃型技术预研或原型验证 | `--no-parent` | 1~2 天 |

---

## 2. 主机级自动清理规则推荐矩阵

Orca 内置了 6 类自动清理规则（`orca workspace cleanup rules`），可在设置界面或通过 `orca workspace cleanup rules set --rule <规则名> --on|--off` 一键启停：

| 规则标识 | 推荐开关状态 | 推荐理由 | 一键配置命令 |
| --- | --- | --- | --- |
| `merged` | **开启**（`--on`） | 分支合并进上游主干后自动回收对应工作区目录 | `orca workspace cleanup rules set --rule merged --on` |
| `unchanged` | **开启**（`--on`） | 自动清理建好后从未产生实际代码变更的废弃空工作区 | `orca workspace cleanup rules set --rule unchanged --on` |
| `orchestration-workers` | **开启**（`--on`） | 自动回收到期的多智能体编排（Orchestration）Worker 检出目录 | `orca workspace cleanup rules set --rule orchestration-workers --on` |
| `automation-runs` | **开启**（`--on`） | 防止定时自动化任务（Automations）每次运行留下的历史工作区无限堆积 | `orca workspace cleanup rules set --rule automation-runs --on` |
| `bot-workspaces` | **开启**（`--on`） | 自动打扫 Orca Bot 响应外部消息时创建的临时工作区 | `orca workspace cleanup rules set --rule bot-workspaces --on` |
| `inactive` | **按需开启** | 若习惯长期挂起预研分支可保持 `--off`；小容量笔记本磁盘建议 `--on` | `orca workspace cleanup rules set --rule inactive --off` |

---

## 3. 每周 3 分钟安全磁盘回收 SOP

建议每周五下班前（或磁盘空间告警时）按顺序执行以下 4 步零风险清理流程：

```bash
# 第 1 步：全局巡检所有工作区中活跃或休眠的 Agent 会话
orca worktree ps --limit 50

# 第 2 步：只读预览清理计划（零删除；重点核对 rows[].evaluation 保护原因）
orca workspace cleanup preview

# 第 3 步：正式执行规则清理（删除前一刻会再次实时复核保护条件，绝不强删脏目录）
orca workspace cleanup run

# 第 4 步：查看最近一次清理审计报告，确认释放结果
orca workspace cleanup report
```

---

## 4. 手动删除 Worktree 前的安全核对清单

在手动执行 `orca worktree rm` 销毁落选的 `race-*` 或 `spike-*` 实验工作区前，请快速勾选确认以下 4 项：

- [ ] **确认无需要保留的未推送本地提交**：若有临时有价值的片段，先在该工作区查看 `git status` 或摘取补丁。
- [ ] **确认新增的环境变量已回写主目录**：若 `.env` 采用的是复制而非软链 `$ORCA_ROOT_PATH/.env`，删除前先把调试新增的配置项同步回主工作区。
- [ ] **触发 `archive` 归档清理钩子**：删除时带上 `--run-hooks`（`orca worktree rm --worktree name:<名称> --run-hooks`），让 `orca.yaml` 自动停掉关联容器并释放端口。
- [ ] **在目标工作区外部执行删除**：切回主工作区终端，使用明确选择器（`name:<名称>` 或 `id:<repoId>::<路径>`）执行删除，切勿传 `--worktree current`。
