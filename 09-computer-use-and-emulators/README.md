🌐 **English** | [简体中文](../zh/09-computer-use-and-emulators/README.md)

# 09. Computer Use & Mobile Emulators

> Drive native desktop windows in the background without surrendering your mouse or keyboard focus, and verify iOS Simulator or Android builds live inside Orca's embedded emulator pane.

| Difficulty | Estimated Time | Prerequisites | Verified Against |
| :--- | :--- | :--- | :--- |
| **Advanced** | **1 hour** | [05. Orca CLI & Built-in Skills](../05-orca-cli-and-skills/README.md) | Orca `v1.4.320` |

> [!NOTE]
> **Cross-Platform CLI Binary Reminder**
> - Inside Orca-managed terminals and agent sessions, prefer `$ORCA_CLI_COMMAND` (or `orca` where shimmed).
> - In regular macOS and Windows terminals, run `orca`.
> - **Linux external terminals:** Always run `orca-ide` outside Orca-managed terminals—never bare `orca`, which usually invokes `/usr/bin/orca` (the GNOME screen reader).

---

## Quick Reference

### Desktop GUI Control (`orca computer`)

| Action / Goal | Command / UI Path | Key Notes |
| :--- | :--- | :--- |
| Check provider capabilities | `orca computer capabilities --json` | Shows `supports.input.background`, `actions.typeTextElement`, and platform limits |
| Inspect or grant permissions | `orca computer permissions [--id accessibility\|screenshots] --json` | Opens guided OS Accessibility or Screen Recording setup |
| List running desktop apps | `orca computer list-apps --json` | Prefer bundle IDs (e.g., `com.apple.finder`) over display names |
| Start app in background | `orca computer launch-app <app> --json` | Starts a closed app without stealing foreground focus (`open -a` steals focus) |
| List an app's windows | `orca computer list-windows --app <app> --json` | Returns `--window-id` / `--window-index`, plus `isMinimized` and `isOffscreen` |
| Read accessibility snapshot | `orca computer get-app-state --app <app> [--query <text>] --json` | Reads `result.snapshot.treeText` and captures a window screenshot unless `--no-screenshot` |
| Wait for UI condition | `orca computer wait --app <app> (--text <t> \| --enabled <t> \| --window-title <t>) --json` | Event-driven wait (default `10000` ms, max `--timeout 120000`); never `sleep` |
| Click element or coordinate | `orca computer click --app <app> (--element-index <n> \| --x <x> --y <y>) --json` | Supports `--mouse-button right\|middle` and `--modifiers CmdOrCtrl+Shift` |
| Run secondary AX action | `orca computer perform-secondary-action --app <app> --element-index <n> --action <name> --json` | Triggers advertised actions such as `Invoke`, `Toggle`, `Expand`, or `ScrollToVisible` |
| Write value semantically | `orca computer set-value --app <app> --element-index <n> --value "text" --json` | Pass `--value-stdin` for secrets so payloads stay out of shell history |
| Type into element or focus | `orca computer type-text --app <app> [--element-index <n>] --text "text" --json` | With `--element-index`, inserts at caret in the background and reads text back |
| Send key or shortcut | `orca computer press-key --app <app> --key Return --json` / `hotkey --key CmdOrCtrl+A` | Dangerous session/quit shortcuts fail safely with `system_shortcut_blocked` |
| Paste via native clipboard | `orca computer paste-text --app <app> --text "text" --json` | Useful for rich browser draft fields once focus is verified |
| Scroll or drag | `orca computer scroll --app <app> --element-index <n> --direction down --json` | `orca computer drag` supports `--from-element-index` / `--to-element-index` or window coords |

### Mobile Emulators (`orca emulator`)

