#!/usr/bin/env bash
# fanout-review-dag.sh
# 端到端 Orca 多智能体编排演示脚本：创建 Run、注册并行实现 Task + 跨模型双盲审查 Task
# + Decision Gate 保护的发布预检 Task，支持可选并发拉起 Supervised Workers 并输出全局状态巡检。
#
# 默认安全保护：不传 --execute 时以 --dry-run 模式运行，仅生成临时规格文件并打印完整真实命令流。
#
# 用法：
#   bash ./zh/06-multi-agent-orchestration/fanout-review-dag.sh --dry-run
#   bash ./zh/06-multi-agent-orchestration/fanout-review-dag.sh --execute
#   bash ./zh/06-multi-agent-orchestration/fanout-review-dag.sh --execute --start-workers --impl-agent claude --review-agent codex

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESOLVER_PATH="${SCRIPT_DIR}/../05-orca-cli-and-skills/resolve-orca-cli.sh"

MODE="dry-run"
START_WORKERS="false"
IMPL_AGENT="claude"
REVIEW_AGENT="codex"
OBJECTIVE="并行模块实现 + 跨模型双盲代码审查 + 发版审批门禁"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      MODE="dry-run"
      shift
      ;;
    --execute)
      MODE="execute"
      shift
      ;;
    --start-workers)
      START_WORKERS="true"
      shift
      ;;
    --impl-agent)
      IMPL_AGENT="$2"
      shift 2
      ;;
    --review-agent)
      REVIEW_AGENT="$2"
      shift 2
      ;;
    --objective)
      OBJECTIVE="$2"
      shift 2
      ;;
    *)
      echo "未知参数: $1" >&2
      echo "用法: $0 [--dry-run | --execute] [--start-workers] [--impl-agent <id>] [--review-agent <id>] [--objective <文本>]" >&2
      exit 1
      ;;
  esac
done

if [[ -f "$RESOLVER_PATH" ]]; then
  # shellcheck source=/dev/null
  source "$RESOLVER_PATH"
  ORCA_BIN="$(resolve_orca_cli || printf '%s' "orca")"
else
  ORCA_BIN="${ORCA_CLI_COMMAND:-orca}"
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

# 将每份自包含的任务规格写入独立临时文件，通过 --spec-file 传递，彻底规避引号转义与 Heredoc 阻塞风险
cat <<'EOF' > "$WORK_DIR/lane-a-spec.md"
目标模块：后端核心入参校验与验签模块。
改动内容：实现严格的 Schema 与签名校验逻辑，并补充覆盖畸形报文的单测用例。
约束边界：保持现有公开函数签名向后兼容；仅允许修改后端校验模块及其对应测试文件。
交付要求：单元测试通过日志 + 修改文件相对路径清单。
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/lane-b-spec.md"
目标模块：开放 API 接口文档与调用示例。
改动内容：补充验签错误码对照表、重试响应头说明以及完整的 curl 请求示例。
约束边界：仅修改文档目录文件；校验所有 Markdown 内部相对链接有效。
交付要求：更新章节摘要与链接检查结果。
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/review-spec.md"
目标模块：针对当前分支相较默认基线分支的跨模型双盲对抗审查。
改动内容：以只读方式排查并发竞态、边界条件回退以及代码与文档不一致问题。
约束边界：严禁修改任何文件；按 High / Medium / Low 分级并标注精确的文件路径:行号。
交付要求：结构化 Markdown 审查报告。
Placement: this machine (local), the user named it.
EOF

cat <<'EOF' > "$WORK_DIR/release-check-spec.md"
目标模块：并行泳道完工且架构师审批门禁放行后的最终发布预检。
改动内容：运行全仓完整回归验证套件，输出最终合流就绪结论。
约束边界：只读回归验证；如实汇报测试用例总数与任何未决阻塞项。
交付要求：发布准入签署摘要。
Placement: this machine (local), the user named it.
EOF

extract_id() {
  local key="$1"
  python3 -c '
import json, sys
key = sys.argv[1]
data = json.load(sys.stdin)
res = data.get("result", data)
if isinstance(res, dict):
    nested = res.get(key)
    if isinstance(nested, dict) and nested.get("id"):
        print(nested["id"])
        sys.exit(0)
    if res.get("id"):
        print(res["id"])
        sys.exit(0)
print("")
' "$key"
}

echo "=== Orca 多智能体编排 DAG 执行器 (模式: ${MODE}, CLI: ${ORCA_BIN}) ==="

