#!/usr/bin/env bash
# race-three-agents.sh — 一键拉起 3 个隔离 Orca Worktree 进行多 Agent 并行“赛马对比”
#
# 用法：
#   ./race-three-agents.sh <任务短名> "<共享任务指令>"
#
# 示例：
#   ./race-three-agents.sh fix-race-bug "修复结算表单快速双击提交时的并发竞态 Bug，并补齐回归单测。"
#
# 可通过环境变量自定义三路参赛 Agent（填写 `orca agent installed` 中的有效 ID）：
#   AGENT_A=claude AGENT_B=codex AGENT_C=claude ./race-three-agents.sh ...

set -euo pipefail

resolve_orca_bin() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
  elif [[ -n "${ORCA_DEV_REPO_ROOT:-}" ]] && command -v orca-dev >/dev/null 2>&1; then
    printf '%s\n' "orca-dev"
  elif [[ "$(uname -s)" == "Linux" ]]; then
    if command -v orca-ide >/dev/null 2>&1; then
      printf '%s\n' "orca-ide"
    else
      echo "错误：在 Linux 非托管终端中必须使用 'orca-ide'（直接运行裸 'orca' 会启动 GNOME 屏幕阅读器）。" >&2
      exit 1
    fi
  elif command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
  else
    echo "错误：未在 PATH 中找到 Orca CLI。" >&2
    exit 1
  fi
}

if [[ $# -lt 2 ]]; then
  echo "用法: $0 <任务英文短名> \"<共享任务 Prompt>\"" >&2
  echo "示例: $0 fix-auth-timeout \"修复 Token 并发刷新时的竞态失效问题，并运行单测验证。\"" >&2
  exit 1
fi

SLUG="$1"
BASE_PROMPT="$2"
ORCA_BIN="$(resolve_orca_bin)"

if ! "$ORCA_BIN" status --json >/dev/null 2>&1; then
  echo "错误：当前无法连接 Orca 运行时，请确认 Orca 已启动。" >&2
  exit 1
fi

# 三路参赛 Agent 默认配置（可通过环境变量 AGENT_A / AGENT_B / AGENT_C 覆盖）
AGENT_A="${AGENT_A:-claude}"
AGENT_B="${AGENT_B:-codex}"
AGENT_C="${AGENT_C:-claude}"

echo "==> 正在通过 $ORCA_BIN 为任务 '$SLUG' 并行创建 3 个隔离赛马 Worktree..."

# 赛马 A：最小改动与低风险修复策略
WT_A="race-${SLUG}-a-${AGENT_A}"
echo "  [1/3] 创建 '$WT_A' (Agent: $AGENT_A —— 最小化低风险补丁路线)..."
"$ORCA_BIN" worktree create \
  --name "$WT_A" \
  --no-parent \
  --agent "$AGENT_A" \
  --setup inherit \
  --prompt "${BASE_PROMPT} 附加策略约束：优先采用改动面最小、上线风险最低的修复方式，并跑通测试验证。" \
  --comment "赛马 A (${AGENT_A})：最小化低风险改动" \
  --json >/dev/null

# 赛马 B：跨调用链根因深挖与边界覆盖策略
WT_B="race-${SLUG}-b-${AGENT_B}"
echo "  [2/3] 创建 '$WT_B' (Agent: $AGENT_B —— 全局调用链根因与边界排查路线)..."
"$ORCA_BIN" worktree create \
  --name "$WT_B" \
  --no-parent \
  --agent "$AGENT_B" \
  --setup inherit \
  --prompt "${BASE_PROMPT} 附加策略约束：全面排查上下游调用方与深层不变量根因，重点补齐异常与边界条件测试。" \
  --comment "赛马 B (${AGENT_B})：根因深挖与边界覆盖" \
  --json >/dev/null

# 赛马 C：显式状态流转与零新增依赖架构策略
WT_C="race-${SLUG}-c-${AGENT_C}"
echo "  [3/3] 创建 '$WT_C' (Agent: $AGENT_C —— 显式状态机与零新依赖架构路线)..."
"$ORCA_BIN" worktree create \
  --name "$WT_C" \
  --no-parent \
  --agent "$AGENT_C" \
  --setup inherit \
  --prompt "${BASE_PROMPT} 附加策略约束：采用清晰显式的状态流转设计，严禁引入任何新第三方依赖，确保单测简洁可读。" \
  --comment "赛马 C (${AGENT_C})：显式状态设计与零依赖" \
  --json >/dev/null

echo ""
echo "==> 3 路赛马 Worktree 均已在后台静默启动（未打断当前焦点）！"
echo ""
echo "后续进度对比与淘汰清理命令："
echo "  1. 查看三路实时进展：   $ORCA_BIN worktree ps"
echo "  2. 查看各路预览端口：   $ORCA_BIN ports --worktree name:$WT_A"
echo "  3. 切入某路验收代码：   $ORCA_BIN worktree activate --worktree name:$WT_A"
echo "  4. 销毁落选实验分支：   $ORCA_BIN worktree rm --worktree name:$WT_B --run-hooks"
