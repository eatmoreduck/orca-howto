#!/usr/bin/env bash
# resolve-orca-cli.sh
# 严格遵循官方优先级的 Orca CLI 跨平台解析与幂等健康检查脚本。
#
# 用法：
#   1. 在其他脚本中引入：
#      source ./resolve-orca-cli.sh
#      ORCA_BIN="$(resolve_orca_cli)"
#      "$ORCA_BIN" worktree list --json
#
#   2. 直接运行：
#      ./resolve-orca-cli.sh           # 输出解析出的可执行文件名或绝对路径
#      ./resolve-orca-cli.sh --check   # 解析 CLI 并对运行时执行带退避重试的健康检查

set -euo pipefail

resolve_orca_cli() {
  local candidate=""

  # 1. 优先采用 Orca 托管会话（WSL、Agent 聊天、内置终端）注入的环境变量
  if [[ -n "${ORCA_CLI_COMMAND:-}" ]]; then
    candidate="$ORCA_CLI_COMMAND"
    if ! command -v "$candidate" >/dev/null 2>&1 && [[ ! -x "$candidate" ]]; then
      echo "错误：已设置 ORCA_CLI_COMMAND='$candidate'，但当前环境无法执行该文件。" >&2
      echo "提示：若在受沙箱限制的 Agent 中运行，请申请提权后重试；切勿静默降级到其他可执行文件。" >&2
      return 1
    fi
    printf '%s\n' "$candidate"
    return 0
  fi

  # 2. Orca 本地源码开发检出环境（执行 `pnpm build:cli` 后）
  if [[ -n "${ORCA_DEV_REPO_ROOT:-}" ]]; then
    if [[ -x "${ORCA_DEV_REPO_ROOT}/config/scripts/orca-dev.mjs" ]]; then
      printf '%s\n' "${ORCA_DEV_REPO_ROOT}/config/scripts/orca-dev.mjs"
      return 0
    fi
    if command -v orca-dev >/dev/null 2>&1; then
      printf '%s\n' "orca-dev"
      return 0
    fi
    echo "错误：检测到 ORCA_DEV_REPO_ROOT，但未找到可执行的 config/scripts/orca-dev.mjs 或 orca-dev。" >&2
    return 1
  fi

  # 3. Linux 非 Orca 托管外部终端：严禁直接运行裸 `orca`（/usr/bin/orca 通常为 GNOME 屏幕阅读器）
  if [[ "$(uname -s)" == "Linux" && -z "${ORCA_TERMINAL_HANDLE:-}" ]]; then
    if command -v orca-ide >/dev/null 2>&1; then
      printf '%s\n' "orca-ide"
      return 0
    fi
    echo "错误：在 Linux 外部终端中必须安装并使用 'orca-ide'（已拒绝调用裸 'orca' 以免误唤醒 GNOME 屏幕阅读器）。" >&2
    return 1
  fi

  # 4. macOS、Windows (Git Bash / MSYS) 或托管终端中的默认正式版命令
  if command -v orca >/dev/null 2>&1; then
    printf '%s\n' "orca"
    return 0
  fi

  echo "错误：在 PATH 中未找到 Orca CLI。" >&2
  return 1
}

orca_health_check() {
  local orca_bin="$1"
  local max_attempts="${2:-4}"
  local attempt=1
  local output=""
  local rc=0

  while (( attempt <= max_attempts )); do
    set +e
    output=$("$orca_bin" status --json 2>&1)
    rc=$?
    set -e

    if (( rc == 0 )); then
      printf '%s\n' "$output"
      return 0
    fi

    # 遭遇沙箱权限拦截时立即报告并退出，绝不盲目重试或调用 `orca open`
    if [[ "$output" == *"runtime_access_denied"* ]]; then
      echo "错误：沙箱拦截了访问 Orca 运行时的连接（runtime_access_denied）。" >&2
      echo "处理建议：请在 Agent 中使用提权模式重新执行，切勿运行 'orca open' 或重启 Orca。" >&2
      printf '%s\n' "$output" >&2
      return 1
    fi

    # 遇到瞬态 runtime_unavailable（如热重启或繁忙）时退避等待，不调用 `orca open` 抢夺屏幕焦点
    if [[ "$output" == *"runtime_unavailable"* && $attempt -lt $max_attempts ]]; then
      echo "提示：Orca 运行时暂时忙碌或正在重启（第 ${attempt}/${max_attempts} 次检查），等待 2 秒后重试..." >&2
      sleep 2
      (( attempt++ ))
      continue
    fi

    echo "错误：Orca 状态检查失败（退出码 $rc）。仅当确认客户端未启动时，再运行 '$orca_bin open'。" >&2
    printf '%s\n' "$output" >&2
    return "$rc"
  done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  RESOLVED_BIN="$(resolve_orca_cli)"
  if [[ "${1:-}" == "--check" ]]; then
    echo "已解析 Orca CLI: $RESOLVED_BIN" >&2
    orca_health_check "$RESOLVED_BIN"
  else
    printf '%s\n' "$RESOLVED_BIN"
  fi
fi