| Action / Goal | Command / UI Path | Key Notes |
| :--- | :--- | :--- |
| Enable Mobile Emulator | `Orca Settings → Mobile Emulator` | Required once; otherwise CLI calls fail with `emulator_disabled` |
| List all host devices / AVDs | `orca emulator devices --json` | Lists booted and shutdown iOS Simulators and Android AVDs / `adb` phones |
| List worktree sessions | `orca emulator list [--worktree all] --json` | Shows attached sessions for the current worktree (or every worktree with `all`) |
| Attach & activate device | `orca emulator attach "<device-or-serial>" [--focus] --json` | Boots shutdown simulators/AVDs if needed and binds the active session to the worktree |
| Single tap (`0..1` coords) | `orca emulator tap <x> <y> --json` | Normalized `0..1` coordinates (top-left origin); preferred over `gesture` for taps |
| Type text | `orca emulator type "text" --json` | Types US keys or pastes non-ASCII text over the attached stream |
| Multi-point swipe / gesture | `orca emulator gesture '<json-points>' --json` | JSON array of 2–64 `begin` / `move` / `end` points in `0..1` coordinates |
| Press hardware button | `orca emulator button <name> --json` | iOS: `home`, `side_button`; Android: `home`, `back`, `recents`, `power`, `volume_up`, `volume_down` |
| Rotate orientation | `orca emulator rotate <portrait\|landscape_left\|...> --json` | Persists orientation across subsequent taps and gestures |
| Dump accessibility tree | `orca emulator ax --json` | iOS `serve-sim` tree (frames `0..1`, max 500 nodes) or Android `uiautomator` tree |
| Android APK lifecycle | `orca emulator install <apk> [--reinstall] --json` / `launch <pkg>` / `permissions` / `logcat` | Android-only verbs (`emulator_unsupported` on iOS) |
| Raw backend passthrough | `orca emulator exec --command "<subcommand>" --json` | Forwards to `serve-sim` on iOS (without prefix) or `adb -s <serial> shell` on Android |
| Release helper / power off | `orca emulator kill --json` / `orca emulator shutdown --json` | `kill` stops the stream helper while leaving the device booted; `shutdown` powers it off |

---

## How It Works: The Automation Routing Model

Traditional GUI agents hijack your physical cursor and force windows to the foreground, turning your computer into a hands-off spectator screen while the agent clicks around. Orca treats desktop and mobile GUI control as the **precision last mile**—routing tasks through fast programmatic channels first, and falling back to background accessibility trees or streamed emulator sessions only when real native UI evidence is required.

```mermaid
flowchart TD
    Start["Task Requires Verification or External App Action"] --> Q1{"Can CLI, HTTP API, Git, or Filesystem solve it?"}
    Q1 -- "Yes" --> FastPath["Use Shell, REST/GraphQL, SDK, or Native CLI (Fastest & Deterministic)"]
    Q1 -- "No" --> Q2{"Is the target a standard web app or localhost dev server?"}
    Q2 -- "Yes (No external browser session needed)" --> EmbeddedBrowser["Use Orca Embedded Browser CLI (orca tab create -> orca snapshot -> orca click)"]
    Q2 -- "No" --> Q3{"Is it a native desktop app or signed-in external browser?"}
    Q3 -- "Yes (macOS / Linux / Windows GUI)" --> ComputerUse["Use orca computer (delivery: background -> Accessibility Tree -> Read-back Verification)"]
    Q3 -- "No (iOS or Android Native App)" --> MobileEmulator["Use orca emulator (Attach Live Stream Pane -> Normalized 0..1 Taps & Gestures -> ax / logcat)"]
```

---

## Core Concepts

### Background Input Without Stealing Focus (`delivery: background`)

The defining design breakthrough of `orca computer` is **non-intrusive background execution**. Wherever the operating system allows, Orca drives target windows through native Accessibility APIs, UI Automation, or window messages instead of moving your hardware mouse cursor or switching the active application:

- You keep typing code in your editor or replying in chat while an agent inspects Finder, interacts with a staging Electron app, or navigates an external Safari/Edge window in the background.
- Every action response reports `action.delivery`:
  - `"background"` confirms your frontmost app, keyboard focus, and pointer stayed completely untouched.
  - `"foreground"` indicates the target window came forward (for instance, certain Windows WPF controls or Electron launches that self-activate).
- Even launching a closed app respects your focus: `orca computer launch-app <app> --json` asks macOS and Windows to start the app in the background, unlike `open -a` or `Start-Process` which immediately yank keyboard focus away.
- On macOS, `list-windows` and `get-app-state` can even read and execute semantic element actions (`click --element-index`, `set-value`, `type-text --element-index`) against windows that are minimized, hidden (`Cmd+H`), on another full-screen Space, or tucked into another Stage Manager group!

