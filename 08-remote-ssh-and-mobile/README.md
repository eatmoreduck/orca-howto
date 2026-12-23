🌐 **English** | [简体中文](../zh/08-remote-ssh-and-mobile/README.md)

# 08. Remote Runtime, SSH Hosts & Mobile Companion

> **Break free from laptop RAM limits and sleeping lids—offload heavy builds to SSH hosts, run 24/7 headless `orca serve` runtimes, spin up disposable per-workspace cloud sandboxes, and unblock agents from your phone with end-to-end encryption.**

- **Difficulty**: Intermediate+
- **Estimated Time**: 1 hour
- **Prerequisites**: [07. Orca Bots & Scheduled Automations](../07-orca-bots-and-automations/README.md)

> [!TIP]
> **Cross-Platform CLI Binary**: Inside any Orca-managed terminal or agent session, prefer `"${ORCA_CLI_COMMAND:-orca}"`. On macOS or Windows external terminals, run `orca`. On **Linux external terminals** (including remote Linux SSH servers!), always run `orca-ide` if `/usr/bin/orca` resolves to the GNOME screen reader.

---

## 1. Quick Reference

| Capability / Goal | Key Flags & Concepts | Exact `orca` CLI Command |
| :--- | :--- | :--- |
| **Start a headless Orca server** | `--port`, `--bind`, `--pairing-address`, `--refuse-public`, `--supervise`, `--mobile-pairing` | `orca serve --port 6768 --bind 100.64.1.20 --pairing-address 100.64.1.20 --refuse-public --supervise` |
| **Pair a running host without restart** | `--mobile`, `--relay`, `--address`, `--rotate` | `orca pair --mobile [--address <tailscale-ip>]` or `orca pair --mobile --relay` |
| **Audit / revoke paired devices** | Server-local device registry | `orca pair devices` / `orca pair revoke <device-id>` |
| **Save & manage paired Orca servers** | Routed via `--environment <name>` | `orca environment add --name <name> --pairing-code <code>`, `orca environment list\|show\|rm\|status` |
| **Inspect & remove SSH targets** | Targeted via `--host ssh:<target-id>` | `orca host list [--include-wsl]`, `orca host rm --host ssh:<target-id>` |
| **Validate a workspace VM recipe** | Static dry-run first; `--provision` for live E2E test | `orca vm recipe doctor <recipe-id> [--repo-path <path>] [--provision] [--json]` |
| **Verify tools & auth inside a VM** | Checks git, agent sign-in, push access, disk & setup | `orca vm env doctor [--path <worktree>] [--run-setup] [--json]` |
| **Wake a sleeping recipe VM** | Resumes suspended environment and opens worktree | `orca worktree activate --worktree <selector> --environment <env>` |
| **Inspect detected remote ports** | Lists listening ports across workspaces | `orca ports [--worktree <selector>] [--all]` |

---

## 2. Distributed Runtime Topology

Orca decouples **where you view and steer work** (your MacBook, Windows/Linux desktop, or iOS/Android phone) from **where terminals, agents, and builds actually execute**.

```mermaid
flowchart LR
    subgraph Clients["Control Surfaces (End-to-End Encrypted)"]
        Desktop["Local Orca Desktop App (macOS / Windows / Linux)"]
        Mobile["Orca Mobile App (iOS / Android Companion)"]
    end

    subgraph Compute["Three Remote Compute Modes"]
        Serve["1. Always-On 'orca serve' Host (24/7 Agents, Bots & Cron Automations)"]
        SSH["2. Any SSH Dev Machine ('--host ssh:<id>' High-RAM Worktrees)"]
        Recipe["3. Per-Workspace Recipe Sandboxes ('orca.yaml' On-Demand Cloud VMs / Containers)"]
    end

    Desktop <-->|"E2EE Pairing (--environment)"| Serve
    Mobile <-->|"QR / Relay Pairing (Push & Quick Reply)"| Serve
    Mobile <-->|"LAN / Tailscale / Relay Pairing"| Desktop
    Desktop <-->|"Managed SSH Relay & Port Forwarding"| SSH
    Desktop <-->|"create / suspend / resume / destroy"| Recipe
```

---

## 3. Core Concepts

### 3.1 Choosing the Right Remote Model: SSH Host vs. Paired Orca Server vs. Per-Workspace Recipes

Orca supports three distinct remote execution topologies. Picking the right one saves hours of setup—and understanding how the CLI addresses each one prevents the #1 remote routing mistake:

