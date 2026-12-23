#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = [
#   "markdown>=3.7",
#   "pygments>=2.18.0",
#   "beautifulsoup4>=4.12.3",
#   "jinja2>=3.1.4",
# ]
# ///
"""
将仓库内的中英双语 Markdown 章节与配套模板一键编译为纯静态电子书网站（site/）。
支持：
- 同时构建英文站（site/）与中文镜像站（site/zh/），或通过 --lang 单独构建
- 同章节一键 EN / 简体中文 无缝切换
- 章节配套模板（.sh / .yaml / .json / .md）独立代码高亮预览页与原文件下载
- 本地打包 Mermaid 客户端暗黑/亮色自适应渲染、全文搜索索引与 --base-url 部署支持
"""

from __future__ import annotations

import argparse
import html
import json
import logging
import os
import posixpath
import re
import shutil
import sys
from dataclasses import dataclass, field
from pathlib import Path

import markdown
from bs4 import BeautifulSoup
from jinja2 import Environment, FileSystemLoader, select_autoescape
from pygments import highlight
from pygments.formatters import HtmlFormatter
from pygments.lexers import TextLexer, get_lexer_by_name, guess_lexer_for_filename

sys.path.insert(0, str(Path(__file__).resolve().parent))
from vendor_assets import ensure_mermaid_bundle  # noqa: E402

LOGGER = logging.getLogger("build_website")

REPO_URL = "https://github.com/eatmoreduck/orca-howto"
DEFAULT_BRANCH = "master"

TOP_LEVEL_PAGES: list[tuple[str, str, str, str]] = [
    ("README.md", "index.html", "Welcome & Overview", "指南首页与总览"),
    ("LEARNING-ROADMAP.md", "learning-roadmap.html", "Learning Roadmap", "学习路线图"),
    ("QUICK_REFERENCE.md", "quick-reference.html", "Quick Reference", "一页速查表"),
    ("CATALOG.md", "catalog.html", "Template Catalog", "可复制模板目录"),
    ("STYLE_GUIDE.md", "style-guide.html", "Style Guide", "写作与排版规范"),
]

CHAPTER_DIRS: list[tuple[str, str, str]] = [
    ("01-quickstart-and-mental-model", "Quickstart & Mental Model", "快速上手与核心心智模型"),
    ("02-parallel-worktrees", "Parallel Worktrees", "并行 Worktree 与隔离开发"),
    ("03-review-diff-and-git", "Review AI Diff & Git", "AI Diff 评审与 Git 闭环"),
    ("04-browser-and-design-mode", "Browser & Design Mode", "内置浏览器与 Design Mode"),
    ("05-orca-cli-and-skills", "Orca CLI & Skills", "Orca CLI 与内置 Skills"),
    ("06-multi-agent-orchestration", "Multi-Agent Orchestration", "多智能体编排"),
    ("07-orca-bots-and-automations", "Orca Bots & Automations", "Orca Bots 与定时自动化"),
    ("08-remote-ssh-and-mobile", "Remote, SSH & Mobile", "远程运行、SSH 与手机协同"),
    ("09-computer-use-and-emulators", "Computer Use & Emulators", "后台桌面操控与模拟器"),
    ("10-plugins-and-extensions", "Plugins & MCP Extensions", "插件开发与 MCP 扩展"),
]

ALERT_RE = re.compile(r"^\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s*(.*)$", re.DOTALL)
ALERT_TITLES = {
    "en": {
        "NOTE": "Note",
        "TIP": "Tip",
        "IMPORTANT": "Important",
        "WARNING": "Warning",
        "CAUTION": "Caution",
    },
    "zh": {
        "NOTE": "说明",
        "TIP": "技巧",
        "IMPORTANT": "重要提示",
        "WARNING": "注意",
        "CAUTION": "高危警示",
    },
}


@dataclass
class PageEntry:
    lang: str
    src_rel: str  # 相对于仓库根目录的路径，如 "01-.../README.md" 或 "zh/01-.../README.md"
    out_rel: str  # 相对于 site/ 的输出路径，如 "01-.../index.html" 或 "zh/01-.../index.html"
    nav_title: str
    kind: str  # "overview" | "chapter" | "template"
    chapter_slug: str | None = None
    chapter_num: str | None = None
    is_raw_template: bool = False
    raw_copy_rel: str | None = None


