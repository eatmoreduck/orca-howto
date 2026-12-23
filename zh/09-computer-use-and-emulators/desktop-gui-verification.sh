#!/usr/bin/env bash
# desktop-gui-verification.sh
# 基于 `orca computer` 的后台无感桌面 GUI 巡检脚本。
# 全程在后台读取目标窗口列表与无障碍树（Accessibility Tree），不抢夺当前屏幕焦点、键盘或鼠标指针。
#
# 用法：
#   chmod +x desktop-gui-verification.sh
#   ./desktop-gui-verification.sh [应用 Bundle ID 或名称] [可选的控件检索词]
#
# 示例：
#   ./desktop-gui-verification.sh com.apple.finder Downloads
#   ./desktop-gui-verification.sh Safari

set -euo pipefail

TARGET_APP="${1:-}"
SEARCH_QUERY="${2:-}"

# 解析跨平台安全的 Orca CLI 可执行文件：
# 1. 在 Orca 托管终端与 Agent 会话内优先使用 $ORCA_CLI_COMMAND；
# 2. Linux 外部终端优先使用 `orca-ide`，避免误调 /usr/bin/orca（GNOME 屏幕阅读器）；
# 3. macOS / Windows 常规终端回退使用 `orca`。
resolve_orca_cli() {
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    printf '%s\n' "$ORCA_CLI_COMMAND"
    return
  fi
  if [[ "$(uname -s)" == "Linux" ]] && command -v orca-ide >/dev/null 2>&1; then
    printf '%s\n' "orca-ide"
    return
  fi
  if command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
    return
  fi
  echo "错误：未找到 Orca CLI，请在 Orca 托管终端内运行或检查 PATH 配置。" >&2
  exit 1
}

ORCA_BIN="$(resolve_orca_cli)"

echo "==> [1/4] 检查当前平台 Computer Use 能力支持情况..."
"$ORCA_BIN" computer capabilities --json

echo "==> [2/4] 列出当前运行中且可被后台操控的桌面应用..."
"$ORCA_BIN" computer list-apps --json

if [[ -z "$TARGET_APP" ]]; then
  echo "提示：传入目标应用 Bundle ID 或名称（例如 com.apple.finder）可继续巡检其窗口与无障碍树。"
  exit 0
fi

echo "==> [3/4] 读取目标应用窗口列表：${TARGET_APP}（后台静默读取，不切焦点）..."
"$ORCA_BIN" computer list-windows --app "$TARGET_APP" --json

echo "==> [4/4] 抓取无障碍树快照（绝不添加 --restore-window 抢占前台）..."
if [[ -n "$SEARCH_QUERY" ]]; then
  "$ORCA_BIN" computer get-app-state \
    --app "$TARGET_APP" \
    --query "$SEARCH_QUERY" \
    --max-elements 40 \
    --no-screenshot \
    --json
else
  "$ORCA_BIN" computer get-app-state \
    --app "$TARGET_APP" \
    --max-elements 60 \
    --screenshot-scale 1 \
    --screenshot-format jpeg \
    --json
fi

echo "巡检完成，你的前台活动窗口与鼠标焦点未受任何干扰。"