### Why You Must Never Add `--restore-window` Unprompted

Because background control protects the developer's flow, **`--restore-window` is a strict human-consent boundary**:

- Passing `--restore-window` pulls the target window in front of everything else and takes over your screen, keyboard focus, and physical mouse pointer.
- **Golden Rule for Agents and Scripts:** Never add `--restore-window` automatically—not to "get a cleaner screenshot," not to inspect an off-screen window, and **not even when an error message mentions `--restore-window` as a recovery option**.
- When an action fails with `background_unavailable` (for example, opening a native popup menu on macOS, sending raw unfocused keystrokes on Windows/Linux, or dragging inside an Electron canvas), try a **semantic action** first:
  - Set `<select>` or native combo box options directly via `set-value`.
  - Insert text into unfocused fields via `type-text --element-index <n>` or `set-value`.
  - Trigger listed accessibility capabilities via `perform-secondary-action`.
- Only when no semantic path can do the job should an agent pause, tell you which exact step requires foreground control and why, and pass `--restore-window` **after** you explicitly agree.

### Action Verification States (`verified` vs `unverified`)

In desktop GUI automation, "the OS API call returned `0`" does **not** guarantee the UI actually changed. `orca computer` separates provider execution from post-action read-back verification:

| Verification Status | Meaning | Recommended Next Step |
| :--- | :--- | :--- |
| `verified` | Orca read the target control back and confirmed the expected change landed. | Proceed using fresh element indexes from the returned snapshot. |
| `unverified (suspected noop)` | The accessibility call succeeded, but ~1 second later both the accessibility tree and window list were unchanged (common in custom Web/Electron widgets). | **Do not** repeat the same `--element-index` click. Check if the side effect happened elsewhere; otherwise convert coordinates from a fresh screenshot (`pixel / screenshot.scale`) and retry once with `click --x --y`. |
| `unverified (text mismatch)` | Read-back text in the focused field differs from what was typed/pasted (formatted, autocompleted, or swallowed by a terminal/canvas). | Inspect `get-app-state` or the screenshot before typing again so you do not enter duplicate text. |
| `unverified (focus not text field)` | Text was typed while a list, tab, or button held focus instead of an editable field. | Compare against prior state, click the intended text field, confirm focus at the bottom of `treeText`, then type. |
| `unverified (accessibility action unasserted)` | The accessibility action ran, without a value read-back assertion. | Verify the expected UI transition with `orca computer wait` or `get-app-state`. |

Keep two rules in mind when reading `result.snapshot.treeText`:
1. **Indexes are sparse and short-lived:** Numeric labels in `treeText` skip noisy omitted nodes, so never guess indexes from `elementCount`. Always pull the next `--element-index` from the latest action response (which emits compact `~` changed lines and `-` removed ranges via `treeDiff` when unambiguous) or a fresh `get-app-state`.
2. **Never report an unverified destructive or external action as proven:** If a submit or send button returns `unverified`, inspect the resulting UI state before claiming success.

### Embedded Mobile Emulators & Normalized `0..1` Coordinates

For mobile engineers, switching constantly between code, Xcode Simulator, Android Studio Emulator, and `adb` terminals fragments screen space and context. `orca emulator` unifies iOS and Android verification directly inside each Orca worktree:

- **One Active Device per Worktree:** Opening Orca's Mobile Emulator pane or running `orca emulator attach "<device>"` binds a live streamed device view to your current worktree. Unqualified verbs (`tap`, `type`, `rotate`, `ax`) automatically target that worktree's active device, while parallel worktrees can drive different simulators simultaneously via `--device`.
- **Universal Normalized `0..1` Coordinate Space:** Every coordinate across iOS and Android uses a **top-left `(0, 0)` to bottom-right `(1, 1)` normalized scale**—never raw device pixels. Whether you test on an iPhone SE, an iPhone 16 Pro Max, or a 1440p Pixel AVD, `orca emulator tap 0.5 0.85` hits the exact same proportional spot. When reading `orca emulator ax --json`, tapping any node's center is simply:

```text
tap_x = frame.x + (frame.width / 2)
tap_y = frame.y + (frame.height / 2)
```