def slugify_heading(text: str) -> str:
    """生成兼容中英文与 GitHub 风格的标题锚点 ID。"""
    cleaned = text.strip().lower()
    cleaned = re.sub(r"[^\w\u4e00-\u9fff\s-]", "", cleaned)
    cleaned = re.sub(r"[\s]+", "-", cleaned).strip("-")
    return cleaned or "section"


def rel_href(from_out_rel: str, to_out_rel: str) -> str:
    """计算静态页面之间的相对 URL，确保挂载在任意子路径或根域名均可零配置跳转。"""
    from_dir = posixpath.dirname(from_out_rel) or "."
    rel = posixpath.relpath(to_out_rel, start=from_dir)
    if rel.endswith("/index.html"):
        return rel[: -len("index.html")]
    if rel == "index.html":
        return "./"
    return rel


def collect_pages_for_lang(repo_root: Path, lang: str) -> tuple[list[PageEntry], dict[str, str]]:
    """收集指定语言下的所有页面条目，以及源文件相对路径到输出 HTML 相对路径的映射表。"""
    lang_root = repo_root / "zh" if lang == "zh" else repo_root
    out_prefix = "zh/" if lang == "zh" else ""
    src_prefix = "zh/" if lang == "zh" else ""

    entries: list[PageEntry] = []
    src_to_out: dict[str, str] = {}

    for filename, out_name, en_title, zh_title in TOP_LEVEL_PAGES:
        f_path = lang_root / filename
        if not f_path.exists():
            continue
        s_rel = f"{src_prefix}{filename}"
        o_rel = f"{out_prefix}{out_name}"
        entries.append(
            PageEntry(
                lang=lang,
                src_rel=s_rel,
                out_rel=o_rel,
                nav_title=zh_title if lang == "zh" else en_title,
                kind="overview",
            )
        )
        src_to_out[s_rel] = o_rel

    for slug, en_title, zh_title in CHAPTER_DIRS:
        ch_dir = lang_root / slug
        readme_path = ch_dir / "README.md"
        if not readme_path.exists():
            continue
        num = slug.split("-", 1)[0]
        s_rel = f"{src_prefix}{slug}/README.md"
        o_rel = f"{out_prefix}{slug}/index.html"
        entries.append(
            PageEntry(
                lang=lang,
                src_rel=s_rel,
                out_rel=o_rel,
                nav_title=zh_title if lang == "zh" else en_title,
                kind="chapter",
                chapter_slug=slug,
                chapter_num=num,
            )
        )
        src_to_out[s_rel] = o_rel
        # 支持目录末尾斜杠引用映射
        src_to_out[f"{src_prefix}{slug}"] = o_rel
        src_to_out[f"{src_prefix}{slug}/"] = o_rel

        # 收集同章节目录下的配套可复制模板文件
        for child in sorted(ch_dir.iterdir()):
            if not child.is_file() or child.name == "README.md" or child.name.startswith("."):
                continue
            t_s_rel = f"{src_prefix}{slug}/{child.name}"
            if child.suffix.lower() == ".md" and child.name not in {"SOUL.md", "MEMORY.md"}:
                t_o_rel = f"{out_prefix}{slug}/{child.stem}.html"
                is_raw = False
            else:
                t_o_rel = f"{out_prefix}{slug}/{child.name}.html"
                is_raw = True
            raw_rel = f"{out_prefix}{slug}/raw/{child.name}"
            entries.append(
                PageEntry(
                    lang=lang,
                    src_rel=t_s_rel,
                    out_rel=t_o_rel,
                    nav_title=child.name,
                    kind="template",
                    chapter_slug=slug,
                    chapter_num=num,
                    is_raw_template=is_raw,
                    raw_copy_rel=raw_rel,
                )
            )
            src_to_out[t_s_rel] = t_o_rel

    return entries, src_to_out


def strip_lang_switch_banner(md_text: str) -> str:
    """移除仅供 GitHub 原生阅读使用的首行 🌐 语言切换栏（网页顶栏已内置切换按钮）。"""
    lines = md_text.splitlines()
    if lines and lines[0].lstrip().startswith("🌐"):
        lines = lines[1:]
        while lines and not lines[0].strip():
            lines = lines[1:]
    return "\n".join(lines)


