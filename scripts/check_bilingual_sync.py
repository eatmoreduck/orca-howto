#!/usr/bin/env python3
"""
校验根目录（English）与 zh/（简体中文）章节、模板文件与语言切换栏的 1:1 镜像对称性。
"""

from __future__ import annotations

import sys
from pathlib import Path

EXPECTED_TOP_DOCS = [
    "README.md",
    "LEARNING-ROADMAP.md",
    "QUICK_REFERENCE.md",
    "CATALOG.md",
    "STYLE_GUIDE.md",
]

EXPECTED_CHAPTERS = [
    "01-quickstart-and-mental-model",
    "02-parallel-worktrees",
    "03-review-diff-and-git",
    "04-browser-and-design-mode",
    "05-orca-cli-and-skills",
    "06-multi-agent-orchestration",
    "07-orca-bots-and-automations",
    "08-remote-ssh-and-mobile",
    "09-computer-use-and-emulators",
    "10-plugins-and-extensions",
]


def check_bilingual_sync(repo_root: Path) -> list[str]:
    """返回所有不对称或缺失的双语结构错误列表（空列表表示 100% 通过）。"""
    errors: list[str] = []
    zh_root = repo_root / "zh"
    if not zh_root.is_dir():
        return ["缺少 zh/ 中文镜像根目录"]

    # 1. 校验顶层文档对称性与首行语言切换栏
    for doc in EXPECTED_TOP_DOCS:
        en_file = repo_root / doc
        zh_file = zh_root / doc
        if not en_file.is_file():
            errors.append(f"缺少根目录英文顶层文档: {doc}")
        else:
            first_line = en_file.read_text(encoding="utf-8").splitlines()[0] if en_file.stat().st_size else ""
            if not first_line.lstrip().startswith("🌐"):
                errors.append(f"{doc} 首行缺少 🌐 双语切换栏")

        if not zh_file.is_file():
            errors.append(f"缺少中文顶层文档: zh/{doc}")
        else:
            first_line = zh_file.read_text(encoding="utf-8").splitlines()[0] if zh_file.stat().st_size else ""
            if not first_line.lstrip().startswith("🌐"):
                errors.append(f"zh/{doc} 首行缺少 🌐 双语切换栏")

    # 2. 校验 10 大章节目录及内部所有模板文件 1:1 对称
    for slug in EXPECTED_CHAPTERS:
        en_dir = repo_root / slug
        zh_dir = zh_root / slug
        if not en_dir.is_dir():
            errors.append(f"缺少英文章节目录: {slug}/")
            continue
        if not zh_dir.is_dir():
            errors.append(f"缺少中文章节目录: zh/{slug}/")
            continue

        en_files = {p.name for p in en_dir.iterdir() if p.is_file() and not p.name.startswith(".")}
        zh_files = {p.name for p in zh_dir.iterdir() if p.is_file() and not p.name.startswith(".")}

        if "README.md" not in en_files:
            errors.append(f"缺少 {slug}/README.md")
        if "README.md" not in zh_files:
            errors.append(f"缺少 zh/{slug}/README.md")

        only_en = sorted(en_files - zh_files)
        only_zh = sorted(zh_files - en_files)
        if only_en:
            errors.append(f"{slug}/ 中存在仅英文有而 zh/{slug}/ 缺失的文件: {only_en}")
        if only_zh:
            errors.append(f"zh/{slug}/ 中存在仅中文有而 {slug}/ 缺失的文件: {only_zh}")

        for pair_path, label in [
            (en_dir / "README.md", f"{slug}/README.md"),
            (zh_dir / "README.md", f"zh/{slug}/README.md"),
        ]:
            if pair_path.is_file():
                lines = pair_path.read_text(encoding="utf-8").splitlines()
                if not lines or not lines[0].lstrip().startswith("🌐"):
                    errors.append(f"{label} 首行缺少 🌐 双语切换栏")

    return errors


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    errs = check_bilingual_sync(root)
    if errs:
        for e in errs:
            print(f"❌ {e}", file=sys.stderr)
        return 1
    print("✅ 中英双语目录、模板文件与切换栏 1:1 对称检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
