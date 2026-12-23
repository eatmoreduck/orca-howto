#!/usr/bin/env python3
"""
检查仓库内所有公开 Markdown 文档中的内部相对链接与图片引用是否真实存在。
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

SKIP_TOP_DIRS = {
    ".git",
    ".venv",
    "venv",
    "site",
    "dist",
    "build",
    "contexts",
    "scripts",
    "node_modules",
}

FENCE_RE = re.compile(r"^```.*?^```[ \t]*$", re.MULTILINE | re.DOTALL)
INLINE_CODE_RE = re.compile(r"`[^`\n]+`")
MD_LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
HTML_SRC_RE = re.compile(r'(?:src|srcset)=["\']([^"\']+)["\']')


def iter_public_markdown_files(repo_root: Path) -> list[Path]:
    """枚举仓库内所有公开 Markdown 文档（跳过构建产物与私有上下文目录）。"""
    results: list[Path] = []
    for path in sorted(repo_root.rglob("*.md")):
        rel_parts = path.relative_to(repo_root).parts
        if rel_parts[0] in SKIP_TOP_DIRS:
            continue
        results.append(path)
    return results


def check_internal_links(repo_root: Path) -> list[str]:
    """验证所有 Markdown 相对路径文件与图片资源是否存在。"""
    errors: list[str] = []
    for md_file in iter_public_markdown_files(repo_root):
        raw = md_file.read_text(encoding="utf-8")
        # 剥离代码块与行内代码，防止误检示例代码中的占位链接
        stripped = FENCE_RE.sub("", raw)
        stripped = INLINE_CODE_RE.sub("", stripped)

        targets: list[str] = []
        targets.extend(m.group(1) for m in MD_LINK_RE.finditer(stripped))
        targets.extend(m.group(1) for m in HTML_SRC_RE.finditer(stripped))

        rel_md = md_file.relative_to(repo_root)
        for target in targets:
            clean = target.strip().strip("<>")
            if not clean or clean.startswith(
                ("http://", "https://", "mailto:", "#", "data:", "conversation://", "file://")
            ):
                continue
            path_part, _, _frag = clean.partition("#")
            if not path_part:
                continue
            resolved = (md_file.parent / path_part).resolve()
            if not resolved.exists():
                errors.append(f"{rel_md}: 内部链接目标不存在 -> '{target}'")

    return errors


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    errs = check_internal_links(root)
    if errs:
        for e in errs:
            print(f"❌ {e}", file=sys.stderr)
        return 1
    print("✅ 全仓内部相对链接与媒体资源检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
