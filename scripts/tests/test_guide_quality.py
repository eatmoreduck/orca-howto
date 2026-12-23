"""
Orca How-To 文档质量门禁与双语静态站 / 离线 EPUB 构建单元测试套件。
运行方式：uv run --project scripts --extra dev pytest scripts/tests/ -v
"""

from __future__ import annotations

import sys
import zipfile
from pathlib import Path

SCRIPTS_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = SCRIPTS_DIR.parent
sys.path.insert(0, str(SCRIPTS_DIR))

from build_epub import build_epub  # noqa: E402
from build_website import build_site  # noqa: E402
from check_bilingual_sync import EXPECTED_CHAPTERS, check_bilingual_sync  # noqa: E402
from check_links import check_internal_links  # noqa: E402
from check_mermaid import check_code_and_mermaid  # noqa: E402


def test_bilingual_directory_and_file_symmetry() -> None:
    """校验根目录（EN）与 zh/（ZH）全部顶层文档、10 大章节与模板文件 1:1 对称。"""
    errors = check_bilingual_sync(REPO_ROOT)
    assert errors == [], "双语镜像不对称:\n" + "\n".join(errors)


def test_internal_links_and_assets_exist() -> None:
    """校验全仓所有 Markdown 相对路径链接与图片引用零死链。"""
    errors = check_internal_links(REPO_ROOT)
    assert errors == [], "发现失效的内部链接:\n" + "\n".join(errors)


def test_code_fences_and_mermaid_syntax() -> None:
    """校验所有代码块均闭合且带语言标签，且 Mermaid 图表符合安全渲染规范。"""
    errors = check_code_and_mermaid(REPO_ROOT)
    assert errors == [], "代码块或 Mermaid 语法违规:\n" + "\n".join(errors)


def test_companion_interactive_skills_exist() -> None:
    """校验仓库内置的交互式伴读 Skills 存在且包含 YAML frontmatter。"""
    for skill_name in ("self-assessment", "lesson-quiz"):
        skill_path = REPO_ROOT / ".agents" / "skills" / skill_name / "SKILL.md"
        assert skill_path.is_file(), f"缺少伴读 Skill: {skill_path}"
        content = skill_path.read_text(encoding="utf-8")
        assert content.startswith("---\n"), f"{skill_path} 缺少 YAML frontmatter"


def test_build_bilingual_static_website(tmp_path: Path) -> None:
    """验证静态电子书网站构建器同时生成英文根站、中文镜像站、搜索索引与子路径 canonical。"""
    out_site = tmp_path / "site"
    counts = build_site(
        REPO_ROOT,
        out_site,
        langs=["en", "zh"],
        base_url="https://www.eatmoreduck.com/orca-howto",
    )
    assert counts["en"] >= 15
    assert counts["zh"] == counts["en"]

    assert (out_site / "index.html").is_file()
    assert (out_site / "zh" / "index.html").is_file()
    assert (out_site / "assets" / "site.css").is_file()
    assert (out_site / "assets" / "site.js").is_file()
    assert (out_site / "assets" / "search-index-en.json").is_file()
    assert (out_site / "assets" / "search-index-zh.json").is_file()

    for slug in EXPECTED_CHAPTERS:
        en_chap = out_site / slug / "index.html"
        zh_chap = out_site / "zh" / slug / "index.html"
        assert en_chap.is_file(), f"缺少英文编译页面: {en_chap}"
        assert zh_chap.is_file(), f"缺少中文编译页面: {zh_chap}"

    # 校验编译产物内全部 HTML 相对超链接与静态资源 100% 可达
    from bs4 import BeautifulSoup

    broken: list[str] = []
    for hf in sorted(out_site.rglob("*.html")):
        soup = BeautifulSoup(hf.read_text(encoding="utf-8"), "html.parser")
        for tag in soup.find_all(["a", "link", "script", "img", "source"]):
            attr = "href" if tag.name in ("a", "link") else "srcset" if tag.name == "source" else "src"
            val = tag.get(attr)
            if not val or val.startswith(("http://", "https://", "mailto:", "#", "data:", "javascript:")):
                continue
            if tag.name == "link" and tag.get("rel") == ["canonical"]:
                continue
            path_part = val.split("#", 1)[0].split("?", 1)[0]
            if not path_part:
                continue
            target = (hf.parent / path_part).resolve()
            if target.is_dir():
                target = target / "index.html"
            if not target.exists():
                broken.append(f"{hf.relative_to(out_site)} -> {val}")
    assert broken == [], "编译后的 HTML 存在死链:\n" + "\n".join(broken)


def test_build_bilingual_epub_editions(tmp_path: Path) -> None:
    """验证英文与中文离线 EPUB 电子书均可完整生成且包含全部 14 个核心章节文档。"""
    for lang in ("en", "zh"):
        epub_path = tmp_path / f"orca-howto-{lang}.epub"
        count = build_epub(REPO_ROOT, epub_path, lang=lang)
        assert count == 14
        assert epub_path.is_file()
        assert epub_path.stat().st_size > 20_000

        with zipfile.ZipFile(epub_path, "r") as zf:
            names = set(zf.namelist())
            assert "mimetype" in names
            assert any(n.endswith("chap_01.xhtml") for n in names)
            assert any(n.endswith("chap_14.xhtml") for n in names)
