🌐 **English** | [简体中文](zh/STYLE_GUIDE.md)

# Style Guide & Authoring Conventions

> Follow these conventions when adding or updating chapters, diagrams, and templates in **Orca How-To** so GitHub Markdown, the static e-book website, and the offline EPUB build remain consistent.

---

## 1. Bilingual 1:1 Mirror Rule

- **Root directory (`01-` … `10-`)**: Idiomatic, concise developer English.
- **`zh/` directory (`zh/01-` … `zh/10-`)**: Native Simplified Chinese authored cleanly without stiff machine-translation phrasing. Keep official Orca product nouns in English (`Worktree`, `Design Mode`, `Orchestration`, `Computer Use`, `MCP`, `SOUL.md`).
- **Every PR must update both languages together**: Run `uv run pytest scripts/tests/ -v` to verify 1:1 directory, template filename, and heading parity.
- **Language Switch Header**: Line 1 of every top-level page and chapter `README.md` must contain the bidirectional language switcher (`🌐 **English** | [简体中文](...)`).

---

## 2. Folder & File Naming

- Module directories use a **two-digit learning-order prefix** + `kebab-case` (`01-quickstart-and-mental-model/` through `10-plugins-and-extensions/`). Never reorder alphabetically.
- Top-level guide documents use `UPPER_CASE.md` (`README.md`, `LEARNING-ROADMAP.md`, `QUICK_REFERENCE.md`, `CATALOG.md`, `STYLE_GUIDE.md`).
- Copy-paste templates inside chapters use `kebab-case` (`.md`, `.sh`, `.yaml`, `.json`), except standard uppercase files like `SOUL.md` and `MEMORY.md`.
- Binary/SVG media live once under root `assets/` and are referenced via relative paths from `zh/` (`../../assets/...`).

---

## 3. Nine-Part Chapter Structure

Every chapter `README.md` follows the same 9-section arc:

1. **H1 Title & Value Card**: One-sentence problem solved + Level, Estimated Time, and Prerequisites.
2. **Quick Reference Table**: Compact summary of UI paths, shortcuts, and `orca` CLI commands covered.
3. **Architecture / Mental Model Diagram**: At least one valid Mermaid diagram (`flowchart`, `sequenceDiagram`, or `stateDiagram-v2`).
4. **Core Concepts**: Explain *why* the mechanism works this way for a newcomer.
5. **Progressive Hands-On Examples (3–5)**: Concrete commands, expected feedback, and real workflows.
6. **Companion Templates**: Table/list of copy-paste files in the chapter folder with `cp` examples.
7. **Best Practices (Do's & Don'ts)**: Side-by-side table highlighting real operational pitfalls.
8. **Troubleshooting**: Actionable fixes for common errors (`runtime_unavailable`, sandbox blocks, permissions).
9. **Quiz & Chapter Navigation**: Prompt to run `/lesson-quiz <chapter>` + Previous / Next chapter links + `https://orca.dev/docs` link.

---

## 4. Code Blocks, CLI Accuracy & Mermaid Safety

- **Always tag code fences** (`bash`, `yaml`, `json`, `typescript`, `markdown`, `mermaid`, `text`). Never leave bare ` ``` ` fences.
- **Zero CLI hallucination**: Verify every `orca` subcommand and flag against `orca --help` or `orca skills get <name>` before documenting it. Always remind Linux users to run `orca-ide` outside Orca-managed terminals.
- **Mermaid safety**: Wrap any node label containing parentheses, slashes, colons, or punctuation in double quotes (e.g., `A["Orca Runtime (Local / SSH)"]`). Never embed raw HTML tags (`<br/>`, `<b>`) inside Mermaid labels.

---

[← Back to Guide Home](README.md)
