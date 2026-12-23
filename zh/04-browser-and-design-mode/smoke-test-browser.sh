#!/usr/bin/env bash
# smoke-test-browser.sh — 基于 Orca 内置浏览器 CLI 的自动化视觉与无障碍三态冒烟巡检脚本
# 用法：
#   ./smoke-test-browser.sh [目标URL] [--keep-open]
# 示例：
#   ./smoke-test-browser.sh http://localhost:3000

set -euo pipefail

TARGET_URL="${1:-http://localhost:3000}"
KEEP_OPEN="${2:-}"

# 自动解析跨平台 Orca CLI 可执行文件（Orca 托管终端优先用 $ORCA_CLI_COMMAND，Linux 外部终端用 orca-ide）
if [ -n "${ORCA_CLI_COMMAND:-}" ]; then
  ORCA="$ORCA_CLI_COMMAND"
elif [ "$(uname -s)" = "Linux" ] && command -v orca-ide >/dev/null 2>&1; then
  ORCA="orca-ide"
else
  ORCA="orca"
fi

echo "==> [1/6] 新建内置浏览器巡检标签页: $TARGET_URL"
CREATE_JSON="$("$ORCA" tab create --url "$TARGET_URL" --json)"

PAGE_ID="$(printf '%s' "$CREATE_JSON" | python3 -c '
import json, sys
data = json.load(sys.stdin)
res = data.get("result", data)
page_id = res.get("browserPageId") or (res.get("tab") or {}).get("browserPageId")
if not page_id:
    sys.exit("未能从 orca tab create --json 输出中提取到 browserPageId")
print(page_id)
')"

echo "    已锁定 browserPageId: $PAGE_ID"

cleanup() {
  # 退出前始终重置视口尺寸与媒体特性偏好，避免影响后续手工调试
  "$ORCA" viewport --page "$PAGE_ID" --reset --json >/dev/null 2>&1 || true
  "$ORCA" set media --page "$PAGE_ID" --json >/dev/null 2>&1 || true
  if [ "$KEEP_OPEN" != "--keep-open" ]; then
    echo "==> [6/6] 关闭临时冒烟巡检标签页 ($PAGE_ID)"
    "$ORCA" tab close --page "$PAGE_ID" --json >/dev/null 2>&1 || true
  else
    echo "==> [6/6] 已传入 --keep-open，保留巡检标签页 ($PAGE_ID)"
  fi
}
trap cleanup EXIT

echo "==> [2/6] 等待页面完成加载 (load)..."
"$ORCA" wait --page "$PAGE_ID" --load load --timeout 20000 --json >/dev/null

echo "==> [3/6] 抓取精简交互控件无障碍快照 (--interactive --compact)..."
"$ORCA" snapshot --page "$PAGE_ID" --interactive --compact

echo "==> [4/6] 采集桌面端亮色模式（带 @eN 控件标注）与暗黑模式截图..."
"$ORCA" set media --page "$PAGE_ID" --color-scheme light --json >/dev/null
echo "    桌面端亮色模式（带控件编号标注）："
"$ORCA" screenshot --page "$PAGE_ID" --annotate --format png

"$ORCA" set media --page "$PAGE_ID" --color-scheme dark --reduced-motion reduce --json >/dev/null
echo "    桌面端暗黑模式（开启减弱动态效果）："
"$ORCA" screenshot --page "$PAGE_ID" --format png

echo "==> [5/6] 采集移动端响应式布局截图 (iPhone 12)..."
"$ORCA" set device --page "$PAGE_ID" --name "iPhone 12" --json >/dev/null
echo "    移动端 iPhone 12（暗黑模式）："
"$ORCA" screenshot --page "$PAGE_ID" --format png

echo "==> 冒烟巡检全部完成: $TARGET_URL"
