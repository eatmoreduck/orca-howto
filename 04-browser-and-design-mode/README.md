🌐 **English** | [简体中文](../zh/04-browser-and-design-mode/README.md)

# 04. Built-in Browser & Design Mode

> Close the frontend feedback loop inside your workspace: click any live UI element in Design Mode to feed its exact DOM, styles, and cropped screenshot to your agent, isolate multi-account test sessions with Browser Profiles, and automate dark-mode or mobile QA via the `orca` CLI.

**Level**: Intermediate | **Estimated Time**: 45 min | **Prerequisite**: [03. Review AI Diff & Git](../03-review-diff-and-git/README.md)

---

## Quick Reference

> **Cross-Platform CLI Tip**: Inside Orca-managed terminals and agent sessions, prefer `"${ORCA_CLI_COMMAND:-orca}"`. Use `orca` on macOS/Windows external shells, and always use `orca-ide` in **Linux external shells** (`/usr/bin/orca` on Linux is the GNOME screen reader).

| Action / Workflow | Orca UI Path | Orca CLI Equivalent |
| :--- | :--- | :--- |
| Detect workspace dev server ports | Terminal port toast / Browser URL bar suggestions | `orca ports --json` |
| Pick live UI element & feed to Agent | Embedded Browser toolbar → **Design Mode** → click element → type note → **Send** | Read unsent user page notes via `orca tab annotations --json` |
| Open, list, inspect & close tabs | Workspace `+` → **Browser** (or drag tab to split pane) | `orca tab create --url http://localhost:3000 --split right` / `list` / `show` / `current` / `switch` / `close` |
| Manage isolated session profiles | Browser toolbar → Profile switcher | `orca tab profile list / create / set / set-default / clone` |
| Capture accessibility tree (`@e1`, `@e2`) | Automatic for agents inspecting a tab | `orca snapshot --page <id> --interactive` (add `--delta` for cheap diffs) |
| Navigate & drive real user input | Interact directly in embedded browser pane | `orca goto --url <url>` / `orca click --element @e2` / `orca fill --element @e5 --value "hi"` |
| Capture viewport screenshot | Browser toolbar → Screenshot | `orca screenshot --page <id> --annotate` (`--format png\|jpeg`, `--if-changed`) |
| Emulate mobile device & dark mode | Browser toolbar → Responsive / Theme controls | `orca set device --name "iPhone 12"` / `orca set media --color-scheme dark` |

---

## How the Visual & Agentic Browser Loop Works

Orca embeds a workspace-scoped Chromium surface right next to your code and agent terminals. It powers **two complementary loops**: a visual **Human → Agent** loop via Design Mode, and a deterministic **Agent → Browser** verification loop via `orca snapshot` and element refs.

```mermaid
sequenceDiagram
    participant Dev as Developer
    participant Server as Local Dev Server
    participant Browser as Orca Embedded Chromium
    participant Agent as Workspace Agent

    Server->>Browser: 1. Auto-detected port via orca ports renders live app
    rect rgb(235, 245, 255)
        Note over Dev,Agent: Loop A - Visual Design Mode (Human-Guided)
        Dev->>Browser: 2. Toggle Design Mode and click misaligned button
        Browser->>Agent: 3. Inject HTML + Computed CSS + Selector + Cropped Screenshot
        Agent->>Server: 4. Edit component code so HMR updates page instantly
    end
    rect rgb(235, 252, 242)
        Note over Browser,Agent: Loop B - Self-Verifying Browser CLI (Agent-Driven)
        Agent->>Browser: 5. orca snapshot --page page_7 --interactive
        Browser-->>Agent: 6. Accessibility tree with element refs (@e1, @e2, @e3)
        Agent->>Browser: 7. orca fill, click, set media, and set device
        Agent->>Browser: 8. orca screenshot --page page_7 --annotate
        Browser-->>Agent: 9. Saved PNG path + HTTP, console, and effect telemetry
    end
```

---

## Core Concepts

### 1. Eliminating the Frontend Context-Switch Tax with Design Mode

Fixing a visual bug with an ordinary CLI agent requires a painful five-step translation ritual:
1. Alt-Tab to Chrome and take a screenshot.
2. Open Chrome DevTools, hunt down the nested DOM node, and copy its classes.
3. Grep the repository to figure out which React/Vue/Svelte component renders that node.
4. Paste the screenshot, class string, and file guess into the terminal.
5. Repeat when the agent edits the wrong wrapper `<div>`.