| Dimension | 1. SSH Target Host | 2. Paired Remote Orca Server (`orca serve`) | 3. Per-Workspace Environment Recipe (`environmentRecipes`) |
| :--- | :--- | :--- | :--- |
| **How it works** | Your local Orca desktop dials into an ordinary SSH machine (`~/.ssh/config`) to manage remote Git worktrees and terminals. | A remote machine runs `orca serve` independently as a full headless Orca runtime; your desktop or phone attaches as a client. | Creating a workspace triggers lifecycle scripts (`create`, `suspend`, `resume`, `destroy`) in `orca.yaml` to boot a fresh cloud VM or container. |
| **CLI selector flag** | `--host ssh:<target-id>` (from `orca host list`) | `--environment <name>` (from `orca environment list`) | Defined in `orca.yaml`; woken via `orca worktree activate --environment <env>` |
| **Runs while laptop sleeps?** | Only while the desktop owning the SSH session is awake (terminals persist on the host and auto-reconnect). | **Yes — 24/7 autonomous execution** for agents, Orca Bots, and scheduled automations. | **Yes** (in Orca-server recipe mode); automatically suspends on idle and destroys on worktree deletion. |
| **Isolation level** | Shared host OS across worktrees | Shared dedicated server across workspaces & bots | **Strict hardware/VM isolation per workspace** |
| **Best for** | Offloading heavy Rust / C++ / Docker builds to a beefy cloud devbox. | Running an always-on home-lab Mac mini or Linux server for 24/7 Bots and mobile access. | Untrusted spikes, clean-room E2E benchmarks, or bursty 10-agent parallel swarms. |

> [!IMPORTANT]
> **`--host` vs. `--environment` — Never Mix Them Up**: As `orca host list --help` highlights, a **paired Orca server** is a runtime connection selected with `--environment <name>`, whereas an **SSH target** is a machine reached by your local runtime and selected with `--host ssh:<target-id>`. Passing one flag where the other belongs is the most common cause of *"missing host"* or empty workspace listings.

### 3.2 Close Your Laptop, Keep Shipping: 24/7 Continuity & Mobile Push

When an agent or Chapter 07 Orca Bot runs solely on your laptop, closing the lid suspends the OS—freezing active builds, missing `09:00` cron triggers, and dropping Slack webhook responses.

By running `orca serve --supervise` on an always-on machine (a spare Mac mini, Linux workstation, or private cloud VM over Tailscale):
- **Long-running agents and scheduled automations keep executing 24/7** even when every desktop window and mobile app is closed.
- **Supervised terminal daemon resilience**: Under `--supervise`, `orca serve` coordinates with its terminal daemon so active agent sessions survive server restarts and updates, backing off automatically if a startup error occurs.
- **Human-in-the-loop from anywhere**: Pair the **Orca Mobile** app (iOS / Android) to that server. When an agent hits an architectural fork or a Bot moves an item to `Needs you`, your phone receives an actionable push notification so you can review the diff summary, tap an approval option, and let the agent finish opening the PR while you are away from your desk.

### 3.3 End-to-End Encryption (E2EE) & Network Exposure Guardrails (`--refuse-public`)

Remote coding tools hold keys to your source code and production CLIs, so Orca enforces defense-in-depth networking by default:

- **End-to-End Encrypted Pairing**: Every pairing link (`orca://pair?...`) establishes an authenticated, end-to-end encrypted channel tied to unique device tokens (`orca-e2ee-keypair.json` and `orca-devices.json`). Each fresh `orca serve` boot retires any unused pairing link printed by the previous start.
- **Private-Network Default + `--refuse-public` Hard Lock**: Out of the box, `orca serve` accepts connections only from `localhost`, private LAN ranges (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, link-local, `fc00::/7`), and **Tailscale** (`100.64.0.0/10`, `fd7a:115c:a1e0::/48`). Adding `--refuse-public` guarantees that **public IP addresses are rejected in every case** (and cannot be combined with `--allow-public`), making accidental internet exposure impossible even if a firewall rule is misconfigured.
- **Desktop GUI Control Is Denied by Default**: Pairing another Orca client or phone **never** grants remote desktop GUI control (`orca computer`) unless the host explicitly opts in with `--grant-desktop-control`.
- **Snapshot Identity Hygiene**: Never bake an already-started Orca user-data directory into a shared VM image! If two VMs clone the same `orca-devices.json` and `orca-e2ee-keypair.json`, they will share pairing identities. Always snapshot *before* running `orca serve`, or set a unique `ORCA_INSTANCE_ID` / run `orca serve reset-identity` on cloned machines.

