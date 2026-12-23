#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = [
#   "ebooklib>=0.18",
#   "markdown>=3.7",
#   "beautifulsoup4>=4.12.3",
#   "pillow>=10.3.0",
# ]
# ///
"""
将 Orca How-To 的 Markdown 章节与核心参考文档编译为标准离线 EPUB 电子书。
支持：
- --lang en -> orca-howto-guide.epub
- --lang zh -> orca-howto-guide.zh.epub
- 使用 Pillow 自动绘制高分辨率电子书封面、生成完整嵌套目录（TOC/NCX）并重写跨章节链接。
"""

from __future__ import annotations

import argparse
import html
import io
import posixpath
import re
from pathlib import Path

import markdown
from bs4 import BeautifulSoup
from ebooklib import epub
from PIL import Image, ImageDraw, ImageFont

CHAPTER_ORDER: list[str] = [
    "README.md",
    "LEARNING-ROADMAP.md",
    "01-quickstart-and-mental-model/README.md",
    "02-parallel-worktrees/README.md",
    "03-review-diff-and-git/README.md",
    "04-browser-and-design-mode/README.md",
    "05-orca-cli-and-skills/README.md",
    "06-multi-agent-orchestration/README.md",
    "07-orca-bots-and-automations/README.md",
    "08-remote-ssh-and-mobile/README.md",
    "09-computer-use-and-emulators/README.md",
    "10-plugins-and-extensions/README.md",
    "QUICK_REFERENCE.md",
    "CATALOG.md",
]

EPUB_CSS = """
body {
  font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "Segoe UI", Helvetica, Arial, sans-serif;
  line-height: 1.68;
  color: #0f172a;
  margin: 0;
  padding: 0 4%;
}
h1 { font-size: 1.85em; margin-top: 0.8em; margin-bottom: 0.5em; color: #0f172a; }
h2 { font-size: 1.38em; margin-top: 1.5em; border-bottom: 1px solid #cbd5e1; padding-bottom: 0.25em; }
h3 { font-size: 1.14em; margin-top: 1.2em; }
p, li { font-size: 1em; }
code {
  font-family: "SFMono-Regular", Menlo, Monaco, Consolas, monospace;
  background: #f1f5f9;
  padding: 0.12em 0.35em;
  border-radius: 4px;
  font-size: 0.88em;
}
pre {
  background: #0f172a;
  color: #f8fafc;
  padding: 0.85em 1em;
  border-radius: 8px;
  overflow-x: auto;
  font-size: 0.84em;
  line-height: 1.5;
  white-space: pre-wrap;
  word-wrap: break-word;
}
pre code {
  background: transparent;
  color: inherit;
  padding: 0;
}
blockquote {
  border-left: 4px solid #0284c7;
  background: #f8fafc;
  margin: 1em 0;
  padding: 0.6em 1em;
  color: #334155;
}
table {
  width: 100%;
  border-collapse: collapse;
  margin: 1em 0;
  font-size: 0.88em;
}
th, td {
  border: 1px solid #cbd5e1;
  padding: 0.45em 0.6em;
  text-align: left;
}
th {
  background: #f1f5f9;
  font-weight: bold;
}
.diagram-block {
  border: 1px solid #94a3b8;
  background: #f8fafc;
  border-radius: 8px;
  padding: 0.75em 1em;
  margin: 1em 0;
}
.diagram-caption {
  font-size: 0.8em;
  font-weight: bold;
  color: #0284c7;
  margin-bottom: 0.4em;
  text-transform: uppercase;
}
.diagram-block pre {
  background: #ffffff;
  color: #0f172a;
  border: 1px solid #e2e8f0;
  margin: 0;
}
"""


