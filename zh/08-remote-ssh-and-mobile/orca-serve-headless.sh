#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# orca-serve-headless.sh
# 启动加固版 24 小时常驻无头 Orca 运行时服务器（`orca serve`），或在不重启现有
# 服务的前提下生成手机端 Orca Mobile 配对二维码。
# 所有参数均基于 Orca v1.4.320 (`orca serve --help` 与 `orca pair --help`) 实测核对。
#
# 用法示例：
#   ./orca-serve-headless.sh --dry-run
#   ./orca-serve-headless.sh --bind 100.64.1.20 --pairing-address 100.64.1.20
#   ./orca-serve-headless.sh --mobile-pairing --pairing-address 100.64.1.20
#   ./orca-serve-headless.sh --pair-running-mobile --relay
# ==============================================================================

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

PORT="${ORCA_SERVE_PORT:-6768}"
BIND_IP="${ORCA_SERVE_BIND:-}"
PAIRING_ADDRESS="${ORCA_PAIRING_ADDRESS:-}"
SUPERVISE="true"
MOBILE_BOOT_PAIRING="false"
PAIR_RUNNING_MOBILE="false"
USE_RELAY="false"
FORCE_START="false"
DRY_RUN="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --port)                PORT="$2"; shift 2 ;;
    --bind)                BIND_IP="$2"; shift 2 ;;
    --pairing-address)     PAIRING_ADDRESS="$2"; shift 2 ;;
    --no-supervise)        SUPERVISE="false"; shift ;;
    --mobile-pairing)      MOBILE_BOOT_PAIRING="true"; shift ;;
    --pair-running-mobile) PAIR_RUNNING_MOBILE="true"; shift ;;
    --relay)               USE_RELAY="true"; shift ;;
    --force)               FORCE_START="true"; shift ;;
    --dry-run)             DRY_RUN="true"; shift ;;
    -h|--help)
      sed -n '4,14p' "$0"
      exit 0
      ;;
    *)
      echo "未知参数: $1" >&2
      exit 1
      ;;
  esac
done

# 模式 A：对已经在运行中的 Orca 服务直接生成手机扫码配对码（零停机，不中断在跑终端）
if [[ "$PAIR_RUNNING_MOBILE" == "true" ]]; then
  PAIR_CMD=("$ORCA_BIN" pair --mobile)
  if [[ "$USE_RELAY" == "true" ]]; then
    PAIR_CMD+=(--relay)
  fi
  if [[ -n "$PAIRING_ADDRESS" ]]; then
    PAIR_CMD+=(--address "$PAIRING_ADDRESS")
  fi

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "[dry-run] 即将执行的免重启手机配对命令："
    printf '  %s' "${PAIR_CMD[@]}"
    printf '\n'
    exit 0
  fi

  exec "${PAIR_CMD[@]}"
fi

# 若未显式指定 --bind 且本机装有 Tailscale，自动优先绑定虚拟内网 IPv4 地址
if [[ -z "$BIND_IP" ]] && command -v tailscale >/dev/null 2>&1; then
  TS_IP="$(tailscale ip -4 2>/dev/null | head -n 1 || true)"
  if [[ -n "$TS_IP" ]]; then
    BIND_IP="$TS_IP"
    PAIRING_ADDRESS="${PAIRING_ADDRESS:-$TS_IP}"
    echo "已自动识别 Tailscale 虚拟内网地址: $TS_IP" >&2
  fi
fi

# macOS 纯 SSH 会话防坑：无桌面图形登录时 Electron 会中止退出，自动切换为 orcad 纯 Node 运行时
if [[ "$(uname -s)" == "Darwin" && -n "${SSH_CONNECTION:-}" && -z "${ORCA_SERVE_RUNTIME:-}" ]]; then
  export ORCA_SERVE_RUNTIME="orcad"
  echo "检测到 macOS SSH 远程会话：已自动设置 ORCA_SERVE_RUNTIME=orcad 以支持无屏幕运行。" >&2
fi

SERVE_CMD=(
  "$ORCA_BIN" serve
  --port "$PORT"
  --refuse-public
)

[[ -n "$BIND_IP" ]] && SERVE_CMD+=(--bind "$BIND_IP")
[[ -n "$PAIRING_ADDRESS" ]] && SERVE_CMD+=(--pairing-address "$PAIRING_ADDRESS")
[[ "$MOBILE_BOOT_PAIRING" == "true" ]] && SERVE_CMD+=(--mobile-pairing)

# --supervise 适用于 macOS launchd 与 Linux systemd 托管守护
if [[ "$SUPERVISE" == "true" ]]; then
  SERVE_CMD+=(--supervise)
fi

if [[ "$FORCE_START" == "true" ]]; then
  SERVE_CMD+=(--force)
fi

if [[ "$DRY_RUN" == "true" ]]; then
  echo "[dry-run] 运行时环境变量: ORCA_SERVE_RUNTIME=${ORCA_SERVE_RUNTIME:-default}"
  echo "[dry-run] 即将执行的完整启动命令："
  printf '  %s' "${SERVE_CMD[@]}"
  printf '\n'
  exit 0
fi

echo "正在启动无头 Orca 运行时服务（已强制开启 --refuse-public 拒绝公网直连）..." >&2
exec "${SERVE_CMD[@]}"