---

## 4. Hands-on Examples

### Example 1: Connect an SSH Host and Spawn a High-RAM Remote Worktree

Suppose your laptop struggles when running three Dockerized integration suites in parallel, and you have a 64 GB Linux dev server reachable via SSH (`devbox` in `~/.ssh/config`).

**Step 1 — Register or verify your SSH host in Orca**

Orca passively imports aliases from `~/.ssh/config` (or you can add one manually in **Settings → SSH Hosts**). List all targetable machines and grab the `ssh:<target-id>` selector:

```bash
orca host list
```

**Expected output**: You will see `this machine` alongside your SSH host (for example, `ssh:ssh-1783599077486-fyasux`, platform `linux`, connection status).

**Step 2 — Clone or import your project on the SSH host and create a remote worktree**

Set up the project once via the Orca sidebar (**Add Project → SSH Host**) or import an existing remote checkout, then launch a remote worktree + coding agent directly from the CLI:

```bash
# Import an existing repo folder on the remote SSH machine (if not already registered)
orca project setup-existing-folder \
  --project github:acme/platform \
  --host ssh:ssh-1783599077486-fyasux \
  --path /home/ubuntu/src/platform

# Spawn an isolated Git worktree and start Claude directly on the 64 GB SSH host
orca worktree create \
  --project github:acme/platform \
  --host ssh:ssh-1783599077486-fyasux \
  --name perf-load-test \
  --agent claude \
  --prompt "Run the full integration test suite and profile memory hotspots."
```

**Step 3 — Inspect auto-detected remote ports**

When your remote terminal spins up a dev server (for example, `pnpm dev` on port `3000`), Orca detects listening ports automatically and forwards them for seamless local preview:

```bash
orca ports --worktree name:perf-load-test
```

