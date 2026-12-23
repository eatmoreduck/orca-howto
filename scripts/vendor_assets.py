#!/usr/bin/env python3
"""
管理静态网站构建期所需的本地前端静态依赖（如 Mermaid 渲染脚本），
缓存至 scripts/.vendor-cache/ 并复制到输出站点，确保运行时零外部 CDN 强依赖。
"""

from __future__ import annotations

import logging
import shutil
import urllib.request
from pathlib import Path

LOGGER = logging.getLogger(__name__)

# 固定经过验证的 Mermaid 浏览器独立构建版本
MERMAID_VERSION = "11.4.1"
MERMAID_CDN_URLS = [
    f"https://cdn.jsdelivr.net/npm/mermaid@{MERMAID_VERSION}/dist/mermaid.min.js",
    f"https://unpkg.com/mermaid@{MERMAID_VERSION}/dist/mermaid.min.js",
]

VENDOR_CACHE_DIR = Path(__file__).resolve().parent / ".vendor-cache"


def ensure_mermaid_bundle(dest_dir: Path) -> Path | None:
    """下载或从本地缓存复制 mermaid.min.js 到静态站点的 assets/vendor 目录。"""
    VENDOR_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cached_file = VENDOR_CACHE_DIR / f"mermaid-{MERMAID_VERSION}.min.js"

    if not cached_file.exists() or cached_file.stat().st_size < 50_000:
        for url in MERMAID_CDN_URLS:
            try:
                LOGGER.info("正在拉取本地打包用 Mermaid 渲染库: %s", url)
                req = urllib.request.Request(
                    url, headers={"User-Agent": "orca-howto-builder/1.0"}
                )
                with urllib.request.urlopen(req, timeout=20) as resp:
                    data = resp.read()
                if len(data) >= 50_000:
                    cached_file.write_bytes(data)
                    break
            except Exception as exc:  # noqa: BLE001
                LOGGER.warning("从 %s 下载 Mermaid 失败: %s", url, exc)

    dest_dir.mkdir(parents=True, exist_ok=True)
    target = dest_dir / "mermaid.min.js"
    if cached_file.exists() and cached_file.stat().st_size >= 50_000:
        shutil.copy2(cached_file, target)
        return target

    LOGGER.warning("未能获取离线 Mermaid 包，页面将退化为代码块展示。")
    return None
