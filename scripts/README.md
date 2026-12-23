# Build & Validation Scripts

This directory turns the Markdown chapters into a standalone bilingual static e-book website and offline EPUB editions while enforcing 1:1 bilingual quality gates.

## Commands

```bash
# 1. Build the bilingual static e-book website (English at site/, Chinese at site/zh/)
uv run scripts/build_website.py --output site

# Optional: specify canonical base URL when mounting under a subpath on your personal site
uv run scripts/build_website.py --output site --base-url https://www.eatmoreduck.com/orca-howto

# 2. Preview locally
python3 -m http.server -d site 8000

# 3. Build offline EPUB e-books
uv run scripts/build_epub.py --lang en --output orca-howto-guide.epub
uv run scripts/build_epub.py --lang zh --output orca-howto-guide.zh.epub

# 4. Run all quality checks & unit tests
uv run --project scripts --extra dev pytest scripts/tests/ -v
```
