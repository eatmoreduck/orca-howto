#!/usr/bin/env bash
# mobile-emulator-smoke.sh
# 基于 `orca emulator` 的移动端模拟器（iOS Simulator / Android Emulator）自动化冒烟验收脚本。
# 全程使用左上角为原点的 `0..1` 归一化坐标，一套脚本即可跨不同屏幕分辨率与像素密度复用。
#
# 用法：
#   chmod +x mobile-emulator-smoke.sh
#   ./mobile-emulator-smoke.sh "<设备名称、UDID 或 adb 序列号>" [点击X坐标] [点击Y坐标] [测试输入文本]
#
# 示例：
#   ./mobile-emulator-smoke.sh "iPhone 16 Pro" 0.5 0.35 "qa-smoke@example.com"
#   ./mobile-emulator-smoke.sh "emulator-5554" 0.5 0.40 "qa-smoke@example.com"

set -euo pipefail

DEVICE_SELECTOR="${1:-}"
TAP_X="${2:-0.5}"
TAP_Y="${3:-0.35}"
SAMPLE_TEXT="${4:-qa-smoke@example.com}"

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

echo "==> [1/6] 查看当前 Worktree 已挂载的模拟器会话..."
"$ORCA_BIN" emulator list --json

if [[ -z "$DEVICE_SELECTOR" ]]; then
  echo "==> 当前主机可用的 iOS Simulator 与 Android AVD / 真机列表："
  "$ORCA_BIN" emulator devices --json
  echo "提示：传入设备名称、UDID 或 adb 序列号（如 \"iPhone 16 Pro\" 或 \"emulator-5554\"）即可执行冒烟测试。"
  exit 0
fi

# 脚本退出时自动停止 helper 流服务，避免持续占用模拟器句柄（模拟器本身保持开机状态）。
cleanup() {
  echo "==> [清理] 停止 ${DEVICE_SELECTOR} 的 helper 会话（设备保持开机状态）..."
  "$ORCA_BIN" emulator kill --device "$DEVICE_SELECTOR" --json >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "==> [2/6] 将目标设备挂载为当前 Worktree 活跃会话：${DEVICE_SELECTOR}..."
"$ORCA_BIN" emulator attach "$DEVICE_SELECTOR" --json

echo "==> [3/6] 抓取归一化 0..1 移动端无障碍节点树..."
"$ORCA_BIN" emulator ax --json

echo "==> [4/6] 点击归一化坐标 (${TAP_X}, ${TAP_Y}) 并输入测试文本..."
"$ORCA_BIN" emulator tap "$TAP_X" "$TAP_Y" --json
"$ORCA_BIN" emulator type "$SAMPLE_TEXT" --json

echo "==> [5/6] 旋转至横屏再切回竖屏，验收自适应布局稳定性..."
"$ORCA_BIN" emulator rotate landscape_left --json
"$ORCA_BIN" emulator rotate portrait --json

echo "==> [6/6] 横竖屏往返切换后再次读取无障碍节点树确认界面正常..."
"$ORCA_BIN" emulator ax --json

echo "移动端模拟器冒烟验收完成。"