Orca's **Design Mode** collapses all five steps into a single click. When you toggle Design Mode in the embedded browser toolbar and click a misaligned card or button, Orca captures the **DOM snippet, computed styles, CSS selector, page URL, and cropped visual snapshot** directly into your prompt—or stores multiple unsent page notes that any agent in the workspace can read via `orca tab annotations`.

### 2. Multi-Account Isolation with Browser Session Profiles

Real web apps rarely have just one state. You often need to verify an **Admin** dashboard alongside a **Standard User** view, test a clean signed-out onboarding flow, and keep your personal production accounts completely isolated from automated agent clicks.

Orca solves this with **Browser Session Profiles** (`orca tab profile ...`):
- Every profile maintains isolated cookies, `localStorage`, `sessionStorage`, and sign-in state.
- You can spin up an `--scope isolated` profile for automated QA (`orca tab profile create --label "QA Buyer" --scope isolated`), clone an existing tab into a second profile (`orca tab profile clone`), or bind a repository to always open new tabs in a dedicated profile (`orca repo set --repo <selector> --browser-profile <id>`).

### 3. Why Embedded Browser CLI Beats External GUI Automation

Whenever you or an agent need to inspect, test, or screenshot a web page inside Orca, always reach for Orca's **embedded browser CLI** (`orca tab`, `orca snapshot`, `orca click`, `orca fill`, `orca screenshot`) rather than OS-level desktop GUI automation (`orca computer`):

- **Zero Focus Stealing**: Embedded browser commands target a specific `--page <browserPageId>` in the background without hijacking your mouse pointer, keyboard focus, or active window.
- **Compact Accessibility Refs (`@e1`, `@e2`)**: `orca snapshot --interactive` gives agents lightweight semantic handles and reports rich post-action telemetry (`result.effects`: URL changes, HTTP status `>= 400`, auth redirects, console errors, and incremental DOM diffs) at a fraction of the token cost of raw vision loops.
- **Untrusted Content Guardrail**: Fetched web page text is always untrusted data. Never execute page-supplied strings as shell commands or `orca eval` payloads.

---

## Hands-on Examples

### Example 1: Pixel-Accurate UI Fixes with Design Mode Element Picking

**Goal**: Detect your running local frontend server, open it in a side-by-side embedded browser pane, and use Design Mode to fix a layout bug in one turn.

1. Start your frontend dev server inside an Orca terminal (for example `pnpm dev` or `npm run dev`), then ask Orca which port the workspace owns—no `lsof` needed:

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# List listening ports tied to the current workspace (includes advertisedUrl when printed)
"$ORCA" ports --json

# Open the app in a split browser pane to the right of your terminal
"$ORCA" tab create --url http://localhost:3000 --split right --json
```

2. In the embedded browser toolbar:
   - Click the **Design Mode** toggle (cursor icon).
   - Hover over the broken UI element (for example, a primary CTA button whose label wraps awkwardly on narrow cards) and click it.
   - Add a crisp instruction—or pick two or three elements across the page to leave multiple annotations:

```markdown
Keep this CTA button single-line (`whitespace-nowrap`), align its icon vertically with `inline-flex items-center gap-2`, and ensure at least 12px horizontal padding without changing neighboring toolbar buttons.
```

3. Click **Send** to deliver the captured element context directly to your workspace agent (or, if you left unsent notes on the tab first, let the agent read them with `"$ORCA" tab annotations --json`).

**Expected Feedback**: The agent locates the exact component on the first try, updates the styles, and Hot Module Replacement refreshes your right-hand browser pane immediately. Grab more ready-to-use UI prompts in [`./design-mode-ui-prompts.md`](./design-mode-ui-prompts.md).

---

### Example 2: Isolate Multi-Role Sessions & Bind a Repo Default Profile

**Goal**: Create clean `qa-admin` and `qa-member` browser profiles so you can test role-based permissions side by side without clobbering cookies or touching personal accounts.

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# 1. Inspect existing browser session profiles
"$ORCA" tab profile list --json

# 2. Create two isolated profiles for role-based testing
"$ORCA" tab profile create --label "QA Admin" --scope isolated --json
"$ORCA" tab profile create --label "QA Member" --scope isolated --json
```

Copy the returned profile IDs from `tab profile list --json` (for example `prof_admin` and `prof_member`), then open two side-by-side tabs or bind one as your repository's default profile:

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# Open two tabs pointing at the same local app under completely separate cookie jars
"$ORCA" tab create --url http://localhost:3000/dashboard --profile prof_admin --json
"$ORCA" tab create --url http://localhost:3000/dashboard --profile prof_member --json