def generate_cover_png(lang: str) -> bytes:
    """用 Pillow 绘制简洁大气的高分辨率电子书封面 PNG。"""
    width, height = 1200, 1800
    img = Image.new("RGB", (width, height), "#0B1120")
    draw = ImageDraw.Draw(img)

    # 绘制深海渐变背景条带
    for y in range(height):
        ratio = y / height
        r = int(11 + 14 * ratio)
        g = int(17 + 45 * ratio)
        b = int(32 + 95 * ratio)
        draw.line([(0, y), (width, y)], fill=(r, g, b))

    # 顶部几何虎鲸装饰卡片
    draw.rounded_rectangle([140, 220, 340, 420], radius=44, fill="#0284C7")
    draw.ellipse([180, 270, 300, 370], fill="#F8FAFC")
    draw.ellipse([235, 290, 275, 315], fill="#0B1120")

    font_big = ImageFont.load_default(size=104)
    font_sub = ImageFont.load_default(size=40)
    font_badge = ImageFont.load_default(size=32)

    draw.text((140, 500), "ORCA HOW-TO", fill="#FFFFFF", font=font_big)
    draw.text(
        (140, 640),
        "Visual Playbook for Agentic Engineering",
        fill="#38BDF8",
        font=font_sub,
    )
    edition = "Simplified Chinese Edition (v1.4.320)" if lang == "zh" else "Global English Edition (v1.4.320)"
    draw.rounded_rectangle([140, 740, 820, 815], radius=18, outline="#38BDF8", width=3)
    draw.text((168, 758), edition, fill="#E2E8F0", font=font_badge)

    bullets = [
        "01-03  Quickstart, Parallel Worktrees & AI Diff Loop",
        "04-06  Design Mode, Orca CLI & Multi-Agent Orchestration",
        "07-08  24/7 Markdown Bots, Headless SSH & Mobile App",
        "09-10  Background Computer Use, Emulators & Plugins",
    ]
    y_pos = 960
    for line in bullets:
        draw.text((140, y_pos), line, fill="#CBD5E1", font=font_badge)
        y_pos += 72

    draw.text((140, 1580), "eatmoreduck.com  |  MIT Open Source", fill="#94A3B8", font=font_badge)

    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def slugify_heading(text: str) -> str:
    cleaned = text.strip().lower()
    cleaned = re.sub(r"[^\w\u4e00-\u9fff\s-]", "", cleaned)
    cleaned = re.sub(r"[\s]+", "-", cleaned).strip("-")
    return cleaned or "section"