- **Host Architecture Awareness:** Commands execute on the machine running the Orca runtime. macOS hosts can drive both Apple Simulators (via Xcode Command Line Tools) and Android devices; Linux or Windows hosts (including headless `orca serve` or remote SSH servers) drive Android AVDs and USB-connected phones over `adb`.

---

## Hands-on Examples

### Example 1: Check Permissions & Query a Native App's Accessibility Tree in the Background

Before automating any desktop window, verify what the current OS provider supports and inspect a running app without bringing it forward.

**Step 1: Check permissions and capabilities**

```bash
orca computer capabilities --json
orca computer permissions --json
```

If macOS reports missing Accessibility or Screen Recording access, open the targeted setup prompt directly:

```bash
orca computer permissions --id accessibility --json
orca computer permissions --id screenshots --json
```

**Step 2: Discover running apps and narrow a large window with `--query`**

List running apps to grab an exact bundle ID, inspect its open windows, and search for a specific control line (case-insensitive) together with its ancestor hierarchy:

```bash
orca computer list-apps --json
orca computer list-windows --app com.apple.finder --json
orca computer get-app-state --app com.apple.finder --query Downloads --max-elements 30 --json
```

**Expected Feedback:** Finder stays behind your Orca window (`isMinimized` / background state preserved). `result.snapshot.treeText` prints only matching elements and their ancestor containers, keeping the exact same `--element-index` numbers as the full tree. If a deep container hits the snapshot limit and displays `... N more not shown (snapshot limit)`, pass that parent container's index to drill into its subtree:

```bash
orca computer get-app-state --app com.apple.finder --element-index 48 --no-screenshot --json
```

---

### Example 2: Drive an External Desktop App or Browser Form Without Moving Your Mouse

Suppose you need an agent to verify an enterprise SSO portal that is already signed into your desktop Microsoft Edge (`com.microsoft.edgemac`) or Safari (`com.apple.Safari`), while you keep coding in Orca.

**Step 1: Capture the browser window's accessibility state**

```bash
orca computer get-app-state --app com.microsoft.edgemac --query "Address and search bar" --json
```

Suppose `treeText` lists the address bar at element index `14`.

**Step 2: Navigate in the background and wait event-driven (no `sleep`)**

Write the target URL directly to the address bar with `set-value`, press `Return` (which runs in the background on macOS), and use `orca computer wait` to pause until the page renders the expected form heading:

```bash
orca computer set-value \
  --app com.microsoft.edgemac \
  --element-index 14 \
  --value "http://localhost:3000/settings/profile" \
  --json

orca computer press-key --app com.microsoft.edgemac --key Return --json

orca computer wait \
  --app com.microsoft.edgemac \
  --text "Profile Settings" \
  --timeout 15000 \
  --json
```

**Step 3: Fill sensitive or standard fields safely via stdin and verify delivery**

When filling tokens or test credentials, pipe the value through `--value-stdin` so secrets never appear in shell history or process listings, then wait for the confirmation banner:

```bash
# Re-read fresh element indexes from the loaded page
orca computer get-app-state --app com.microsoft.edgemac --query "Display Name" --json

# Pipe value cleanly without shell-history exposure (assuming input index 108, Save button 115)
printf '%s' "Orca Staging QA" | orca computer set-value \
  --app com.microsoft.edgemac \
  --element-index 108 \
  --value-stdin \
  --json

orca computer click --app com.microsoft.edgemac --element-index 115 --json
orca computer wait --app com.microsoft.edgemac --text "Saved" --timeout 10000 --json
```

**Expected Feedback:** Every command JSON reports `"delivery": "background"` and `"verification": "verified"` (or fresh matching tree lines from `wait`). Your mouse cursor never moved, and Edge never popped over your editor.

---

### Example 3: Attach an iOS Simulator for Build, Tap, Input & Rotation Verification

On a macOS host with **Settings → Mobile Emulator** enabled and Xcode Command Line Tools installed, you can pair `xcodebuild` / `simctl` with `orca emulator` to collect end-to-end visual and accessibility proof for an iOS change.

**Step 1: Discover and attach an iOS Simulator to your worktree**

```bash
orca emulator devices --json
orca emulator attach "iPhone 16 Pro" --json
```