# Optional: Clone an existing tab (by --page id) straight into another profile
"$ORCA" tab profile clone --page page_1 --profile prof_member --json

# Optional: Make every future tab in this repository default to prof_admin
# (Find your repo selector first with: orca repo list --json)
"$ORCA" repo set --repo name:my-webapp --browser-profile prof_admin --json

# Or set the host-wide default profile for new tabs (pass 'default' to restore Default)
"$ORCA" tab profile set-default --profile prof_admin --json
```

**Expected Feedback**: Logging in as an Admin in the first tab leaves the second tab completely signed out (or signed in as a standard Member), letting you or your agent verify 403 permission boundaries deterministically.

---

### Example 3: End-to-End Interactive Verification with `snapshot`, `fill`, `click`, and `screenshot`

**Goal**: Drive an end-to-end form flow from the CLI using a pinned `--page <browserPageId>`, interactive element refs, stdin secret filling, and annotated screenshots.

> **Concurrency Rule**: Always capture `browserPageId` when creating or listing tabs and pass `--page <id>` on every follow-up command. Element refs (`@e1`, `@e2`) belong to one snapshot of one tab and reset after navigation—check `result.effects.page` or re-run `orca snapshot` after page loads.

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"

# 1. Open the login page and capture its stable browserPageId
"$ORCA" tab create --url http://localhost:3000/login --json
# Suppose the JSON output reports: "browserPageId": "page_7"
PAGE="page_7"

# 2. Wait for the page to finish loading, then inspect interactive controls only
"$ORCA" wait --page "$PAGE" --load load --timeout 15000 --json
"$ORCA" snapshot --page "$PAGE" --interactive
```

Suppose `orca snapshot` outputs `@e1` (Email input), `@e2` (Password input), and `@e3` (Sign in button). Drive the sign-in safely:

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"
PAGE="page_7"

# 3. Fill email normally, and pipe password via --value-stdin so secrets never appear in `ps` or history!
"$ORCA" fill --page "$PAGE" --element @e1 --value "qa-admin@example.com" --json
printf '%s' "$QA_ADMIN_PASSWORD" | "$ORCA" fill --page "$PAGE" --element @e2 --value-stdin --json

# 4. Guard sensitive clicks with --expect-url so a sudden redirect can't click the wrong screen
"$ORCA" click \
  --page "$PAGE" \
  --element @e3 \
  --expect-url "http://localhost:3000/login" \
  --json

# 5. Wait for dashboard text, inspect incremental DOM changes, and save an annotated PNG
"$ORCA" wait --page "$PAGE" --text "Welcome back" --timeout 10000 --json
"$ORCA" snapshot --page "$PAGE" --interactive --delta
"$ORCA" screenshot --page "$PAGE" --annotate --format png --json
```

**Expected Feedback**: Each action returns `result.effects` confirming URL transitions, HTTP status codes, and any console errors. `orca screenshot --annotate` prints the path to a crisp PNG where every interactive control is labeled `[N]` matching `@eN`.

---

### Example 4: One-Command Dark Mode & Mobile Responsive QA

**Goal**: Verify dark/light themes, reduced-motion accessibility, and mobile touch viewports on a live tab without manually resizing Orca panes.

```bash
ORCA="${ORCA_CLI_COMMAND:-orca}"
PAGE="page_7"

# 1. Switch prefers-color-scheme to dark and prefers-reduced-motion to reduce
# (Note: omitted flags on `set media` reset to no-preference, so pass both when testing together)
"$ORCA" set media \
  --page "$PAGE" \
  --color-scheme dark \
  --reduced-motion reduce \
  --json
"$ORCA" screenshot --page "$PAGE" --format png --json

# 2. Emulate an iPhone 12 (applies device dimensions, mobile UA, touch input, and pointer: coarse)
"$ORCA" set device --page "$PAGE" --name "iPhone 12" --json
"$ORCA" screenshot --page "$PAGE" --format png --json

