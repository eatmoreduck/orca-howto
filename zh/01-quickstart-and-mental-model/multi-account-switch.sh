#!/usr/bin/env bash
# multi-account-switch.sh — 查看与快速热切换 Orca 托管的多订阅账号
#
# 用法示例：
#   ./multi-account-switch.sh                         # 列出当前主机托管的全部账号
#   ./multi-account-switch.sh claude                  # 仅列出指定 Agent 的托管账号
#   ./multi-account-switch.sh claude work@acme.com    # 切换后续新建会话使用的账号
#   ./multi-account-switch.sh codex system            # 将 Codex 切回系统终端默认登录态

set -euo pipefail

# 跨平台解析正确的 Orca CLI 可执行文件（兼容 macOS、Windows Git Bash/WSL 与 Linux）
resolve_orca_bin() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
  elif [[ -n "${ORCA_DEV_REPO_ROOT:-}" ]] && command -v orca-dev >/dev/null 2>&1; then
    printf '%s\n' "orca-dev"
  elif [[ "$(uname -s)" == "Linux" ]]; then
    if command -v orca-ide >/dev/null 2>&1; then
      printf '%s\n' "orca-ide"
    else
      echo "错误：在 Linux 非托管终端中必须安装并使用 'orca-ide'（直接运行裸 'orca' 会触发 GNOME 屏幕阅读器）。" >&2
      exit 1
    fi
  elif command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
  else
    echo "错误：未在 PATH 中找到 Orca CLI。请先启动 Orca 桌面端或前往 https://orca.dev 安装。" >&2
    exit 1
  fi
}

validate_provider() {
  local provider="$1"
  case "$provider" in
    claude|codex|opencode|devin|antigravity) return 0 ;;
    *)
      echo "错误：不支持的 Agent 服务商 '$provider'。" >&2
      echo "可选值：claude, codex, opencode, devin, antigravity" >&2
      exit 1
      ;;
  esac
}

ORCA_BIN="$(resolve_orca_bin)"

# 静默检查本地 Orca 运行时是否就绪（不盲目调用 orca open 抢占窗口焦点）
if ! "$ORCA_BIN" status --json >/dev/null 2>&1; then
  echo "错误：当前无法连接 Orca 运行时。若 Orca 尚未启动，请先运行 '$ORCA_BIN open'。" >&2
  exit 1
fi

if [[ $# -eq 0 ]]; then
  echo "==> 当前 Orca 主机已托管的 AI 账号列表（CLI: $ORCA_BIN）："
  "$ORCA_BIN" account list
  echo ""
  echo "提示：快速切换命令 -> $0 <claude|codex|opencode|devin|antigravity> <id|email|label|system>"
  exit 0
fi

AGENT="$1"
validate_provider "$AGENT"

if [[ $# -eq 1 ]]; then
  echo "==> '$AGENT' 已托管的账号列表："
  "$ORCA_BIN" account list --agent "$AGENT"
  exit 0
fi

ACCOUNT="$2"
if [[ "$AGENT" == "antigravity" && "$ACCOUNT" == "system" ]]; then
  echo "错误：Antigravity 不设 'system' 默认登录态，请传入 '$ORCA_BIN account list --agent antigravity' 中列出的具体邮箱或 ID。" >&2
  exit 1
fi

echo "==> 正在将 '$AGENT' 的新会话默认账号切换为 '$ACCOUNT'..."
"$ORCA_BIN" account select --agent "$AGENT" --account "$ACCOUNT"

echo ""
echo "==> 切换完成，当前 '$AGENT' 账号状态："
"$ORCA_BIN" account list --agent "$AGENT"
