🌐 **English** | [简体中文](../zh/10-plugins-and-extensions/README.md)

# 10. Plugins & MCP Extensions

> Inspect and distribute MCP servers across your agents, and build zero-build-step Orca plugins—from themes and sidebar component panels to event-driven Node workers—with live hot-reload, automated screenshot checks, and catalog publishing.

| Difficulty | Estimated Time | Prerequisites | Verified Against |
| :--- | :--- | :--- | :--- |
| **Advanced** | **1.5 hours** | [05. Orca CLI & Built-in Skills](../05-orca-cli-and-skills/README.md) | Orca `v1.4.320` |

> [!NOTE]
> **Cross-Platform CLI Binary Reminder**
> - Inside Orca-managed terminals and agent sessions, prefer `$ORCA_CLI_COMMAND` (or `orca` where shimmed).
> - In regular macOS and Windows terminals, run `orca`.
> - **Linux external terminals:** Always run `orca-ide` outside Orca-managed terminals—never bare `orca`, which usually invokes `/usr/bin/orca` (the GNOME screen reader).

---

## Quick Reference

### MCP Inspection & Plugin Scaffolding

| Action / Goal | Command / UI Path | Key Notes |
| :--- | :--- | :--- |
| List configured MCP servers | `orca mcp list --json` | Reports server IDs, transport (`stdio` / HTTP), source plugin keys, exclusions, and workspace counts |
| Scaffold a new plugin | `orca plugin create <dir> --template <name> --json` | Templates: `theme`, `terminal-theme`, `icon-theme`, `syntax`, `language-pack`, `editor`, `panel`, `components`, `worker-panel`, `hook` |
| Refresh TypeScript typings | `orca plugin types <dir> --json` | Writes `.orca/types/` for every surface; `tsconfig.json` extends `./.orca/types/tsconfig.json` |
| Validate manifest or folder | `orca plugin validate <dir\|orca-plugin.json\|orca-catalog.json> --json` | Checks schema, `engines.orca` bounds, and literal `orca.host.call(...)` permissions (exit `2` on invalid) |
| Audit grants & content hash | `orca plugin inspect <dir> --json` | Prints contributed surfaces, requested `execution` profile, `capabilities`, and SHA-256 content hash |
| Render-check panels & editors | `orca plugin check [dir] --json` | Validates, renders each `components` panel scenario against a stand-in host, and statically checks custom editors |
| Run plugin unit tests | `orca plugin test [dir] --json` | Executes `*.test.ts` / `*.test.tsx` powered by `orca/testing` (`mount`, `mountWorker`, `mockHost`) |
| Capture real panel PNG | `orca plugin shot <plugin-key\|dir> [--panel <id>] [--act '<json>'] [--out <png>] --json` | Renders and crops the exact PNG Orca draws (`--theme light\|dark` or `--scenario <name>`) |

### Local Hot-Reload & Worker Debugging (`plugin dev`)

| Action / Goal | Command | Key Notes |
| :--- | :--- | :--- |
| Live watch with checks & shots | `orca plugin dev watch <dir> [--check] [--shot <out-dir>] [--approve <fp>] --json` | Streams JSON lines (`loaded`, `reloaded`, `log`, `check`, `shot`, `approval`) until `Ctrl-C` |
| Load / reload dev folder | `orca plugin dev load <dir> [--approve <fp>] --json` / `orca plugin dev reload [<dir>] --json` | Loads a development plugin without `watch`, or forces an immediate reload & approval re-check |
| Open panel frame DevTools | `orca plugin dev inspect <plugin-key> --json` | Launches Chromium DevTools for open HTML panels and custom editors |
| Fire synthetic worker event | `orca plugin dev emit <dir\|plugin-key> <event> [--data '<json>'] --json` | Delivers events such as `agent.status.changed` or `workspace.created` to your worker and open panels |
| Test a lifecycle hook | `orca plugin dev hook <dir\|plugin-key> <hook> --data '<json>' --json` | Runs a `contributes.hooks` handler (e.g., `terminal.send`, `agent.prompt.before`) and prints the verdict |
| Call worker RPC handler | `orca plugin dev request <dir\|plugin-key> <name> [--data '<json>'] --json` | Invokes an `orca.panels.handle(name, ...)` endpoint directly from CLI without opening a panel |
| Unload dev plugin | `orca plugin dev unload <dir\|plugin-key> --json` | Cleanly removes a development plugin folder from the running Orca host |