def highlight_code_html(code: str, lang_tag: str, lang_ui: str) -> str:
    """渲染带顶部语言栏、Copy 按钮与 Pygments 语法高亮的代码块（或 Mermaid 容器）。"""
    clean_tag = (lang_tag or "text").strip().lower()
    if clean_tag == "mermaid":
        escaped_src = html.escape(code.strip(), quote=True)
        escaped_body = html.escape(code.strip())
        return (
            f'<div class="mermaid-box" data-mermaid-src="{escaped_src}">'
            f"<pre>{escaped_body}</pre></div>"
        )

    try:
        lexer = get_lexer_by_name(clean_tag, stripall=False)
    except Exception:  # noqa: BLE001
        lexer = TextLexer(stripall=False)

    formatter = HtmlFormatter(nowrap=True)
    highlighted = highlight(code, lexer, formatter)
    copy_label = "复制" if lang_ui == "zh" else "Copy"
    return (
        f'<div class="code-block-wrap">'
        f'<div class="code-block-header"><span>{html.escape(clean_tag)}</span>'
        f'<button type="button" class="copy-code-btn">{copy_label}</button></div>'
        f'<pre class="highlight"><code>{highlighted}</code></pre>'
        f"</div>"
    )


def render_markdown_to_html(
    md_text: str,
    entry: PageEntry,
    global_src_to_out: dict[str, str],
) -> tuple[str, str, list[dict[str, object]], str]:
    """将 Markdown 转换为增强后的 HTML，返回 (html, h1_title, toc_items, plain_text)。"""
    cleaned_md = strip_lang_switch_banner(md_text)

    # 先提取围栏代码块交由 Pygments / Mermaid 定制渲染，避免 markdown 库破坏特殊字符
    placeholders: dict[str, str] = {}
    fence_re = re.compile(r"^```([^\n`]*)\n(.*?)^```[ \t]*$", re.MULTILINE | re.DOTALL)

    def _replace_fence(match: re.Match[str]) -> str:
        tag = match.group(1).strip()
        body = match.group(2)
        key = f"@@ORCA_CODE_BLOCK_{len(placeholders)}@@"
        placeholders[key] = highlight_code_html(body, tag, entry.lang)
        return f"\n\n{key}\n\n"

    staged_md = fence_re.sub(_replace_fence, cleaned_md)

    raw_html = markdown.markdown(
        staged_md,
        extensions=["tables", "sane_lists", "attr_list"],
        output_format="html5",
    )

    for key, rendered_block in placeholders.items():
        raw_html = raw_html.replace(f"<p>{key}</p>", rendered_block).replace(key, rendered_block)

    soup = BeautifulSoup(raw_html, "html.parser")

    # 转换 GitHub 风格 Alerts (> [!TIP] ...)
    for bq in list(soup.find_all("blockquote")):
        first_p = bq.find("p")
        if not first_p:
            continue
        raw_p_text = first_p.get_text()
        m = ALERT_RE.match(raw_p_text)
        if not m:
            continue
        kind = m.group(1).upper()
        # 移除 [!KIND] 标记文本
        first_child = next(iter(first_p.children), None)
        if isinstance(first_child, str):
            new_first = re.sub(r"^\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s*\n?", "", first_child)
            first_child.replace_with(new_first)
        alert_div = soup.new_tag("div", attrs={"class": f"gh-alert gh-alert-{kind.lower()}"})
        title_div = soup.new_tag("div", attrs={"class": "gh-alert-title"})
        title_div.string = ALERT_TITLES.get(entry.lang, ALERT_TITLES["en"])[kind]
        alert_div.append(title_div)
        for child in list(bq.children):
            alert_div.append(child.extract())
        bq.replace_with(alert_div)

    # 包裹表格以支持移动端横向滚动
    for table in list(soup.find_all("table")):
        wrap = soup.new_tag("div", attrs={"class": "table-wrap"})
        table.replace_with(wrap)
        wrap.append(table)

    # 为标题生成稳定锚点并提取右侧 TOC
    used_ids: dict[str, int] = {}
    toc_items: list[dict[str, object]] = []
    h1_title = entry.nav_title

    for h in soup.find_all(["h1", "h2", "h3", "h4"]):
        text = h.get_text(" ", strip=True)
        if h.name == "h1" and text:
            h1_title = text
        base_id = slugify_heading(text)
        count = used_ids.get(base_id, 0)
        used_ids[base_id] = count + 1
        final_id = base_id if count == 0 else f"{base_id}-{count}"
        h["id"] = final_id
        if h.name in ("h2", "h3") and text:
            toc_items.append(
                {
                    "level": 2 if h.name == "h2" else 3,
                    "id": final_id,
                    "text": text,
                }
            )
            anchor = soup.new_tag("a", href=f"#{final_id}", attrs={"class": "heading-anchor"})
            anchor.string = "#"
            h.append(anchor)

    # 重写内部相对链接与媒体资源路径
    src_dir = posixpath.dirname(entry.src_rel)
    site_root = rel_href(entry.out_rel, "index.html")
    if site_root == "./":
        site_root = ""
    elif not site_root.endswith("/"):
        site_root += "/"

    for tag in soup.find_all(["a", "img", "source"]):
        attr = "href" if tag.name == "a" else "srcset" if tag.name == "source" else "src"
        val = tag.get(attr)
        if not val or val.startswith(("http://", "https://", "mailto:", "#", "data:")):
            continue

        path_part, sep, frag = val.partition("#")
        norm_target = posixpath.normpath(posixpath.join(src_dir, path_part)) if path_part else entry.src_rel

        if tag.name in ("img", "source") or norm_target.startswith("assets/"):
            new_url = posixpath.relpath(norm_target, start=posixpath.dirname(entry.out_rel) or ".")
            tag[attr] = f"{new_url}{sep}{frag}"
            continue

        if norm_target in global_src_to_out:
            mapped_out = global_src_to_out[norm_target]
            new_href = rel_href(entry.out_rel, mapped_out)
            tag[attr] = f"{new_href}{sep}{frag}"
        elif norm_target.startswith(".agents/"):
            tag[attr] = f"{REPO_URL}/blob/{DEFAULT_BRANCH}/{norm_target}"
            tag["target"] = "_blank"
            tag["rel"] = "noopener"

    plain_text = re.sub(r"\s+", " ", soup.get_text(" ", strip=True))
    return str(soup), h1_title, toc_items, plain_text