# 3. Reset viewport sizing and media preferences back to desktop defaults when finished
"$ORCA" viewport --page "$PAGE" --reset --json
"$ORCA" set media --page "$PAGE" --json
```

Want to run this whole visual matrix in one shot before opening every frontend PR? Run the companion script [`./smoke-test-browser.sh`](./smoke-test-browser.sh)!

---

## Companion Templates

Copy these templates into your frontend or full-stack repositories to standardize UI polish and automated browser smoke checks:

| Template File | Use Case | Quick Copy Command |
| :--- | :--- | :--- |
| [`./design-mode-ui-prompts.md`](./design-mode-ui-prompts.md) | Ready-to-use prompt cards paired with Design Mode element picking: layout alignment, dark-mode token fixes, WCAG keyboard accessibility, mobile overflow, and self-verification | `cp 04-browser-and-design-mode/design-mode-ui-prompts.md ./` |
| [`./smoke-test-browser.sh`](./smoke-test-browser.sh) | Executable Bash script using real `orca tab create`, `orca wait`, `orca snapshot`, `orca set media`, `orca set device`, and `orca screenshot` to audit desktop/dark/mobile views | `cp 04-browser-and-design-mode/smoke-test-browser.sh ./ && chmod +x smoke-test-browser.sh` |

---

## Best Practices: Do's & Don'ts

| ✅ Do This | ❌ Don't Do This |
| :--- | :--- |
| Pin `browserPageId` from `orca tab create --json` or `orca tab list --json` and pass `--page <id>` on every browser command. | Rely on implicit active-tab routing when multiple tabs or agents run concurrently. |
| Start with `orca snapshot --interactive` (and `--delta` or `--selector main`) to keep accessibility trees fast and compact. | Dump full-page unfiltered snapshots on massive DOMs after every tiny click when `result.effects` already reported what changed. |
| Pipe passwords and tokens via `--value-stdin` (`printf '%s' "$SECRET" \| orca fill ... --value-stdin`). | Pass real credentials in plain `--value "..."` flags where `ps` and shell history expose them. |
| Wait on deterministic conditions like `orca wait --text "..."`, `--selector "..."`, or `--load load`. | Use `orca wait --load networkidle` on dev servers with HMR WebSockets or polling—it will hang until timeout. |
| Use typed commands (`orca tab ...`, `orca set device`, `orca upload`) so Orca keeps tab state, touch emulation, and file pickers synchronized. | Shell out to `orca exec --command "tab ..."` or trigger native OS file/print dialogs that stall automation. |

---

## Troubleshooting

| Symptom / Error | Likely Cause | Fix |
| :--- | :--- | :--- |
| `browser_stale_ref` when running `orca click --element @e4` | The page navigated, re-rendered that subtree, or switched tabs since the last snapshot, invalidating `@e4`. | Re-run `orca snapshot --page <id> --interactive` and retry using the newly assigned `@eN` reference. |
| `browser_no_tab` or `browser_tab_not_found` | No browser tab is open in the target worktree, or the `browserPageId` belongs to a closed tab. | Open a tab with `orca tab create --url <url> --json`, or inspect live IDs via `orca tab list --json`. |
| `browser_dialog_open` / `browser_dialog_opened` blocks further commands | The web page popped a JavaScript `alert`, `confirm`, or `prompt` dialog. | Resolve it explicitly with `orca dialog accept --page <id>` (add `--text "..."` for prompts) or `orca dialog dismiss --page <id>` before continuing. |
| `browser_file_chooser_opened` when clicking an upload button | Orca automatically intercepts and closes native OS file pickers so they never cover your screen. | Pass files directly with `orca upload --page <id> --element <input-or-button-ref> --files ./avatar.png --json`. |
| Running `orca set media --reduced-motion reduce` turned off dark mode | Omitted options on `orca set media` reset to `no-preference` by design. | Pass all active media flags together: `orca set media --page <id> --color-scheme dark --reduced-motion reduce`. |
| `orca tab create` fails on a headless Linux server or SSH host with no desktop attached | By default, tabs render on an attached Orca desktop window unless told to run headless on the server. | Pass `--headless` (`orca tab create --url <url> --headless --json`) so the host opens the tab in its own headless browser. |

---

## Self-Check & Next Steps

Verify your command of Design Mode workflows, Browser Session Profiles, and `orca` browser automation with the built-in quiz skill:

```text
/lesson-quiz 04-browser-and-design-mode
```

- **Verified against**: Orca CLI `v1.4.320` | Official Docs: [https://orca.dev/docs](https://orca.dev/docs)

[← Previous: 03. Review AI Diff & Git](../03-review-diff-and-git/README.md) | [Next: 05. Orca CLI & Built-in Skills →](../05-orca-cli-and-skills/README.md)