### Host Lifecycle, Installation & Publishing

| Action / Goal | Command | Key Notes |
| :--- | :--- | :--- |
| Toggle host plugin system | `orca plugin system on --json` / `orca plugin system off --json` | Mirrors `Settings → Plugins → Turn on plugins` |
| List installed plugins | `orca plugin list --json` | Shows plugin keys (`<publisher>.<id>`), status, and granted access level |
| Install from catalog / Git / dir | `orca plugin install <publisher.id\|owner/repo[@ref]\|git-url\|dir> [--approve <fp>] --json` | Code/capability plugins exit `3` (`approval_required`) first; re-run with `--approve` after user consent |
| Enable / disable / update | `orca plugin enable <key> [--approve <fp>] --json` / `disable <key>` / `update [<key>\|--all]` | `orca plugin uninstall <key> --json` removes an installed plugin |
| Show panel or tail logs | `orca plugin open <key> [--panel <id> \| --editor <file>] --json` / `orca plugin logs <key> --json` | `orca plugin restart <key> --json` stops the worker so the next request/event starts it fresh |
| Manage plugin catalogs | `orca plugin catalog list --json` / `catalog add <url> --approve <fp>` / `catalog rm <id>` | Connects team or community `orca-catalog.json` registries |
| Generate catalog release JSON | `orca plugin release-entry <dir> --json` | Hashes committed `HEAD` offline and outputs the exact `releases` object for `orca-catalog.json` |

---

## Plugin Architecture & Development Lifecycle

Orca's extension engine is built around two principles: **zero build tooling** (Orca transpiles `.ts` and `.tsx` directly on load) and **least-privilege isolation** (`orca-plugin.json` declares the exact execution profile and capabilities up front so users never grant blind machine access).

```mermaid
flowchart TD
    Manifest["orca-plugin.json (manifestVersion: 2)"] --> Profile{"Execution Profile"}
    Profile -- "data / declarative" --> Decl["Themes, Syntaxes, Keybindings, Status Bar Items, vmRecipes & mcpServers"]
    Profile -- "sandboxed-ui" --> UI["Isolated UI Surfaces: Components TSX Panels, HTML Panels & Custom Editors (No Network)"]
    Profile -- "trusted-worker" --> Worker["Out-of-Process Node Worker: main activate(orca), Events, Hooks, Storage & Host APIs"]
    UI <-->|"Typed RPC: plugin.request / orca.panels.handle"| Worker
    Decl --> DevLoop["Local Dev Loop: orca plugin dev watch --check --shot"]
    UI --> DevLoop
    Worker --> DevLoop
    DevLoop --> Verify["Automated Gate: plugin validate + plugin test + plugin check + plugin shot --act"]
    Verify --> Ship["Git Tag vX.Y.Z + Topic orca-plugin + orca plugin release-entry -> Catalog"]
```

---

## Core Concepts

### Skill vs. MCP Server vs. Orca Plugin — Choosing the Right Extension Layer

Before writing code, pick the lightest extension mechanism that solves your problem:

| Dimension | Agent Skill (`SKILL.md`) | MCP Server (`orca mcp`) | Orca Plugin (`orca-plugin.json`) |
| :--- | :--- | :--- | :--- |
| **Primary Consumer** | AI coding agents | AI coding agents | Human developer UI **and** Orca host lifecycle |
| **What It Contributes** | Domain workflows, CLI playbooks, checklists, quizzes | External tools, resources, and live data over `stdio` or Streamable HTTP | Themes, syntaxes, right-sidebar panels, custom file editors, palette commands, status bar items, event reactions, and pre/post hooks |
| **Runtime Cost** | Zero until an agent loads the markdown | Spawns `stdio` process or connects via HTTP per agent session | `data`/`declarative` run zero code; workers sleep when idle and wake on events/requests |
| **Best Use Case** | Teaching agents *how* your team reviews PRs or runs quizzes (like `.agents/skills/`) | Giving Claude, Codex, or OpenCode structured access to Sentry, Postgres, or internal docs | Adding visual dashboards to Orca, enforcing `agent.prompt.before` guards, or **bundling team MCP servers** via `contributes.mcpServers` |