def render_raw_template_to_html(
    raw_text: str,
    filename: str,
    entry: PageEntry,
    global_src_to_out: dict[str, str],
) -> tuple[str, str, list[dict[str, object]], str]:
    """将 .sh / .yaml / .json / SOUL.md / MEMORY.md 等可复制模板渲染为预览页。"""
    if filename.lower().endswith(".md"):
        return render_markdown_to_html(raw_text, entry, global_src_to_out)

    try:
        lexer = guess_lexer_for_filename(filename, raw_text)
        lang_tag = lexer.aliases[0] if lexer.aliases else filename.suffix.lstrip(".")
    except Exception:  # noqa: BLE001
        lang_tag = Path(filename).suffix.lstrip(".") or "text"

    title = f"{filename}"
    code_html = highlight_code_html(raw_text, lang_tag, entry.lang)
    full_html = f"<h1>{html.escape(title)}</h1>\n{code_html}"
    plain = re.sub(r"\s+", " ", raw_text)[:800]
    return full_html, title, [], plain


def build_legal_and_product_markdown(kind: str, lang: str, sponsors: dict[str, object]) -> tuple[str, str]:
    """生成独立的付费电子书产品说明页、隐私政策与服务条款 Markdown（满足 MoR 支付合规要求）。"""
    email = str(sponsors.get("support_email") or "support@eatmoreduck.com")
    checkout_url = str(sponsors.get("primary_url") or "#")

    if kind == "supporter":
        if lang == "zh":
            return (
                "离线电子书支持包 (Supporter EPUB)",
                f"""# Orca How-To 离线电子书支持包（Supporter Edition）

在线网页版与 GitHub 仓库内容遵循 MIT 协议完全免费开源。如果你希望在 Apple Books、Kindle 或平板设备上离线阅读，并支持作者持续跟进 Orca 版本更新，可购买本离线电子书支持包。

## 购买后你将立即获得（交付方式）

- **`orca-howto-guide.epub`** — 英文完整版离线 EPUB 电子书（涵盖全部 10 大章节、速查表与模板索引）
- **`orca-howto-guide.zh.epub`** — 简体中文完整版离线 EPUB 电子书
- **获取方式**：通过 Creem 安全收银台完成支付后，**结账成功页面与订单确认邮件将立即提供这 2 个 `.epub` 文件的直接下载链接**（即时数字交付，无需等待）。

## 定价说明（Pricing）

- **单次买断（One-Time Payment · Pay What You Want 随心付）**
- **最低价格（Minimum Price）**：**`$3.00 USD`**（含税一口价）
- **推荐支持价（Suggested Contribution）**：**`$5.00 USD`**

👉 **[立即前往收银台购买并下载 EPUB 电子书（$3.00 USD 起）]({checkout_url})**

## 客户支持与联系邮箱

如在下载或阅读电子书过程中遇到任何问题，请发送邮件至 **[{email}](mailto:{email})**，我们将在 24 小时内协助处理。
""",
            )
        return (
            "Supporter Offline EPUB Pack",
            f"""# Orca How-To — Supporter Offline E-Book Pack

The online web guide and GitHub repository are 100% free under the MIT License. If you want a clean offline reading experience on Apple Books, Kindle, or tablet e-readers while fueling continuous updates, grab the **Supporter Offline E-Book Pack**.

## What You Receive & How You Access It

- **`orca-howto-guide.epub`** — Full English offline EPUB e-book (all 10 progressive chapters, architecture breakdowns, quick reference, and template index).
- **`orca-howto-guide.zh.epub`** — Full Simplified Chinese offline EPUB e-book.
- **Instant Digital Delivery**: Immediately after completing checkout via Creem, you receive **instant direct download access to both `.epub` files** on your order confirmation screen and via email receipt.

## Pricing

- **Payment Model**: One-time payment with **Pay-What-You-Want** pricing (tax included).
- **Minimum Price**: **`$3.00 USD`**
- **Suggested Price**: **`$5.00 USD`**

👉 **[Buy & Download the Supporter EPUB Pack Now ($3.00 USD min)]({checkout_url})**

## Customer Support

Need help with your download, receipt, or refund request? Contact customer support directly at **[{email}](mailto:{email})**.
""",
        )

    if kind == "privacy":
        if lang == "zh":
            return (
                "隐私政策 (Privacy Policy)",
                f"""# 隐私政策（Privacy Policy）

**最后更新日期**：2026 年 12 月 23 日

本网站（**Orca How-To**，由 `eatmoreduck` 维护）致力于保护访问者与支持者的个人隐私。

## 1. 我们收集的信息
- **免费文档浏览**：本静态电子书网站不要求注册账号，不设置追踪广告 Cookie；主题偏好（亮色/暗黑模式）仅保存在你本地浏览器的 `localStorage` 中。
- **付费电子书购买**：当你购买 Supporter 离线 EPUB 电子书包时，结账与支付由我们的官方代理收单商（Merchant of Record）**Creem** 处理。Creem 会收集完成交易与税务合规所需的账单邮箱与支付信息，本站点服务器不会接触或存储你的信用卡号。

## 2. 信息用途
你的电子邮箱仅用于向你发送 `.epub` 数字电子书下载链接、购买收据及处理你的售后支持请求。

## 3. 联系方式
如有任何隐私相关疑问或数据删除请求，请联系：**[{email}](mailto:{email})**。
""",
            )
        return (
            "Privacy Policy",
            f"""# Privacy Policy

**Last Updated**: December 23, 2026

**Orca How-To** (operated by `eatmoreduck`) respects your privacy and keeps data collection to an absolute minimum.

## 1. Information We Collect
- **Browsing the Guide**: This static documentation website requires no account registration and uses no third-party advertising trackers. Display preferences (such as dark/light theme) are stored solely in your browser's local `localStorage`.
- **Paid Supporter Purchases**: Checkout and payment processing for the Supporter Offline EPUB Pack are handled by **Creem**, acting as our Merchant of Record. Creem collects your email address and billing details strictly to process payment, handle tax compliance, and deliver your digital files. We never see or store your raw payment card details.

## 2. How Information Is Used
Order information is used exclusively to deliver your downloadable `.epub` files, issue tax-compliant receipts, and respond to customer support inquiries.

## 3. Contact Us
For any privacy questions or data requests, email us at **[{email}](mailto:{email})**.
""",
        )

    # terms
    if lang == "zh":
        return (
            "服务条款 (Terms of Service)",
            f"""# 服务条款（Terms of Service）

**最后更新日期**：2026 年 12 月 23 日

欢迎访问并使用 **Orca How-To**（由 `eatmoreduck` 提供）。

## 1. 开源内容许可
本站点的在线教程文本与配置代码示例遵循 [MIT License](../LICENSE) 开源许可协议。

## 2. 付费数字产品与交付（Supporter Offline EPUB Pack）
- **产品内容与价格**：付费产品为《Orca How-To》中英双语离线 `.epub` 电子书合集，采用单次随心付定价（最低 **`$3.00 USD`**，推荐 `$5.00 USD`）。
- **交付方式**：由代理收单商（Merchant of Record）**Creem** 在付款完成后即时提供数字文件在线下载与邮件投递。

## 3. 退款与售后政策
如果你在下载或打开 `.epub` 文件时遇到无法解决的技术故障，或对购买不满意，请在购买后 **14 天内** 发送邮件至 **[{email}](mailto:{email})**，我们将为你提供全额退款协助。

## 4. 客户支持联系方式
客服联系邮箱：**[{email}](mailto:{email})**。
""",
        )
    return (
        "Terms of Service",
        f"""# Terms of Service

**Last Updated**: December 23, 2026

These Terms of Service govern your use of the **Orca How-To** website and paid digital offerings operated by `eatmoreduck`.

## 1. Open-Source Guide License
All online markdown tutorials and code templates in the public repository are licensed under the [MIT License](LICENSE).

## 2. Paid Digital Offering & Delivery
- **Offering & Price**: The **Orca How-To Supporter Offline E-Book Pack** provides downloadable English and Simplified Chinese `.epub` editions for a one-time Pay-What-You-Want contribution (**`$3.00 USD` minimum**, `$5.00 USD` suggested).
- **Merchant of Record & Access**: Orders are processed by **Creem** as our Merchant of Record. Buyers receive instant digital file downloads immediately upon payment completion.

## 3. Refund Policy
If you experience any technical issue accessing your `.epub` files or are unsatisfied with your purchase, contact us within **14 days** of purchase at **[{email}](mailto:{email})** for a full refund.

## 4. Customer Support Contact
For billing, delivery, or general support inquiries, email **[{email}](mailto:{email})**.
""",
    )


