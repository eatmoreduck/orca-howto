#!/usr/bin/env python3
"""
校验全仓所有公开 Markdown 文件的代码块闭合性、语言标签完整性以及 Mermaid 图表安全语法。
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_links import iter_public_markdown_files  # noqa: E402

ALLOWED_MERMAID_HEADERS = (
    "flowchart ",
    "flowchart\n",
    "graph ",
    "sequenceDiagram",
    "stateDiagram-v2",
    "stateDiagram",
    "classDiagram",
    "erDiagram",
    "xychart-beta",
)

RAW_HTML_TAG_RE = re.compile(r"<\s*(?:br|div|span|b|i|p|strong|em)\b[^>]*/?>", re.IGNORECASE)


def check_code_and_mermaid(repo_root: Path) -> list[str]:
    """检查所有公开教程 Markdown 的代码围栏标签与 Mermaid 语法规范。"""
    errors: list[str] = []

    for md_file in iter_public_markdown_files(repo_root):
        rel = md_file.relative_to(repo_root)
        # `.agents/skills/` 或章节内的 prompt 模板可能嵌套示例，同样要求围栏闭合与声明语言标签
        lines = md_file.read_text(encoding="utf-8").splitlines()
        in_fence = False
        fence_marker = ""
        fence_lang = ""
        fence_start_line = 0
        fence_body: list[str] = []

        for lineno, line in enumerate(lines, start=1):
            stripped = line.lstrip()
            m = re.match(r"^(`{3,})(.*)$", stripped)
            if not m:
                if in_fence:
                    fence_body.append(line)
                continue

            ticks, rest = m.group(1), m.group(2).strip()
            if not in_fence:
                in_fence = True
                fence_marker = ticks
                fence_lang = rest
                fence_start_line = lineno
                fence_body = []
                if not fence_lang:
                    errors.append(f"{rel}:{lineno} 代码块起始围栏缺少语言标签（如 bash/yaml/text/mermaid）")
            else:
                if len(ticks) >= len(fence_marker) and not rest:
                    # 闭合当前围栏，若为 mermaid 则校验语法
                    if fence_lang.lower() == "mermaid":
                        body_text = "\n".join(fence_body).strip()
                        if not body_text:
                            errors.append(f"{rel}:{fence_start_line} Mermaid 代码块为空")
                        else:
                            first_non_comment = ""
                            for bl in body_text.splitlines():
                                s_bl = bl.strip()
                                if s_bl and not s_bl.startswith("%%"):
                                    first_non_comment = s_bl
                                    break
                            if not any(first_non_comment.startswith(h.strip()) for h in ALLOWED_MERMAID_HEADERS):
                                errors.append(
                                    f"{rel}:{fence_start_line} 不支持的 Mermaid 图表开头: '{first_non_comment}'"
                                )
                            if RAW_HTML_TAG_RE.search(body_text):
                                errors.append(
                                    f"{rel}:{fence_start_line} Mermaid 图表内禁止包含原始 HTML 标签（如 <br/>）"
                                )
                    in_fence = False
                    fence_marker = ""
                    fence_lang = ""
                    fence_body = []
                else:
                    fence_body.append(line)

        if in_fence:
            errors.append(f"{rel}:{fence_start_line} 代码块未正常闭合")

    return errors


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    errs = check_code_and_mermaid(root)
    if errs:
        for e in errs:
            print(f"❌ {e}", file=sys.stderr)
        return 1
    print("✅ 全仓代码块语言标签、闭合性与 Mermaid 安全语法检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