Notice how they compose cleanly: a declarative Orca plugin can distribute a team's remote or `stdio` MCP server (`contributes.mcpServers`) alongside custom status bar buttons and shortcuts in one installable repository!

### The `orca-plugin.json` Execution Profiles & `--approve` Consent Model

Every format-2 manifest (`"manifestVersion": 2`) must declare the **lowest** `execution` profile that covers its `contributes` block:

1. **`"data"` (Zero approval required):** App themes (`themes`), terminal palettes (`terminalThemes`), file icon sets (`iconThemes`), TextMate grammars (`syntaxes`), fonts (`fonts`), and UI translations (`languagePacks`). Installs and enables immediately with no prompt.
2. **`"declarative"` (Explicit approval, runs no custom code):** Command palette bindings to built-in Orca actions (`commands[].action`), `keybindings`, `statusBarItems`, `vmRecipes`, and `mcpServers`.
3. **`"sandboxed-ui"` (Isolated UI code):** Right-sidebar panels (`panels` using `"ui": "components"` or `"ui": "html"`) and `customEditors` / `newFiles`. Runs inside an isolated frame with **no external network access** and no direct filesystem path exposure.
4. **`"trusted-worker"` (Out-of-process Node worker):** Enables `main` (`src/worker.ts`), `contributes.events`, `contributes.hooks`, custom commands without a built-in `action`, and up to 32 explicit `capabilities` (`{ "kind": "agent:read" }`, `{ "kind": "workspace:read" }`, `{ "kind": "storage:own" }`, `{ "kind": "notifications:show" }`, `{ "kind": "terminal:send" }`, etc.).

> [!IMPORTANT]
> **How `--approve <fingerprint>` Protects Your Machine**
> Whenever you install, enable, or `dev watch` any plugin above `"data"`, Orca refuses to run code on the first call and exits with code `3` (`error.code === "approval_required"`). The JSON payload lists every execution grant, capability, publisher, repository, and a cryptographic `--approve <fingerprint>` bound to those exact files and permissions.
> - **Always inspect and confirm grants with the human user first.**
> - **Never fabricate a fingerprint or approve silently on a user's behalf.** If an edit adds a new capability or command, Orca invalidates the old grant (`approval_stale`) and issues a fresh fingerprint.

### Build-less UI Panels vs. Out-of-Process Node Worker

Orca plugins require **no bundler or build watcher** for TypeScript and JSX:

- **Direct `.ts` / `.tsx` Loading:** Orca strips types and compiles JSX on load. Run `orca plugin types <dir>` so `.orca/types/` provides full autocomplete, and run `npx tsc -p .` when you want static type-checking.
- **Components Panels (`"ui": "components"`):** Import semantic UI primitives (`Stack`, `Row`, `Card`, `Heading`, `Text`, `Badge`, `Button`, `Input`, `Table`, `RelativeTime`) and reactive state (`atom`, `derived`, `read`, `set`, `update`) directly from `'orca'`. There are no React hooks or raw DOM tags—keyed atoms (`atom('filter', 'all', { persist: 'plugin' })`) survive hot reloads automatically. Panels only import `'orca'`, `'orca/*'`, and relative files (`./protocol`).
- **Node Worker (`main`):** Must `export default function activate(orca: OrcaWorkerApi)` (a named `export function activate` is ignored!). Because saving `worker.ts` restarts the worker process and clears in-memory variables, persist durable state in `orca.storage` (`{ "kind": "storage:own" }`). Panels talk to the worker through typed contracts in `src/protocol.ts` via `plugin.request(...)` and `orca.panels.handle(...)`.