def build_site(
    repo_root: Path,
    output_dir: Path,
    langs: list[str],
    base_url: str = "",
) -> dict[str, int]:
    """执行完整的双语静态电子书网站构建流程。"""
    templates_dir = Path(__file__).resolve().parent / "website_templates"
    sponsors_path = templates_dir / "sponsors.json"
    sponsors = json.loads(sponsors_path.read_text(encoding="utf-8"))

    if output_dir.exists():
        shutil.rmtree(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    # 复制共享静态资源（品牌 Logo/配图、站点 CSS/JS 与本地 Mermaid 离线渲染库）
    assets_src = repo_root / "assets"
    assets_dst = output_dir / "assets"
    if assets_src.exists():
        shutil.copytree(assets_src, assets_dst, dirs_exist_ok=True)
    else:
        assets_dst.mkdir(parents=True, exist_ok=True)

    shutil.copy2(templates_dir / "site.css", assets_dst / "site.css")
    shutil.copy2(templates_dir / "site.js", assets_dst / "site.js")
    if (repo_root / "LICENSE").is_file():
        shutil.copy2(repo_root / "LICENSE", output_dir / "LICENSE")
    cname_val = str(sponsors.get("cname") or "").strip()
    if cname_val:
        (output_dir / "CNAME").write_text(f"{cname_val}\n", encoding="utf-8")
    mermaid_path = ensure_mermaid_bundle(assets_dst / "vendor")
    has_mermaid = mermaid_path is not None

    # 收集双语全部页面与全局路径映射（保证 EN <-> ZH 跨语言链接也能重写为站点路由）
    all_entries_by_lang: dict[str, list[PageEntry]] = {}
    global_src_to_out: dict[str, str] = {}
    for l_code in ("en", "zh"):
        entries, mapping = collect_pages_for_lang(repo_root, l_code)
        out_prefix = "zh/" if l_code == "zh" else ""
        for legal_slug in ("supporter", "privacy", "terms"):
            nav_t, _ = build_legal_and_product_markdown(legal_slug, l_code, sponsors)
            entries.append(
                PageEntry(
                    lang=l_code,
                    src_rel=f"{out_prefix}{legal_slug}.md",
                    out_rel=f"{out_prefix}{legal_slug}.html",
                    nav_title=nav_t,
                    kind="legal",
                )
            )
        all_entries_by_lang[l_code] = entries
        global_src_to_out.update(mapping)

    out_set = {e.out_rel for entries in all_entries_by_lang.values() for e in entries}

    env = Environment(
        loader=FileSystemLoader(str(templates_dir)),
        autoescape=select_autoescape(["html", "j2"]),
    )
    page_tpl = env.get_template("page.html.j2")

    normalized_base = base_url.rstrip("/")
    page_counts: dict[str, int] = {}

    for lang in langs:
        entries = all_entries_by_lang.get(lang, [])
        overview_entries = [e for e in entries if e.kind == "overview"]
        chapter_entries = [e for e in entries if e.kind == "chapter"]
        templates_by_ch: dict[str, list[PageEntry]] = {}
        for e in entries:
            if e.kind == "template" and e.chapter_slug:
                templates_by_ch.setdefault(e.chapter_slug, []).append(e)

        # 构建主阅读流顺序（首页 -> 路线图 -> 01..10 章 -> 速查表 -> 模板目录）供上下页翻页
        reading_flow: list[PageEntry] = []
        by_out = {e.out_rel: e for e in entries}
        prefix = "zh/" if lang == "zh" else ""
        for key in [f"{prefix}index.html", f"{prefix}learning-roadmap.html"]:
            if key in by_out:
                reading_flow.append(by_out[key])
        reading_flow.extend(chapter_entries)
        for key in [f"{prefix}quick-reference.html", f"{prefix}catalog.html"]:
            if key in by_out:
                reading_flow.append(by_out[key])
        flow_index = {e.out_rel: idx for idx, e in enumerate(reading_flow)}

        search_records: list[dict[str, str]] = []

        for entry in entries:
            if entry.kind == "legal":
                legal_key = Path(entry.src_rel).stem
                _, raw_content = build_legal_and_product_markdown(legal_key, lang, sponsors)
                src_file = Path(f"{legal_key}.md")
            else:
                src_file = repo_root / entry.src_rel
                raw_content = src_file.read_text(encoding="utf-8")

            raw_download_href = None
            if entry.raw_copy_rel:
                raw_dst = output_dir / entry.raw_copy_rel
                raw_dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src_file, raw_dst)
                raw_download_href = posixpath.relpath(
                    entry.raw_copy_rel, start=posixpath.dirname(entry.out_rel) or "."
                )

            if entry.kind == "template":
                content_html, h1_title, toc_items, plain_text = render_raw_template_to_html(
                    raw_content, src_file.name, entry, global_src_to_out
                )
            else:
                content_html, h1_title, toc_items, plain_text = render_markdown_to_html(
                    raw_content, entry, global_src_to_out
                )

            # 计算到站点根的相对路径（带末尾 /）
            root_rel = posixpath.relpath(".", start=posixpath.dirname(entry.out_rel) or ".")
            site_root = "./" if root_rel == "." else f"{root_rel}/"
            home_out = "zh/index.html" if lang == "zh" else "index.html"
            home_href = rel_href(entry.out_rel, home_out)
            supporter_href = rel_href(entry.out_rel, f"{prefix}supporter.html")
            privacy_href = rel_href(entry.out_rel, f"{prefix}privacy.html")
            terms_href = rel_href(entry.out_rel, f"{prefix}terms.html")

            # 计算同章节双语互跳链接
            if lang == "zh":
                counterpart = entry.out_rel[len("zh/") :]
                if counterpart not in out_set:
                    counterpart = "index.html"
            else:
                counterpart = f"zh/{entry.out_rel}"
                if counterpart not in out_set:
                    counterpart = "zh/index.html"
            alt_lang_href = rel_href(entry.out_rel, counterpart)

            # 左侧导航树结构
            nav_overview = [
                {
                    "title": ov.nav_title,
                    "href": rel_href(entry.out_rel, ov.out_rel),
                    "active": ov.out_rel == entry.out_rel,
                }
                for ov in overview_entries
            ]
            nav_chapters = []
            for ch in chapter_entries:
                ch_tpls = templates_by_ch.get(ch.chapter_slug or "", [])
                expanded = entry.chapter_slug == ch.chapter_slug
                nav_chapters.append(
                    {
                        "num": ch.chapter_num,
                        "title": ch.nav_title,
                        "href": rel_href(entry.out_rel, ch.out_rel),
                        "active": ch.out_rel == entry.out_rel,
                        "expanded": expanded,
                        "templates": [
                            {
                                "name": tp.nav_title,
                                "href": rel_href(entry.out_rel, tp.out_rel),
                                "active": tp.out_rel == entry.out_rel,
                            }
                            for tp in ch_tpls
                        ],
                    }
                )

            # 面包屑与上下页
            breadcrumb = None
            if entry.out_rel != home_out:
                if entry.kind == "template" and entry.chapter_slug:
                    parent_ch = next(
                        (c for c in chapter_entries if c.chapter_slug == entry.chapter_slug),
                        None,
                    )
                    breadcrumb = {
                        "parent_title": f"{parent_ch.chapter_num}. {parent_ch.nav_title}" if parent_ch else entry.chapter_slug,
                        "parent_href": rel_href(entry.out_rel, parent_ch.out_rel) if parent_ch else None,
                        "current": entry.nav_title,
                    }
                elif entry.kind == "chapter":
                    breadcrumb = {
                        "parent_title": None,
                        "parent_href": None,
                        "current": f"{entry.chapter_num}. {entry.nav_title}",
                    }
                else:
                    breadcrumb = {
                        "parent_title": None,
                        "parent_href": None,
                        "current": entry.nav_title,
                    }

            prev_page = None
            next_page = None
            if entry.out_rel in flow_index:
                idx = flow_index[entry.out_rel]
                if idx > 0:
                    p = reading_flow[idx - 1]
                    prev_page = {
                        "title": f"{p.chapter_num}. {p.nav_title}" if p.chapter_num else p.nav_title,
                        "href": rel_href(entry.out_rel, p.out_rel),
                    }
                if idx + 1 < len(reading_flow):
                    n = reading_flow[idx + 1]
                    next_page = {
                        "title": f"{n.chapter_num}. {n.nav_title}" if n.chapter_num else n.nav_title,
                        "href": rel_href(entry.out_rel, n.out_rel),
                    }

            canonical_url = None
            if normalized_base:
                clean_route = entry.out_rel
                if clean_route.endswith("index.html"):
                    clean_route = clean_route[: -len("index.html")]
                canonical_url = f"{normalized_base}/{clean_route}".rstrip("/") + (
                    "/" if clean_route.endswith("/") or not clean_route else ""
                )

            rendered_page = page_tpl.render(
                lang=lang,
                page_title=h1_title,
                meta_description=plain_text[:155],
                canonical_url=canonical_url,
                site_root=site_root,
                home_href=home_href,
                supporter_href=supporter_href,
                privacy_href=privacy_href,
                terms_href=terms_href,
                alt_lang_href=alt_lang_href,
                sponsors=sponsors,
                nav_overview=nav_overview,
                nav_chapters=nav_chapters,
                breadcrumb=breadcrumb,
                raw_download_href=raw_download_href,
                raw_filename=src_file.name if raw_download_href else None,
                github_blob_url=f"{REPO_URL}/blob/{DEFAULT_BRANCH}/{entry.src_rel}",
                content_html=content_html,
                toc_items=toc_items,
                prev_page=prev_page,
                next_page=next_page,
                has_mermaid_bundle=has_mermaid,
            )

            out_file = output_dir / entry.out_rel
            out_file.parent.mkdir(parents=True, exist_ok=True)
            out_file.write_text(rendered_page, encoding="utf-8")

            url_for_search = entry.out_rel
            if url_for_search.endswith("index.html"):
                url_for_search = url_for_search[: -len("index.html")]
            search_records.append(
                {
                    "title": f"{entry.chapter_num}. {h1_title}" if entry.chapter_num and entry.kind == "chapter" else h1_title,
                    "url": url_for_search,
                    "text": plain_text[:600],
                }
            )

        (assets_dst / f"search-index-{lang}.json").write_text(
            json.dumps(search_records, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        page_counts[lang] = len(entries)

    # 写入 .nojekyll 方便任何静态托管平台按原样直出
    (output_dir / ".nojekyll").write_text("", encoding="utf-8")
    return page_counts


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="构建 Orca How-To 双语静态电子书网站")
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="仓库根目录路径",
    )
    parser.add_argument(
        "--output",
        "-o",
        type=Path,
        default=Path("site"),
        help="静态站点输出目录（默认: site）",
    )
    parser.add_argument(
        "--lang",
        choices=["all", "en", "zh"],
        default="all",
        help="构建语言（默认: all，同时构建英文根站与 zh/ 中文站）",
    )
    parser.add_argument(
        "--base-url",
        default="",
        help="可选的部署基础 URL（如 https://www.eatmoreduck.com/orca-howto），用于生成 canonical 链接",
    )
    parser.add_argument("--verbose", "-v", action="store_true", help="输出详细构建日志")
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    logging.basicConfig(
        level=logging.INFO if args.verbose else logging.WARNING,
        format="[%(levelname)s] %(message)s",
    )
    repo_root = args.root.resolve()
    out_dir = args.output if args.output.is_absolute() else (repo_root / args.output)
    langs = ["en", "zh"] if args.lang == "all" else [args.lang]

    counts = build_site(repo_root, out_dir, langs=langs, base_url=args.base_url)
    summary = ", ".join(f"{k.upper()}: {v} pages" for k, v in counts.items())
    print(f"✅ Static e-book website built at {out_dir} ({summary})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
