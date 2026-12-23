/* ==========================================================================
   Orca How-To 客户端交互脚本（主题切换、Mermaid 重绘、代码复制、全文搜索、赞助弹窗）
   ========================================================================== */

(function () {
  const htmlEl = document.documentElement;
  const lang = htmlEl.getAttribute("lang") || "en";
  const isZh = lang.startsWith("zh");
  const siteRoot = window.__ORCA_SITE_ROOT__ || "./";

  // 1. 亮色 / 暗黑主题切换与 Mermaid 动态重绘
  function getCurrentTheme() {
    return htmlEl.getAttribute("data-theme") || "light";
  }

  async function renderMermaidDiagrams() {
    if (!window.mermaid) return;
    const theme = getCurrentTheme() === "dark" ? "dark" : "default";
    window.mermaid.initialize({
      startOnLoad: false,
      theme: theme,
      securityLevel: "loose",
      fontFamily: '-apple-system, BlinkMacSystemFont, "Inter", "PingFang SC", sans-serif',
    });

    const boxes = document.querySelectorAll(".mermaid-box[data-mermaid-src]");
    for (let i = 0; i < boxes.length; i++) {
      const box = boxes[i];
      const raw = box.getAttribute("data-mermaid-src");
      if (!raw) continue;
      try {
        const id = "orca-mmd-" + i + "-" + Date.now();
        const out = await window.mermaid.render(id, raw);
        box.innerHTML = out.svg;
      } catch (err) {
        console.warn("Mermaid 渲染回退为源码视图:", err);
      }
    }
  }

  const themeBtn = document.getElementById("theme-toggle");
  function syncThemeLabel() {
    if (!themeBtn) return;
    themeBtn.textContent = getCurrentTheme() === "dark" ? "☀️" : "🌙";
  }
  syncThemeLabel();

  if (themeBtn) {
    themeBtn.addEventListener("click", function () {
      const next = getCurrentTheme() === "dark" ? "light" : "dark";
      htmlEl.setAttribute("data-theme", next);
      try {
        localStorage.setItem("orca-howto-theme", next);
      } catch (_) {}
      syncThemeLabel();
      renderMermaidDiagrams();
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", renderMermaidDiagrams);
  } else {
    renderMermaidDiagrams();
  }

  // 2. 移动端目录抽屉
  const menuBtn = document.getElementById("mobile-menu-toggle");
  const sidebar = document.getElementById("book-sidebar");
  if (menuBtn && sidebar) {
    menuBtn.addEventListener("click", function () {
      sidebar.classList.toggle("open");
    });
  }

  // 3. 代码块一键复制
  document.addEventListener("click", function (e) {
    const btn = e.target.closest(".copy-code-btn");
    if (!btn) return;
    const wrap = btn.closest(".code-block-wrap");
    const pre = wrap ? wrap.querySelector("pre") : null;
    if (!pre) return;
    const text = pre.innerText;
    navigator.clipboard.writeText(text).then(function () {
      const old = btn.textContent;
      btn.textContent = isZh ? "已复制 ✓" : "Copied ✓";
      setTimeout(function () {
        btn.textContent = old;
      }, 1600);
    });
  });

  // 4. 右侧 TOC 滚动高亮
  const tocLinks = Array.from(document.querySelectorAll(".toc-item a"));
  if (tocLinks.length > 0 && "IntersectionObserver" in window) {
    const headingMap = new Map();
    tocLinks.forEach(function (link) {
      const id = decodeURIComponent((link.getAttribute("href") || "").replace(/^#/, ""));
      const target = id ? document.getElementById(id) : null;
      if (target) headingMap.set(target, link);
    });
    const observer = new IntersectionObserver(
      function (entries) {
        entries.forEach(function (entry) {
          if (entry.isIntersecting) {
            tocLinks.forEach(function (l) { l.classList.remove("active"); });
            const active = headingMap.get(entry.target);
            if (active) active.classList.add("active");
          }
        });
      },
      { rootMargin: "-75px 0px -70% 0px" }
    );
    headingMap.forEach(function (_, el) { observer.observe(el); });
  }

  // 5. 客户端全文搜索弹窗 (⌘K / Ctrl+K)
  const searchModal = document.getElementById("search-modal");
  const searchInput = document.getElementById("search-input");
  const searchResults = document.getElementById("search-results");
  const searchOpenBtn = document.getElementById("search-open-btn");
  let searchIndexCache = null;

  async function loadSearchIndex() {
    if (searchIndexCache) return searchIndexCache;
    const indexFile = isZh ? "assets/search-index-zh.json" : "assets/search-index-en.json";
    try {
      const resp = await fetch(siteRoot + indexFile);
      searchIndexCache = await resp.json();
    } catch (_) {
      searchIndexCache = [];
    }
    return searchIndexCache;
  }

  function openSearch() {
    if (!searchModal) return;
    searchModal.classList.add("open");
    loadSearchIndex().then(function () {
      if (searchInput) {
        searchInput.focus();
        runSearch(searchInput.value);
      }
    });
  }

  function closeModals() {
    document.querySelectorAll(".modal-backdrop.open").forEach(function (m) {
      m.classList.remove("open");
    });
  }

  function escapeHtml(s) {
    return String(s)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  async function runSearch(query) {
    if (!searchResults) return;
    const items = await loadSearchIndex();
    const q = (query || "").trim().toLowerCase();
    const matched = !q
      ? items.slice(0, 10)
      : items
          .filter(function (it) {
            return (
              it.title.toLowerCase().includes(q) ||
              it.text.toLowerCase().includes(q)
            );
          })
          .slice(0, 15);

    if (matched.length === 0) {
      searchResults.innerHTML =
        '<div style="padding:18px;text-align:center;color:var(--text-muted);font-size:0.9rem;">' +
        (isZh ? "未找到匹配章节" : "No matching chapters found") +
        "</div>";
      return;
    }

    searchResults.innerHTML = matched
      .map(function (it) {
        let snippet = it.text.slice(0, 130);
        if (q) {
          const idx = it.text.toLowerCase().indexOf(q);
          if (idx > 30) snippet = "…" + it.text.slice(idx - 25, idx + 105) + "…";
        }
        return (
          '<a class="search-hit" href="' +
          siteRoot +
          escapeHtml(it.url) +
          '">' +
          '<div class="search-hit-title">' +
          escapeHtml(it.title) +
          "</div>" +
          '<div class="search-hit-snippet">' +
          escapeHtml(snippet) +
          "</div></a>"
        );
      })
      .join("");
  }

  if (searchOpenBtn) searchOpenBtn.addEventListener("click", openSearch);
  if (searchInput) {
    searchInput.addEventListener("input", function () {
      runSearch(searchInput.value);
    });
  }

  // 6. 赞助弹窗
  const sponsorModal = document.getElementById("sponsor-modal");
  document.querySelectorAll("[data-open-sponsor]").forEach(function (btn) {
    btn.addEventListener("click", function (e) {
      if (sponsorModal) {
        e.preventDefault();
        sponsorModal.classList.add("open");
      }
    });
  });

  document.querySelectorAll(".modal-backdrop").forEach(function (backdrop) {
    backdrop.addEventListener("click", function (e) {
      if (e.target === backdrop) closeModals();
    });
  });

  document.addEventListener("keydown", function (e) {
    if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
      e.preventDefault();
      openSearch();
    } else if (e.key === "Escape") {
      closeModals();
    }
  });
})();