---

## Hands-on Examples

### Example 1: Inspect Host MCP Servers & Manage Installed Plugins

Start by auditing what MCP servers and plugins are already active on your Orca host.

**Step 1: List configured MCP servers**

```bash
orca mcp list --json
```

**Expected Feedback:** A JSON array detailing each MCP server's ID, name, transport (`stdio` command or Streamable HTTP URL), `sourcePluginKey` (if contributed by an Orca plugin under *Settings → MCP servers → From plugins*), agent exclusions, and workspace assignment counts.

**Step 2: Ensure the plugin system is enabled and inspect installed plugins & catalogs**

```bash
orca plugin system on --json
orca plugin list --json
orca plugin catalog list --json
```

When installing a plugin from a catalog or GitHub (`owner/repo[@ref]`), content-only themes install in one step, while code plugins follow the two-step `--approve` flow:

```bash
# 1. Pure data plugin (theme / syntax): installs immediately without approval
orca plugin install stablyai/orca-gleam-syntax --json

# 2. Code or declarative plugin: first run exits 3 and prints requested grants + fingerprint
orca plugin install ./10-plugins-and-extensions --json
# Review error.data.grants with the user, then re-run with the exact printed fingerprint:
# orca plugin install ./10-plugins-and-extensions --approve ap1-... --json
```

---

### Example 2: Scaffold a Worker-Backed Sidebar Plugin & Generate TypeScript Typings

Let's build **Agent Pulse**—a sidebar panel backed by a Node worker that counts whenever an agent enters the `blocked` or `waiting` state (meaning it needs human attention) and exposes a command palette reset action.

**Step 1: Scaffold from the `worker-panel` template in a scratch directory**

*(Omit `--publisher`; for `engines.orca >= 1.4.246`, Orca derives the publisher automatically from your Git repo owner or `local` during folder development.)*

```bash
mkdir -p /tmp/orca-plugin-lab
orca plugin create /tmp/orca-plugin-lab/agent-pulse \
  --template worker-panel \
  --id agent-pulse \
  --name "Agent Pulse" \
  --json

orca plugin types /tmp/orca-plugin-lab/agent-pulse --json
```

**Step 2: Update `orca-plugin.json` to subscribe to `agent.status.changed` and add a palette command**

Replace `/tmp/orca-plugin-lab/agent-pulse/orca-plugin.json` with:

```json
{
  "manifestVersion": 2,
  "id": "agent-pulse",
  "name": "Agent Pulse",
  "version": "0.1.0",
  "description": "Tracks agents waiting for human input in a live sidebar panel.",
  "engines": {
    "orca": ">=1.4.246"
  },
  "execution": "trusted-worker",
  "pluginApi": 1,
  "main": "src/worker.ts",
  "contributes": {
    "panels": [
      {
        "id": "pulse",
        "title": "Agent Pulse",
        "icon": "activity",
        "entry": "src/panel.tsx",
        "ui": "components"
      }
    ],
    "commands": [
      {
        "id": "pulse.reset",
        "title": "Agent Pulse: Reset Blocked Counter",
        "when": "global"
      }
    ],
    "events": [
      {
        "on": "agent.status.changed"
      }
    ]
  },
  "capabilities": [
    { "kind": "agent:read" },
    { "kind": "storage:own" },
    { "kind": "notifications:show" }
  ]
}
```

**Step 3: Define the shared RPC contract, Worker (`src/worker.ts`), and Components Panel (`src/panel.tsx`)**

In `src/protocol.ts`:

```typescript
export interface PulseState {
  blockedCount: number
  lastUpdatedAt: number | null
}

declare module 'orca' {
  interface PluginRequests {
    'pulse.get': { output: PulseState }
    'pulse.reset': { output: PulseState }
  }
  interface PluginPanelEvents {
    'pulse.updated': PulseState
  }
}
```

In `src/worker.ts`:

```typescript
import type { OrcaWorkerApi } from 'orca/worker'
import type { PulseState } from './protocol'

const STORAGE_KEY = 'pulseState'

async function readState(orca: OrcaWorkerApi): Promise<PulseState> {
  const saved = await orca.storage.get(STORAGE_KEY)
  if (saved && typeof saved === 'object' && 'blockedCount' in saved) {
    return saved as PulseState
  }
  return { blockedCount: 0, lastUpdatedAt: null }
}

export default function activate(orca: OrcaWorkerApi): void {
  orca.panels.handle('pulse.get', async () => readState(orca))

  const resetCounter = async (): Promise<PulseState> => {
    const next: PulseState = { blockedCount: 0, lastUpdatedAt: Date.now() }
    await orca.storage.set(STORAGE_KEY, next)
    orca.panels.post('pulse.updated', next)
    return next
  }

  orca.panels.handle('pulse.reset', resetCounter)
  orca.commands.register('pulse.reset', async () => {
    await resetCounter()
  })

  orca.events.on('agent.status.changed', async (event) => {
    if (event.state !== 'blocked' && event.state !== 'waiting') return
    const current = await readState(orca)
    const next: PulseState = {
      blockedCount: current.blockedCount + 1,
      lastUpdatedAt: event.receivedAt
    }
    await orca.storage.set(STORAGE_KEY, next)
    orca.panels.post('pulse.updated', next)
  })
}
```

In `src/panel.tsx`:

```tsx
import {
  atom,
  Badge,
  Button,
  Card,
  Heading,
  plugin,
  read,
  RelativeTime,
  Row,
  set,
  Stack,
  Text,
  type PanelContext
} from 'orca'
import type { PulseState } from './protocol'

const pulse = atom<PulseState>({ blockedCount: 0, lastUpdatedAt: null })

async function clearCount(): Promise<void> {
  const next = await plugin.request('pulse.reset')
  set(pulse, next)
}

export function setup(ctx: PanelContext): void {
  ctx.subscriptions.push(plugin.on('pulse.updated', (next) => set(pulse, next)))
  void plugin.request('pulse.get').then((initial) => set(pulse, initial))
}

export default function PulsePanel() {
  const state = read(pulse)
  return (
    <Stack gap="md">
      <Row justify="between" align="center">
        <Heading level={2}>Agent Pulse</Heading>
        <Badge tone={state.blockedCount > 0 ? 'warning' : 'success'}>
          {state.blockedCount} attention events
        </Badge>
      </Row>
      <Card title="Human Attention Monitor" description="Counts agents entering blocked or waiting states.">
        <Stack gap="sm">
          {state.lastUpdatedAt !== null ? (
            <Text muted size="xs">
              Last activity <RelativeTime at={state.lastUpdatedAt} />
            </Text>
          ) : (
            <Text muted size="xs">No blocked agent events recorded yet.</Text>
          )}
          <Button variant="outline" icon="refresh" onPress={clearCount}>
            Reset Counter
          </Button>
        </Stack>
      </Card>
    </Stack>
  )
}
```

---

### Example 3: Live Hot-Reload with `dev watch` & Simulate Events via `dev emit`

Now run the live development loop and fire synthetic agent events without waiting for a real long-running agent to block.

**Step 1: Start `plugin dev watch` with automatic checks and PNG captures**

```bash
orca plugin dev watch /tmp/orca-plugin-lab/agent-pulse \
  --check \
  --shot /tmp/orca-plugin-lab/agent-pulse/.orca/shots \
  --json
```

On first launch, `dev watch` exits with code `3` (`approval_required`) and prints the exact `--approve <fingerprint>` flag for `trusted-worker` + `agent:read`, `storage:own`, `notifications:show`. Review those grants, then re-run `dev watch` with `--approve <fingerprint>`. Keep it streaming in one terminal!

**Step 2: Open the sidebar panel in Orca and inject a synthetic event**

In a second terminal, open the panel in Orca's right sidebar, simulate a `blocked` agent event with `dev emit`, and test the worker RPC directly via `dev request`:

```bash
# Show the panel in Orca's right sidebar
orca plugin open local.agent-pulse --panel pulse --json

# Fire a synthetic agent.status.changed event at the worker and open panels
orca plugin dev emit /tmp/orca-plugin-lab/agent-pulse agent.status.changed \
  --data '{"workspaceId":null,"paneKey":"tab-1:pane-1","state":"blocked","receivedAt":1735000000000}' \
  --json

# Query the worker's RPC handler directly from the CLI
orca plugin dev request /tmp/orca-plugin-lab/agent-pulse pulse.get --json
```

**Expected Feedback:** The `dev request` command immediately returns `{"blockedCount": 1, "lastUpdatedAt": 1735000000000}`, the live sidebar badge switches to warning tone (`1 attention events`), and every file save in `src/` emits `reloaded`, `check`, and a fresh PNG `shot` path in your `dev watch` stream.

---

### Example 4: Visual Regression with `plugin shot`, Validation & Publishing `release-entry`

Before shipping a plugin to teammates or the community catalog, run the offline and visual verification suite.

**Step 1: Validate, render-check, test, and capture interactive screenshots**

```bash
orca plugin validate /tmp/orca-plugin-lab/agent-pulse --json
orca plugin inspect /tmp/orca-plugin-lab/agent-pulse --json
orca plugin check /tmp/orca-plugin-lab/agent-pulse --json
orca plugin test /tmp/orca-plugin-lab/agent-pulse --json

# Capture the live panel PNG—or simulate pressing "Reset Counter" first with --act
orca plugin shot local.agent-pulse \
  --panel pulse \
  --out /tmp/orca-plugin-lab/agent-pulse/.orca/shots/verified-panel.png \
  --json
```

