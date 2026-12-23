# Design Mode UI Polish, Accessibility & Responsive Prompt Cards

> Pair these copy-paste prompts with **Design Mode** element picks (or `orca tab annotations`) inside Orca's embedded browser so your agent fixes the exact component and verifies the visual result itself.

---

## 1. Visual Polish & Layout Alignment

Click the misaligned element (and optionally its parent container) in **Design Mode**, then attach:

```markdown
Fix the visual alignment and spacing on this selected element:
1. Align icons and text baselines cleanly (`inline-flex items-center` with consistent `gap`), and prevent awkward multi-line button wrapping.
2. Match spacing, border radius, and typography tokens already defined in our design system rather than introducing arbitrary magic pixel values.
3. Keep neighboring siblings and parent grid tracks unchanged.
```

---

## 2. Dark Mode Contrast & Design Token Normalization

Switch the tab to dark mode (`orca set media --color-scheme dark`), pick the low-contrast card, badge, or input in **Design Mode**, and send:

```markdown
This selected component has broken contrast / hardcoded light-only colors in dark mode:
1. Replace hardcoded hex/RGB backgrounds, borders, and text colors on this component with semantic theme tokens (or dark-mode variants) that meet WCAG AA contrast (>= 4.5:1 for body text, >= 3:1 for UI controls).
2. Verify both `--color-scheme light` and `--color-scheme dark` in the embedded browser so light mode does not regress.
```

---

## 3. Keyboard Accessibility, Focus Rings & ARIA Semantics

Pick an interactive control (modal trigger, custom dropdown, icon-only button, or form field) in **Design Mode** and send:

```markdown
Harden accessibility on this selected interactive component:
1. Use native semantic HTML (`<button>`, `<a>`, `<label>`) wherever possible; if icon-only, add a clear `aria-label`.
2. Ensure full keyboard operability (`Tab`, `Enter`/`Space`, and `Escape` to close popovers/modals without losing focus trap return).
3. Add a visible `:focus-visible` ring using our theme ring tokens instead of `outline: none`.
4. Run `orca snapshot --interactive` on this page afterward and confirm the control exposes an accessible role and name.
```

---

## 4. Mobile Viewport Overflow & Touch Target Adaptation

Emulate a phone (`orca set device --name "iPhone 12"`), pick the overflowing header, table, or action bar in **Design Mode**, and send:

```markdown
Adapt this selected component for narrow mobile viewports (375px–390px wide) without altering the desktop (>= 1024px) layout:
1. Eliminate horizontal overflow (`scrollWidth > innerWidth`) caused by fixed widths or unwrapped flex rows.
2. Ensure all interactive tap targets on mobile measure at least 44x44 CSS pixels with safe spacing between destructive and primary actions.
```

---

## 5. Agent Self-Verification Suffix (Append to Any UI Prompt)

Append this block whenever you want the agent to prove its UI fix visually in Orca's embedded browser before handing control back to you:

```markdown
After saving your code changes, verify them in Orca's embedded browser using `$ORCA_CLI_COMMAND` (pinned to `--page <browserPageId>`):
1. Check `orca console --page <id> --limit 20 --json` (or action `effects.consoleErrors`) to confirm zero new runtime errors.
2. Test both light and dark modes (`orca set media --page <id> --color-scheme dark`) plus mobile (`orca set device --page <id> --name "iPhone 12"`).
3. Capture `orca screenshot --page <id> --format png --json` for desktop and mobile, inspect the saved PNGs, and reset the tab with `orca viewport --page <id> --reset --json` and `orca set media --page <id> --json`.
```
