#!/usr/bin/env bash
# plugin-dev-loop.sh
# 面向 Orca 插件开发者的端到端校验、质量门禁与本地热重载辅助脚本。
# 封装了 `orca plugin validate`、`inspect`、`types`、`check`、`test` 与 `dev watch`。
#
# 用法：
#   chmod +x plugin-dev-loop.sh
#   ./plugin-dev-loop.sh [gate|watch|validate] [插件目录] [可选的 --approve 授权指纹]
#
# 示例：
#   ./plugin-dev-loop.sh validate .
#   ./plugin-dev-loop.sh gate ./my-plugin
#   ./plugin-dev-loop.sh watch ./my-plugin
#   ./plugin-dev-loop.sh watch ./my-plugin ap1-xxxxxxxx

set -euo pipefail

MODE="${1:-gate}"
PLUGIN_DIR="${2:-.}"
APPROVE_FP="${3:-}"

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

case "$MODE" in
  validate)
    echo "==> [1/2] 校验插件目录与 orca-plugin.json 清单规范：${PLUGIN_DIR}..."
    "$ORCA_BIN" plugin validate "$PLUGIN_DIR" --json
    echo "==> [2/2] 审计插件申请的 execution 级别、权限清单与内容哈希..."
    "$ORCA_BIN" plugin inspect "$PLUGIN_DIR" --json
    ;;

  gate)
    echo "==> [1/5] 刷新插件 TypeScript 类型定义 (.orca/types/)..."
    "$ORCA_BIN" plugin types "$PLUGIN_DIR" --json
    echo "==> [2/5] 校验清单 Schema 与宿主 API 版本兼容性..."
    "$ORCA_BIN" plugin validate "$PLUGIN_DIR" --json
    echo "==> [3/5] 审计插件贡献点（Contributes）与权限边界..."
    "$ORCA_BIN" plugin inspect "$PLUGIN_DIR" --json
    echo "==> [4/5] 执行组件面板预渲染与自定义编辑器静态检查..."
    "$ORCA_BIN" plugin check "$PLUGIN_DIR" --json
    echo "==> [5/5] 运行插件内置单元测试 (orca/testing)..."
    "$ORCA_BIN" plugin test "$PLUGIN_DIR" --json
    echo "插件全部本地质量门禁校验通过！"
    ;;

  watch)
    SHOT_DIR="${PLUGIN_DIR%/}/.orca/shots"
    echo "==> 启动实时热重载监听（自动执行面板渲染检查并将截图输出至 ${SHOT_DIR}）..."
    echo "安全提示：若首次加载返回退出码 3 (approval_required)，请先向用户展示权限清单，获批后再将真实指纹作为第 3 个参数传入。"
    if [[ -n "$APPROVE_FP" ]]; then
      "$ORCA_BIN" plugin dev watch "$PLUGIN_DIR" \
        --check \
        --shot "$SHOT_DIR" \
        --approve "$APPROVE_FP" \
        --json
    else
      "$ORCA_BIN" plugin dev watch "$PLUGIN_DIR" \
        --check \
        --shot "$SHOT_DIR" \
        --json
    fi
    ;;

  *)
    echo "用法：$0 {validate|gate|watch} [插件目录] [可选的 --approve 授权指纹]" >&2
    exit 1
    ;;
esac