*(Tip: When Orca's window is hidden or minimized, you can also pass `--act '[{"press":{"text":"Reset Counter"}}]'` and `--theme dark` or `--theme light` to verify interactive states without disturbing your desktop.)*

**Step 2: Tag a Git release and generate the catalog `release-entry`**

Publishing is public and uses your GitHub identity—only push when you intend to release:

```bash
cd /tmp/orca-plugin-lab/agent-pulse
git init && git add .
git commit -m "feat(plugin): initial agent-pulse release"
git tag v0.1.0

# Generate the deterministic SHA-256 catalog entry for committed HEAD
orca plugin release-entry . --json
```

Push the repository to GitHub, add the `orca-plugin` repository topic, and paste the JSON printed by `orca plugin release-entry` into your team or community `orca-catalog.json`!

---

## Companion Templates

This chapter ships two copy-paste templates right in `10-plugins-and-extensions/`—and you can validate the included `orca-plugin.json` immediately without creating extra source files:

| Template File | Purpose | Quick Copy / Run Command |
| :--- | :--- | :--- |
| [orca-plugin.json](./orca-plugin.json) | Production-ready `manifestVersion: 2` (`declarative`) plugin manifest bundling workspace palette commands, `Mod+Shift+J` shortcut, status bar button, and a team `mcpServers` entry. | `cp 10-plugins-and-extensions/orca-plugin.json ./my-team-pack/` |
| [plugin-dev-loop.sh](./plugin-dev-loop.sh) | One-command quality gate & watch wrapper (`validate` \| `gate` \| `watch`) covering `types`, `validate`, `inspect`, `check`, `test`, and `dev watch --check --shot`. | `cp 10-plugins-and-extensions/plugin-dev-loop.sh ./my-plugin/` |

Verify this chapter's template manifest against your local Orca CLI right now:

```bash
chmod +x ./10-plugins-and-extensions/plugin-dev-loop.sh
./10-plugins-and-extensions/plugin-dev-loop.sh validate ./10-plugins-and-extensions
```

---

## Best Practices: Do's & Don'ts

| ✅ Do | ❌ Don't |
| :--- | :--- |
| **Pick the lowest `execution` profile** (`data` → `declarative` → `sandboxed-ui` → `trusted-worker`) and request only the `capabilities` you call. | **Don't default every plugin to `trusted-worker`** or hoard unused capabilities—users review every grant before approving. |
| **Omit the deprecated `publisher` field** in format-2 manifests (`engines.orca >= 1.4.246`) and use a clean kebab-case `id`. | **Don't start your plugin `id` with `orca-`** or use reserved owners (`stablyai`, `official`, `anthropic`, `openai`, `github`)—non-official installs will be rejected. |
| **Use keyed atoms (`atom('draft', '', { persist: 'plugin' })`) and `<RelativeTime at={ms} />`** in `components` panels, mutating state only inside event handlers. | **Don't call `set()` / `update()` during render**, don't poll `setInterval` just to tick timestamps, and don't call `fetch('https://...')` inside panels (panels have zero network access). |
| **Use `export default function activate(orca)` in `main`** and store durable counters/caches in `orca.storage`. | **Don't write a named `export function activate`** (Orca never calls it) or rely on module-level variables surviving worker saves/restarts. |
| **Show `orca plugin inspect` / `error.data` grants to the user** whenever exit code `3` (`approval_required`) appears, and wait for explicit consent. | **Don't guess or reuse stale `--approve` fingerprints** across capability edits, and never auto-approve code execution without asking. |

---

## Troubleshooting

| Error Code / Symptom | Likely Cause | Fix |
| :--- | :--- | :--- |
| `plugin_system_disabled` | Host-wide plugin execution is currently turned off. | Run `orca plugin system on --json` or click **Turn on plugins** under `Orca Settings → Plugins`. |
| `approval_required` / `approval_stale` (Exit code `3`) | Plugin runs code, declares actions/MCP servers, or added new capabilities/commands since its last approval. | Read `error.data` from the `--json` output, confirm the requested access list with the user, and re-run the exact command with the newly printed `--approve <fingerprint>`. |
| `plugin_invalid` (Exit code `2`) | Unknown manifest key, `engines.orca` older than a field's `Since` version, missing entry file, or unguarded `orca.host.call('...')` outside the surface's profile. | Run `orca plugin validate <dir> --json` and fix each item in `error.data.errors` (e.g., raise `engines.orca` to `">=1.4.300"` when using `mcpServers` or `statusBarItems[].alignment`). |
| `plugin_check_failed` (Exit code `1`) | A `components` panel threw during headless scenario render, or a panel/editor imported a bare npm specifier like `import React from 'react'`. | Panels may import only `'orca'`, `'orca/*'`, and relative paths. Vendor ESM files locally or pre-bundle third-party libraries with `--external:orca --external:'orca/*'`. |
| `unknown_method` or `pendingRequests > 0` in `shot` | Panel called `plugin.request('foo')`, but the worker never registered `orca.panels.handle('foo', ...)` or used a named `export function activate`. | Ensure `src/worker.ts` uses `export default function activate(orca)`, inspect `orca plugin logs <plugin-key> --json`, and verify the handler with `orca plugin dev request <dir> foo --json`. |
| `git_auth_failed` during `plugin install` | The Orca host's Git credential helper or SSH agent cannot read a private repository (inline URL tokens are refused for security). | Authenticate Git on the Orca host (`gh auth setup-git`, `osxkeychain`, or SSH agent) and retry `orca plugin install`. |

---

## Self-Check & Next Steps

Congratulations on reaching the final chapter of the **Orca How-To Playbook**! Put your mastery of MCP management, manifest security profiles, and the build-less plugin dev loop to the test:

```text
/lesson-quiz 10-plugins-and-extensions
```

Want a full-book readiness check across all 10 modules? Run:

```text
/self-assessment
```

- **Official Documentation:** [https://orca.dev/docs](https://orca.dev/docs)
- **Built-in Authoring Reference:** Run `orca skills get orca-plugin-authoring` (and `--reference references/manifest.md` / `references/components.md` / `references/testing.md`) for complete host API tables.

---

[← Previous: 09. Computer Use & Mobile Emulators](../09-computer-use-and-emulators/README.md) | [Back to Learning Roadmap →](../LEARNING-ROADMAP.md)