(`attach` boots `"iPhone 16 Pro"` automatically if it is currently shut down, starts the streaming helper, and makes it the active device for your current worktree. Add `--focus` only if you want Orca's UI to switch immediately to the emulator pane.)

**Step 2: Install and launch your newly built `.app` bundle via `simctl`**

```bash
xcrun simctl install booted ./build/Build/Products/Debug-iphonesimulator/AcmeApp.app
xcrun simctl launch booted com.acme.iosapp
```

**Step 3: Inspect the `0..1` accessibility tree, tap, type, and test rotation**

```bash
# Read normalized 0..1 element frames (capped at 500 nodes)
orca emulator ax --json

# Tap the email field at its normalized frame center (e.g., x=0.5, y=0.34) and enter text
orca emulator tap 0.5 0.34 --json
orca emulator type "ios-review@example.com" --json

# Verify landscape layout adaptation, then return to portrait
orca emulator rotate landscape_left --json
orca emulator ax --json
orca emulator rotate portrait --json

# Release the streaming helper when finished (simulator stays booted)
orca emulator kill --device "iPhone 16 Pro" --json
```

---

### Example 4: Drive an Android Emulator or `adb` Device with Gestures, Permissions & Logcat

On macOS, Linux, or Windows (including remote SSH hosts), the Android backend wraps `adb` and the Android SDK `emulator` with extra APK, runtime-permission, and `logcat` verbs.

**Step 1: Boot/attach an AVD or physical USB-debugging phone**

```bash
orca emulator devices --json
orca emulator attach emulator-5554 --json
```

*(Tip: Passing an unbooted AVD name such as `orca emulator attach Pixel_8_API_35 --json` boots the AVD automatically before attaching.)*

**Step 2: Install the debug APK, grant runtime permissions, and launch**

```bash
orca emulator install ./app/build/outputs/apk/debug/app-debug.apk --reinstall --json
orca emulator permissions grant com.acme.app android.permission.CAMERA --json
orca emulator launch com.acme.app --activity .MainActivity --json
```

**Step 3: Scroll with a multi-point `0..1` gesture and correlate `ax` with `logcat`**

```bash
# Perform a smooth upward scroll gesture from y=0.80 to y=0.20
orca emulator gesture '[{"type":"begin","x":0.5,"y":0.80},{"type":"move","x":0.5,"y":0.45},{"type":"end","x":0.5,"y":0.20}]' --json

# Dump uiautomator accessibility nodes and recent logcat entries for error triage
orca emulator ax --json
orca emulator logcat --lines 120 --json

# Clean up the helper when verification is complete
orca emulator kill --json
```

---

## Companion Templates

Copy or run these ready-to-use scripts directly from this chapter's directory to standardize GUI and mobile smoke checks in your own repositories:

| Template File | Purpose | Quick Copy / Run Command |
| :--- | :--- | :--- |
| [desktop-gui-verification.sh](./desktop-gui-verification.sh) | Platform-safe background desktop inspection (`capabilities` → `list-apps` → `list-windows` → `get-app-state --query`) with zero focus stealing. | `cp 09-computer-use-and-emulators/desktop-gui-verification.sh ./scripts/` |
| [mobile-emulator-smoke.sh](./mobile-emulator-smoke.sh) | Automated iOS/Android emulator smoke runner (`list` → `attach` → `ax` → `tap` → `type` → `rotate` → automatic `EXIT` trap `kill`). | `cp 09-computer-use-and-emulators/mobile-emulator-smoke.sh ./scripts/` |

Run a quick non-intrusive Finder check right now:

```bash
chmod +x ./09-computer-use-and-emulators/desktop-gui-verification.sh
./09-computer-use-and-emulators/desktop-gui-verification.sh com.apple.finder Downloads
```

---

## Best Practices: Do's & Don'ts

| ✅ Do | ❌ Don't |
| :--- | :--- |
| **Use `orca computer wait` (`--text`, `--enabled`, `--window-title`)** so scripts resume the instant an async save, dialog, or playback state updates. | **Don't insert `sleep 5` loops** between GUI actions; arbitrary sleeps waste time and still race against slow renders. |
| **Keep execution in the background (`delivery: background`)** and ask the human user before ever adding `--restore-window`. | **Don't add `--restore-window` on your own** to bypass errors or grab clean pixels—it hijacks the user's active screen, keyboard, and mouse. |
| **Handle `value_not_settable` in web/custom forms carefully:** verify or move focus first (`click` or `Tab`), then use `type-text` or `paste-text` and read back `get-app-state` to confirm focus and text landed. | **Don't loop `set-value` on non-settable elements** or fire blind `type-text` when focus might sit on a list or sidebar tab (`unverified (focus not text field)`). |
| **Choose the lightest tool first:** Shell/HTTP/Git → Orca Embedded Browser (`orca snapshot`) → `orca computer` only when real desktop GUI control is unavoidable. | **Don't use `orca computer` to drive Orca's own embedded browser** (use `orca tab` / `orca snapshot` / `orca click` from Chapter 04 instead). |
| **Use `orca emulator tap <x> <y>` with normalized `0..1` coordinates** for single taps, and run `orca emulator kill` when finished. | **Don't pass raw pixel coordinates** (like `tap 540 1200`), don't use a 2-point `gesture` for a single tap (WebSocket overhead can register as a long press), and don't leave helpers holding devices open. |
| **Convert Retina screenshot coordinates by scale** (`action_x = pixel_x / screenshot.scale`) or pass `--screenshot-scale 1` when falling back to window-local coordinates. | **Don't feed raw 2x Retina screenshot pixel offsets directly into `click --x --y`** without dividing by `screenshot.scale`. |

---

## Troubleshooting

| Error Code / Symptom | Likely Cause | Fix |
| :--- | :--- | :--- |
| `accessibility_error` | OS Accessibility permission is missing, or the target control threw an AX error mid-action. | Run `orca computer capabilities --json` and `orca computer permissions --id accessibility --json` to grant permission. If thrown during an action, run `get-app-state` **before** retrying—the click may have already taken effect, and a second click could toggle it off. |
| `screenshot_failed` | Screen Recording permission is missing, or the target window is minimized, hidden (`Cmd+H`), or on another Stage Manager stage. | Pass `--no-screenshot` if the accessibility tree is sufficient, or run `orca computer permissions --id screenshots --json` to grant capture access. Never add `--restore-window` just to force a screenshot. |
| `background_unavailable` | The requested action cannot execute in the background (e.g., opening a macOS popup menu/`Save…` dialog, raw keys on Windows without focus, or coordinate drags). Nothing was sent. | Switch to a semantic background equivalent (`set-value` on `<select>`/combo boxes, `type-text --element-index` on inputs). If only foreground pointer/keyboard input can solve it, explain why to the user and get consent before passing `--restore-window`. |
| `element_not_found` | The `--element-index` went stale after a re-render, scroll, navigation, or focus shift, or was guessed from `elementCount`. | Re-run `orca computer get-app-state --app <app> --json` and read the fresh numeric index directly from `result.snapshot.treeText`. |
| `app_not_found` (e.g., `--app Gmail`) | Passed a website title instead of a desktop process, or used an ambiguous display name. | Run `orca computer list-apps --json` and target the host browser's bundle ID (e.g., `com.google.Chrome` or `com.apple.Safari`). |
| `emulator_disabled` / `emulator_no_active` | Mobile Emulator toggle is off in Settings, or no device has been attached to the current worktree yet. | Enable **Mobile Emulator** in Orca Settings, then run `orca emulator attach "<device>" --json` (or open the emulator pane) before sending `tap`/`type`/`ax`. |
| `emulator_input_blocked` (iOS) | Xcode's **Device Hub** is running and intercepting touch and keyboard events destined for the simulator. | Quit Xcode Device Hub (which powers down the simulator), then re-run `orca emulator attach "<device>" --json`. |

---

## Self-Check & Next Steps

Test your understanding of background GUI safety boundaries, verification states, and `0..1` mobile emulator workflows inside Orca:

```text
/lesson-quiz 09-computer-use-and-emulators
```

- **Official Documentation:** [https://orca.dev/docs](https://orca.dev/docs)
- **Built-in Skill References:** Run `orca skills get orca-computer-use`, `orca skills get orca-emulator`, or `orca skills get orca-emulator-android` anytime for version-matched command contracts.

---

[← Previous: 08. Remote Runtime, SSH & Mobile](../08-remote-ssh-and-mobile/README.md) | [Next: 10. Plugins & MCP Extensions →](../10-plugins-and-extensions/README.md)
