#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# daily-triage-automation.sh
# 一键创建并测试每个工作日早 09:00 自动执行的 Orca 研发早间巡检任务。
# 所有参数均基于 Orca v1.4.320 (`orca automations create --help`) 实测核对。
#
# 用法示例：
#   ./daily-triage-automation.sh --dry-run
#   ./daily-triage-automation.sh --repo name:my-service --provider claude
#   ./daily-triage-automation.sh --bot Ranger --results-to owner --run-now
# ==============================================================================

# 跨平台解析 Orca CLI 可执行文件（Linux 外部终端自动优先使用 orca-ide）
resolve_orca_bin() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
  elif [[ "$(uname -s)" == "Linux" ]] && command -v orca-ide >/dev/null 2>&1; then
    printf '%s\n' "orca-ide"
  else
    printf '%s\n' "orca"
  fi
}

ORCA_BIN="$(resolve_orca_bin)"

AUTOMATION_NAME="${AUTOMATION_NAME:-工作日早9点缺陷与CI巡检}"
CRON_SCHEDULE="${CRON_SCHEDULE:-0 9 * * 1-5}"
TIMEZONE="${TIMEZONE:-Asia/Shanghai}"
PROVIDER="${PROVIDER:-claude}"
REPO_SELECTOR="${REPO_SELECTOR:-}"
BOT_NAME="${BOT_NAME:-}"
RESULTS_TO="${RESULTS_TO:-owner}"
RUN_NOW="false"
DRY_RUN="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --name)       AUTOMATION_NAME="$2"; shift 2 ;;
    --schedule)   CRON_SCHEDULE="$2"; shift 2 ;;
    --timezone)   TIMEZONE="$2"; shift 2 ;;
    --provider)   PROVIDER="$2"; shift 2 ;;
    --repo)       REPO_SELECTOR="$2"; shift 2 ;;
    --bot)        BOT_NAME="$2"; shift 2 ;;
    --results-to) RESULTS_TO="$2"; shift 2 ;;
    --run-now)    RUN_NOW="true"; shift ;;
    --dry-run)    DRY_RUN="true"; shift ;;
    -h|--help)
      sed -n '4,13p' "$0"
      exit 0
      ;;
    *)
      echo "未知参数: $1" >&2
      exit 1
      ;;
  esac
done

# 轻量前置检查（--precheck）：仅当存在未关闭的 bug 标签 Issue 或主干存在失败的 CI 时才退出码为 0。
# 定时触发若无异常则返回非 0，Orca 会直接跳过本次大模型唤醒并记录 skipped_precheck，实现零空跑消耗。
PRECHECK_CMD='(gh issue list --state open --label bug --limit 1 --json number -q ".[0].number" | grep -q .) || (gh run list --branch main --status failure --limit 1 --json databaseId -q ".[0].databaseId" | grep -q .)'

PROMPT_TEXT="检查过去 24 小时内未关闭的 bug 标签 Issue 以及 main 分支失败的 GitHub Actions 运行记录；归并重复报错现象，结合代码库定位最高优问题的根因模块，输出简明的值班修复行动清单。"

CMD=(
  "$ORCA_BIN" automations create
  --name "$AUTOMATION_NAME"
  --trigger "$CRON_SCHEDULE"
  --timezone "$TIMEZONE"
  --precheck "$PRECHECK_CMD"
  --precheck-timeout 30
  --prompt "$PROMPT_TEXT"
)

if [[ -n "$BOT_NAME" ]]; then
  # Bot 模式：复用该 Bot 的 SOUL.md / MEMORY.md 与已授权连接器，支持将结果直接推送给 owner
  CMD+=(--bot "$BOT_NAME" --runs-in new --results-to "$RESULTS_TO")
else
  # 项目 / Worktree 巡检模式
  CMD+=(--provider "$PROVIDER" --setup skip)
  if [[ -n "$REPO_SELECTOR" ]]; then
    CMD+=(--repo "$REPO_SELECTOR")
  else
    CMD+=(--workspace-mode new-per-run)
  fi
fi

CMD+=(--json)

if [[ "$DRY_RUN" == "true" ]]; then
  echo "[dry-run] 即将执行的完整命令："
  for arg in "${CMD[@]}"; do
    if [[ "$arg" =~ [[:space:]\"\'\*\|\(\)\&] ]]; then
      printf " '%s'" "${arg//\'/\'\\\'\'}"
    else
      printf " %s" "$arg"
    fi
  done
  printf '\n'
  exit 0
fi

echo "正在创建定时巡检自动化：$AUTOMATION_NAME ($CRON_SCHEDULE, $TIMEZONE)..."
CREATE_JSON="$("${CMD[@]}")"
printf '%s\n' "$CREATE_JSON"

# 提取完整 UUID（注意：orca automations run 仅接受完整 UUID，不接受截断短前缀）
AUTOMATION_ID="$(node -e '
  const data = JSON.parse(process.argv[1]);
  const id = data.id ?? data.automation?.id ?? "";
  process.stdout.write(String(id));
' "$CREATE_JSON")"

if [[ -z "$AUTOMATION_ID" ]]; then
  echo "自动化已创建，可通过以下命令查看：$ORCA_BIN automations list" >&2
  exit 0
fi

echo "已创建自动化完整 UUID：$AUTOMATION_ID"
"$ORCA_BIN" automations show "$AUTOMATION_ID"

if [[ "$RUN_NOW" == "true" ]]; then
  echo "正在立即触发首次验证运行（手动触发会自动绕过 --precheck）..."
  "$ORCA_BIN" automations run "$AUTOMATION_ID"
  echo "最近运行历史："
  "$ORCA_BIN" automations runs --id "$AUTOMATION_ID" --limit 5
fi