if [[ "$MODE" == "dry-run" ]]; then
  echo ""
  echo "[Dry-Run 预览] 已在临时目录 ($WORK_DIR) 生成任务规格文件，完整真实 CLI 编排序列如下："
  echo ""
  echo "1) 创建并绑定本地编排 Run："
  echo "   \"$ORCA_BIN\" orchestration run-create --environment local --objective \"$OBJECTIVE\" --json"
  echo ""
  echo "2) 注册两条并行实现 Task + 跨模型审查 Task + 带前置依赖的发布预检 Task："
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"泳道 A：后端校验与单测\" --spec-file \"$WORK_DIR/lane-a-spec.md\" --json"
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"泳道 B：接口文档与示例\" --spec-file \"$WORK_DIR/lane-b-spec.md\" --json"
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"跨模型双盲对抗审查\" --spec-file \"$WORK_DIR/review-spec.md\" --json"
  echo "   \"$ORCA_BIN\" orchestration task-create --environment local --task-title \"门禁保护的最终发布预检\" --spec-file \"$WORK_DIR/release-check-spec.md\" --deps '[\"<TASK_A_ID>\",\"<TASK_B_ID>\"]' --json"
  echo ""
  echo "3) 为最终发布预检挂载 Decision Gate 人工审批门禁："
  echo "   \"$ORCA_BIN\" orchestration gate-create --environment local --task \"<RELEASE_TASK_ID>\" --question '已审阅跨模型对抗审查报告，是否批准最终合流预检？' --options '[\"approve\",\"hold\",\"abort\"]' --json"
  echo ""
  echo "4) 在单条并发命令组中同时拉起多个监督式 Worker（各自独立记录输出与错误回执）："
  echo "   \"$ORCA_BIN\" orchestration worker-start --environment local --task \"<TASK_A_ID>\" --worktree new-child --name lane-a-backend --agent \"$IMPL_AGENT\" --json >\"$WORK_DIR/w1.out\" 2>\"$WORK_DIR/w1.err\" &"
  echo "   \"$ORCA_BIN\" orchestration worker-start --environment local --task \"<TASK_B_ID>\" --worktree new-child --name lane-b-docs --agent \"$IMPL_AGENT\" --json >\"$WORK_DIR/w2.out\" 2>\"$WORK_DIR/w2.err\" &"
  echo "   \"$ORCA_BIN\" orchestration worker-start --environment local --task \"<REVIEW_TASK_ID>\" --worktree current --agent \"$REVIEW_AGENT\" --json >\"$WORK_DIR/w3.out\" 2>\"$WORK_DIR/w3.err\" &"
  echo ""
  echo "5) 巡检就绪任务、待决门禁、Worker 终端资源账本与全局工作区面板："
  echo "   \"$ORCA_BIN\" orchestration task-list --environment local --ready --brief"
  echo "   \"$ORCA_BIN\" orchestration gate-list --environment local --status pending --json"
  echo "   \"$ORCA_BIN\" orchestration worker-list --environment local --json"
  echo "   \"$ORCA_BIN\" worktree ps --limit 15 --agent-wait --json"
  echo ""
  echo "提示：在运行中的 Orca 工作区内传入 --execute（可搭配 --start-workers）即可真实执行上述编排流。"
  exit 0
fi

# 真实运行时执行路径
RUN_JSON=$("$ORCA_BIN" orchestration run-create --environment local --objective "$OBJECTIVE" --json)
RUN_ID=$(printf '%s' "$RUN_JSON" | extract_id "run")
echo "已创建 Run: ${RUN_ID:-已绑定当前会话}"

TA_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "泳道 A：后端校验与单测" --spec-file "$WORK_DIR/lane-a-spec.md" --json)
TA_ID=$(printf '%s' "$TA_JSON" | extract_id "task")

TB_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "泳道 B：接口文档与示例" --spec-file "$WORK_DIR/lane-b-spec.md" --json)
TB_ID=$(printf '%s' "$TB_JSON" | extract_id "task")

TR_JSON=$("$ORCA_BIN" orchestration task-create --environment local --task-title "跨模型双盲对抗审查" --spec-file "$WORK_DIR/review-spec.md" --json)
TR_ID=$(printf '%s' "$TR_JSON" | extract_id "task")

TG_JSON=$("$ORCA_BIN" orchestration task-create \
  --environment local \
  --task-title "门禁保护的最终发布预检" \
  --spec-file "$WORK_DIR/release-check-spec.md" \
  --deps "[\"$TA_ID\",\"$TB_ID\"]" \
  --json)
TG_ID=$(printf '%s' "$TG_JSON" | extract_id "task")

"$ORCA_BIN" orchestration gate-create \
  --environment local \
  --task "$TG_ID" \
  --question '已审阅跨模型对抗审查报告，是否批准最终合流预检？' \
  --options '["approve","hold","abort"]' \
  --json >/dev/null

echo "已注册任务: LaneA=$TA_ID | LaneB=$TB_ID | Review=$TR_ID | GatedRelease=$TG_ID"

if [[ "$START_WORKERS" == "true" ]]; then
  echo "正在并发拉起监督式 Workers（重叠 Agent 就绪等待耗时）..."
  "$ORCA_BIN" orchestration worker-start --environment local --task "$TA_ID" --worktree new-child --name lane-a-backend --agent "$IMPL_AGENT" --json >"$WORK_DIR/w1.out" 2>"$WORK_DIR/w1.err" & p1=$!
  "$ORCA_BIN" orchestration worker-start --environment local --task "$TB_ID" --worktree new-child --name lane-b-docs --agent "$IMPL_AGENT" --json >"$WORK_DIR/w2.out" 2>"$WORK_DIR/w2.err" & p2=$!
  "$ORCA_BIN" orchestration worker-start --environment local --task "$TR_ID" --worktree current --agent "$REVIEW_AGENT" --json >"$WORK_DIR/w3.out" 2>"$WORK_DIR/w3.err" & p3=$!

  s=0; wait "$p1" || s=$?; echo "lane-a-backend 退出码 $s"
  s=0; wait "$p2" || s=$?; echo "lane-b-docs 退出码 $s"
  s=0; wait "$p3" || s=$?; echo "blind-review 退出码 $s"

  for f in "$WORK_DIR"/w*.out "$WORK_DIR"/w*.err; do
    if [[ -s "$f" ]]; then
      echo "== $(basename "$f") =="
      cat "$f"
    fi
  done
fi

echo ""
echo "=== 当前就绪可执行任务 (--ready) ==="
"$ORCA_BIN" orchestration task-list --environment local --ready --brief

echo ""
echo "=== 待决审批门禁 (Decision Gates) ==="
"$ORCA_BIN" orchestration gate-list --environment local --status pending --json

echo ""
echo "=== Worker 终端资源记账 ==="
"$ORCA_BIN" orchestration worker-list --environment local --json

echo ""
echo "=== 全局 Worktree 编排总览 ==="
"$ORCA_BIN" worktree ps --limit 15 --agent-wait