*(If you ever retire an old SSH devbox and don't want `~/.ssh/config` passive import to re-add it, remove it cleanly with `orca host rm --host ssh:ssh-1783599077486-fyasux`.)*

---

### Example 2: Deploy Always-On `orca serve --supervise` and Pair It with `orca environment add`

Let's turn a Tailscale-connected Linux box or headless Mac mini (at Tailscale IP `100.64.1.20`) into a 24/7 Orca runtime server and attach your laptop to it.

**Step 1 — Start `orca serve` locked to your Tailscale IP on the remote machine**

SSH into your always-on server and launch `orca serve` bound strictly to its Tailscale interface with `--refuse-public` and `--supervise`:

```bash
# Note for headless macOS over SSH (when no GUI user is logged in on screen):
# prefix with ORCA_SERVE_RUNTIME=orcad so Orca runs the Node daemon instead of Electron.
orca serve \
  --port 6768 \
  --bind 100.64.1.20 \
  --pairing-address 100.64.1.20 \
  --refuse-public \
  --supervise
```

**Expected feedback**: `orca serve` prints the bound endpoint (`100.64.1.20:6768`), confirms public addresses are refused, and outputs a one-time pairing code (`orca://pair?...`).

**Step 2 — Save the remote server on your laptop with `orca environment add`**

Back on your local laptop terminal (or via **Settings → Remote Orca Servers → Add Server**), save the pairing code under a memorable name:

```bash
# Save the remote runtime into your local pairing store
orca environment add \
  --name homelab-server \
  --pairing-code "orca://pair?..."

# Verify saved environments and query the remote server's readiness
orca environment list
orca status --environment homelab-server
```

**Step 3 — Launch agents or inspect worktrees on the paired server**

Now any Orca command that accepts `--environment` (or the `ORCA_ENVIRONMENT=homelab-server` env var) executes directly against your 24/7 server:

```bash
orca worktree list --environment homelab-server
orca automations list --environment homelab-server
```

---

### Example 3: Author `environmentRecipes` in `orca.yaml` and Validate Disposable Sandboxes with `orca vm recipe doctor`

When you want **every new workspace** to get its own clean, disposable cloud VM or container—booted from an authenticated snapshot in seconds, suspended when idle, and destroyed when the worktree is deleted—configure `environmentRecipes` in your repository's `orca.yaml`.

**Step 1 — Copy the starter `orca.yaml` recipe definition to your primary branch**

> [!WARNING]
> Orca's workspace composer reads `environmentRecipes` from the **primary checkout** (e.g., `main`). While `orca vm recipe doctor` works on any branch, a recipe that exists only on an unmerged feature branch will not appear in the UI **"Run on"** picker until merged.

Copy [`./per-workspace-orca.yaml`](./per-workspace-orca.yaml) (or merge its `environmentRecipes` block into your repo's `orca.yaml`), wiring `create`, `suspend`, `resume`, and `destroy` to executable lifecycle scripts under `./scripts/orca-vm/`. Inside your `create` script (in Orca-server mode), start the remote runtime with `--recipe-json`:

```bash
# Inside the remote sandbox VM: prints { schemaVersion, pairingCode, projectRoot } and stays running
orca serve \
  --port "$PORT" \
  --project-root "/workspace/repo" \
  --pairing-address "$EXTERNAL_WSS_URL" \
  --recipe-json
```

**Step 2 — Run the free static doctor, then the live `--provision` self-test**

Never spend cloud credits debugging typos. Run the static dry-run first, resolve **every `fail` and every `warn`** (warnings still leave `ok: true`, so read every check!), and then run `--provision` to test `create` → JSON contract validation → `destroy` end-to-end:

```bash
# 1. Free static check: verifies script paths, executable bits, and suspend/resume pairing
orca vm recipe doctor cloud-sandbox --repo-path . --json

# 2. Live E2E self-test: provisions one sandbox, validates recipe JSON, and runs destroy cleanup
orca vm recipe doctor cloud-sandbox --provision --json
```

**Step 3 — Verify agent readiness inside the VM and wake sleeping sandboxes**

Once a workspace is running on your recipe environment, run `vm env doctor` from a terminal **inside** that VM to verify `git`, agent CLI sign-in (authenticated via device-auth, e.g., `codex login --device-auth`), push permissions, and `orca.yaml` setup hooks. Later, after an idle sandbox suspends to save money, wake it on demand from your desktop:

```bash
# Inside the sandbox terminal: check toolchains, agent login, git push dry-run, and free disk
orca vm env doctor --json

# On your local desktop: wake a sleeping recipe VM and reopen its worktree
orca worktree activate --worktree branch:feat-billing-v2 --environment cloud-sandbox
```

---

### Example 4: Pair the iOS / Android Orca Mobile App to Unblock Agents Away from Your Desk

With your agents running on your desktop or `orca serve` host, let's pair the **Orca Mobile** companion app without restarting anything.

**Step 1 — Generate a mobile QR pairing offer on the running host**

Run `orca pair --mobile` on the machine hosting your agents:

```bash
# Option A: Same Wi-Fi LAN or Tailscale tailnet (specify Tailscale IP if using Tailscale)
orca pair --mobile --address 100.64.1.20

# Option B: Pair across networks via Orca Relay (requires host signed in via `orca auth login`)
orca pair --mobile --relay
```

**Step 2 — Scan from Orca Mobile and test a remote approval**

1. Open **Orca Mobile** on iOS or Android and scan the QR code printed in your terminal.
2. Start a task or trigger a Bot decision (`orca bot item set <n> --status needs-you --ask "Ship hotfix PR #418 now?" --option "Yes, mark ready" --option "Wait for QA"`).
3. Lock your computer and check your phone: tap the quick-reply option or send a follow-up prompt directly into the live agent chat.

**Step 3 — Audit or revoke mobile access anytime**

If you upgrade or lose a phone, list paired devices directly on the server and revoke its token immediately (or rotate unused links with `orca pair --mobile --rotate`):

```bash
orca pair devices
orca pair revoke <device-id>
```

---

## 5. Companion Templates

| File | Purpose | Quick-Copy / Run Command |
| :--- | :--- | :--- |
| [`./orca-serve-headless.sh`](./orca-serve-headless.sh) | Production wrapper for `orca serve`: enforces `--refuse-public`, supports Tailscale `--bind` / `--pairing-address`, enables `--supervise`, auto-handles headless macOS SSH (`ORCA_SERVE_RUNTIME=orcad`), and includes a `--pair-mobile` helper. | `chmod +x ./orca-serve-headless.sh && ./orca-serve-headless.sh --dry-run` |
| [`./per-workspace-orca.yaml`](./per-workspace-orca.yaml) | Verified `orca.yaml` template showcasing `environmentRecipes` for both **Orca-server cloud sandboxes** (`create`/`suspend`/`resume`/`destroy`, `timeoutSeconds`, `passEnv`) and **Direct SSH hosts**, ready for `orca vm recipe doctor`. | `cp ./per-workspace-orca.yaml /path/to/repo/orca.yaml` |

---

## 6. Best Practices: Do's & Don'ts

| ✅ Do | ❌ Don't |
| :--- | :--- |
| **Bind headless servers to Tailscale (`100.64.x.x`) or private LAN IPs and pass `--refuse-public`** so public internet traffic is unconditionally blocked. | **Don't mix up `--host ssh:<id>` and `--environment <name>`**—use `--host` for SSH targets and `--environment` for paired `orca serve` runtimes. |
| **Run `orca serve --supervise` under `systemd` or `launchd`** so the terminal daemon persists across server restarts and updates. | **Don't snapshot a VM image after `orca serve` has already run on it** without deleting the Orca user-data directory first—otherwise every booted VM will share one `deviceToken` and E2EE keypair! |
| **Use device-auth login (e.g., `codex login --device-auth`) when building headless VM auth snapshots**, since headless machines have no local browser to catch loopback OAuth callbacks. | **Don't let recipe lifecycle scripts print progress logs to `stdout`**—`create` and `resume` must print **only** their single JSON result object on `stdout` (send all logs to `stderr`, `>&2`). |
| **Restrict environment variable leakage in recipes with `passEnv`** (e.g., `passEnv: [GH_TOKEN, GITHUB_TOKEN]`) so local desktop secrets aren't dumped into every script. | **Don't put credentials or API tokens inside `orca.yaml`, `userData`, or recipe state JSON files**—pass ephemeral tokens via provider `--env` and `GIT_ASKPASS`. |
| **Run `orca pair --mobile` against an already-running Orca host** whenever you want to add a phone without interrupting live terminals. | **Don't pass `--grant-desktop-control` unless you explicitly want a paired remote Orca client to drive the host's GUI (`orca computer`)**. |

---

## 7. Troubleshooting

| Symptom / Error | Root Cause | Exact Fix |
| :--- | :--- | :--- |
| On macOS over SSH, `orca serve` aborts at startup (Launch Services failure) or refuses for 30 minutes with **exit code `78`** | Packaged macOS Orca runs Electron by default, which requires an active GUI desktop login session. | Prefix the command with `ORCA_SERVE_RUNTIME=orcad` to run the headless Node server over SSH, and add `--force` once to clear the 30-minute cooldown after an aborted start. |
| `orca.yaml` has `environmentRecipes`, and `orca vm recipe doctor` passes, yet the recipe doesn't appear in Orca's **"Run on"** workspace picker | The workspace composer reads `environmentRecipes` strictly from the repository's **primary checkout** (e.g., `main`), not from an unmerged branch worktree. | Merge or copy the verified `orca.yaml` recipe entry onto your primary checkout branch. |
| `orca serve` refuses to start on a Linux server with an NFS / network home directory (SQLite / Unix socket or stale lock error) | Network filesystems often break Unix domain sockets or SQLite shared memory, or leave a lock after a reboot. | Point `ORCA_USER_DATA_PATH` to a private local-disk folder (e.g., `/var/lib/orca-user`), or inspect/clear a verified stale lock on Linux with `orca serve --reclaim-stale-lock [--data-root <dir>] --yes`. |
| `orca vm recipe doctor --provision` fails with malformed JSON even though the VM booted | An `echo` or provider CLI message wrote plain text to `stdout` ahead of the recipe JSON object. | Redirect every setup and provider CLI command inside `create` / `resume` to `stderr` (`>&2`), reserving `stdout` strictly for the final JSON payload. |
| `orca serve` exits immediately with **exit code `3`** | Another Orca desktop window or `orca serve` process is already serving the same user profile on this machine. | Use `orca pair` to connect to the already-running runtime instead of starting a second server, or set a separate `ORCA_USER_DATA_PATH` if you intentionally want an isolated profile. |

---

## 8. Self-Check & Next Steps

Verify your understanding of headless `orca serve` security, SSH targets vs. paired environments, per-workspace VM recipes, and mobile pairing by running:

```text
/lesson-quiz 08-remote-ssh-and-mobile
```

> *Verified against Orca `v1.4.320`. Official documentation: [https://orca.dev/docs](https://orca.dev/docs)*

---

[← Previous: 07. Orca Bots & Automations](../07-orca-bots-and-automations/README.md) | [Next: 09. Computer Use & Mobile Emulators →](../09-computer-use-and-emulators/README.md)