def build_epub(repo_root: Path, output_file: Path, lang: str = "en") -> int:
    """按章节顺序打包生成离线 EPUB 电子书。"""
    base_dir = repo_root / "zh" if lang == "zh" else repo_root

    book = epub.EpubBook()
    book.set_identifier(f"orca-howto-playbook-{lang}-v1")
    book.set_title("Orca How-To 实战操作手册" if lang == "zh" else "Orca How-To: The Visual Playbook")
    book.set_language("zh-CN" if lang == "zh" else "en")
    book.add_author("eatmoreduck")

    # 封面
    book.set_cover("cover.png", generate_cover_png(lang))

    # 样式表
    style_item = epub.EpubItem(
        uid="style_book",
        file_name="style/book.css",
        media_type="text/css",
        content=EPUB_CSS.encode("utf-8"),
    )
    book.add_item(style_item)

    # 预先建立 Markdown 相对路径 -> EPUB xhtml 文件名的映射
    available_sources: list[str] = [rel for rel in CHAPTER_ORDER if (base_dir / rel).exists()]
    src_to_xhtml: dict[str, str] = {}
    for idx, rel in enumerate(available_sources, start=1):
        xhtml_name = f"chap_{idx:02d}.xhtml"
        src_to_xhtml[rel] = xhtml_name
        if rel.endswith("/README.md"):
            folder = rel[: -len("/README.md")]
            src_to_xhtml[folder] = xhtml_name
            src_to_xhtml[f"{folder}/"] = xhtml_name

    epub_chapters: list[epub.EpubHtml] = []
    fence_re = re.compile(r"^```([^\n`]*)\n(.*?)^```[ \t]*$", re.MULTILINE | re.DOTALL)

    for idx, rel in enumerate(available_sources, start=1):
        md_file = base_dir / rel
        raw_md = md_file.read_text(encoding="utf-8")

        # 去掉首行语言切换与 <picture> HTML logo（EPUB 已有独立封面）
        lines = raw_md.splitlines()
        if lines and lines[0].lstrip().startswith("🌐"):
            lines = lines[1:]
        cleaned_md = "\n".join(lines)
        cleaned_md = re.sub(r"<picture>.*?</picture>", "", cleaned_md, flags=re.DOTALL)

        placeholders: dict[str, str] = {}

        def _stash_code(m: re.Match[str]) -> str:
            tag = (m.group(1) or "text").strip().lower()
            code = m.group(2).rstrip()
            key = f"@@EPUB_CODE_{len(placeholders)}@@"
            if tag == "mermaid":
                caption = "架构流程图 (Mermaid Architecture)" if lang == "zh" else "Architecture Diagram (Mermaid)"
                placeholders[key] = (
                    f'<div class="diagram-block"><div class="diagram-caption">{caption}</div>'
                    f"<pre><code>{html.escape(code)}</code></pre></div>"
                )
            else:
                placeholders[key] = f"<pre><code>{html.escape(code)}</code></pre>"
            return f"\n\n{key}\n\n"

        staged_md = fence_re.sub(_stash_code, cleaned_md)
        body_html = markdown.markdown(staged_md, extensions=["tables", "sane_lists"])
        for key, val in placeholders.items():
            body_html = body_html.replace(f"<p>{key}</p>", val).replace(key, val)

        soup = BeautifulSoup(body_html, "html.parser")

        # 移除外部 shields.io 徽章图片，避免离线阅读器加载远程外链报错
        for img_tag in list(soup.find_all("img")):
            src_val = img_tag.get("src", "")
            if src_val.startswith(("http://", "https://")) or src_val.endswith(".svg"):
                img_tag.decompose()

        chapter_title = rel
        used_ids: dict[str, int] = {}
        for h in soup.find_all(["h1", "h2", "h3", "h4"]):
            txt = h.get_text(" ", strip=True)
            if h.name == "h1" and txt:
                chapter_title = txt
            sid = slugify_heading(txt)
            cnt = used_ids.get(sid, 0)
            used_ids[sid] = cnt + 1
            h["id"] = sid if cnt == 0 else f"{sid}-{cnt}"

        if rel.split("/")[0][:2].isdigit():
            num = rel.split("-")[0]
            if not chapter_title.startswith(num):
                chapter_title = f"{num}. {chapter_title}"

        # 重写内部章节交叉引用
        cur_dir = posixpath.dirname(rel)
        for a_tag in soup.find_all("a"):
            href = a_tag.get("href", "")
            if not href or href.startswith(("http://", "https://", "mailto:", "#")):
                continue
            path_part, sep, frag = href.partition("#")
            norm = posixpath.normpath(posixpath.join(cur_dir, path_part)) if path_part else rel
            if norm in src_to_xhtml:
                a_tag["href"] = f"{src_to_xhtml[norm]}{sep}{frag}"
            else:
                repo_prefix = f"zh/{norm}" if lang == "zh" and not norm.startswith("..") else norm.lstrip("./")
                a_tag["href"] = f"https://github.com/eatmoreduck/orca-howto/blob/master/{repo_prefix}"

        xhtml_filename = src_to_xhtml[rel]
        c_item = epub.EpubHtml(
            title=chapter_title,
            file_name=xhtml_filename,
            lang="zh-CN" if lang == "zh" else "en",
        )
        c_item.content = f"<div>{soup}</div>".encode("utf-8")
        c_item.add_item(style_item)
        book.add_item(c_item)
        epub_chapters.append(c_item)

    book.toc = tuple(epub_chapters)
    book.add_item(epub.EpubNcx())
    book.add_item(epub.EpubNav())
    book.spine = ["nav", *epub_chapters]

    output_file.parent.mkdir(parents=True, exist_ok=True)
    epub.write_epub(str(output_file), book)
    return len(epub_chapters)


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="构建 Orca How-To 离线 EPUB 电子书")
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="仓库根目录路径",
    )
    parser.add_argument(
        "--lang",
        choices=["en", "zh"],
        default="en",
        help="构建语言（en 或 zh）",
    )
    parser.add_argument(
        "--output",
        "-o",
        type=Path,
        default=None,
        help="输出 EPUB 文件路径",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    repo_root = args.root.resolve()
    default_name = "orca-howto-guide.zh.epub" if args.lang == "zh" else "orca-howto-guide.epub"
    out_path = args.output if args.output else (repo_root / default_name)
    if not out_path.is_absolute():
        out_path = repo_root / out_path

    chapter_count = build_epub(repo_root, out_path, lang=args.lang)
    print(f"✅ EPUB built at {out_path} ({chapter_count} chapters, lang={args.lang})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
