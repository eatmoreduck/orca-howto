🌐 [English](../../08-remote-ssh-and-mobile/README.md) | **简体中文**

# 08. 远程运行、SSH 主机与手机端协同

> **彻底打破轻薄本内存瓶颈与“合盖即断连”的束缚——把重型编译卸载到远程 SSH 开发机，部署 24 小时常驻的 `orca serve` 无头运行时，按工作区动态拉起用完即焚的云端沙箱，并通过端到端加密的手机 App 随时随地拍板放行 PR。**

- **难度等级**：进阶+（Intermediate+）
- **预计耗时**：1 小时
- **前置章节**：[07. Orca Bots 与定时自动化](../07-orca-bots-and-automations/README.md)

> [!TIP]
> **跨平台 CLI 可执行文件提示**：在 Orca 托管终端或 Agent 会话内，优先使用 `"${ORCA_CLI_COMMAND:-orca}"`；在 macOS / Windows 外部终端中使用 `orca`；在 **Linux 外部终端（包括远程 Linux SSH 服务器）** 中，若 `/usr/bin/orca` 指向系统自带的 GNOME 屏幕阅读器，请务必使用 `orca-ide`。

---

## 1. 核心速查表

| 场景与目标 | 核心参数与机制 | `orca` CLI 核心命令 |
| :--- | :--- | :--- |
| **启动无头 Orca 运行时服务器** | `--port`、`--bind`、`--pairing-address`、`--refuse-public`、`--supervise`、`--mobile-pairing` | `orca serve --port 6768 --bind 100.64.1.20 --pairing-address 100.64.1.20 --refuse-public --supervise` |
| **不重启现有服务直接生成配对码** | `--mobile`、`--relay`、`--address`、`--rotate` | `orca pair --mobile [--address <tailscale-ip>]` 或 `orca pair --mobile --relay` |
| **审计或吊销已配对设备权限** | 仅限在服务端本机用户下执行 | `orca pair devices` / `orca pair revoke <device-id>` |
| **保存与管理配对的远程 Orca 服务器** | 后续命令通过 `--environment <名称>` 路由 | `orca environment add --name <名称> --pairing-code <配对码>`、`orca environment list\|show\|rm\|status` |
| **查看与移除 SSH 目标开发机** | 后续命令通过 `--host ssh:<target-id>` 指定 | `orca host list [--include-wsl]`、`orca host rm --host ssh:<target-id>` |
| **校验按工作区动态沙箱配方（Recipe）** | 默认零成本静态检查；加 `--provision` 实测全流程 | `orca vm recipe doctor <recipe-id> [--repo-path <路径>] [--provision] [--json]` |
| **自检沙箱内部工具链与 Agent 登录态** | 在沙箱终端内运行，检查 git、Agent 账号、磁盘与 setup | `orca vm env doctor [--path <worktree>] [--run-setup] [--json]` |
| **按需唤醒已休眠的沙箱环境** | 自动先调用 `resume` 唤醒底层 VM 再打开工作区 | `orca worktree activate --worktree <选择器> --environment <环境名>` |
| **查看工作区自动探测到的监听端口** | 支持远程开发服务端口检测与转发 | `orca ports [--worktree <选择器>] [--all]` |

---

## 2. 分布式运行拓扑可视化

Orca 将 **“你在哪里看界面与下指令”**（本地笔记本、台式机、iOS/Android 手机）与 **“终端、Agent 和编译进程实际在哪里跑”** 彻底解耦：

```mermaid
flowchart LR
    subgraph Clients["交互控制端 (E2EE 端到端加密)"]
        Desktop["本地桌面端 Orca (macOS / Windows / Linux)"]
        Mobile["手机端 Orca Mobile App (iOS / Android 随身协同)"]
    end

    subgraph Compute["三类远程算力架构"]
        Serve["1. 常驻 'orca serve' 无头主机 (24h 运行 Agent、Bot 与定时巡检)"]
        SSH["2. 任意 SSH 远程开发机 ('--host ssh:<id>' 大内存隔离 Worktree)"]
        Recipe["3. 按工作区动态沙箱 ('orca.yaml' environmentRecipes 云 VM / 容器)"]
    end

    Desktop <-->|"E2EE 配对直连 (--environment)"| Serve
    Mobile <-->|"扫码 / Relay 配对 (实时推送与快捷回复)"| Serve
    Mobile <-->|"局域网 / Tailscale / Relay 配对"| Desktop
    Desktop <-->|"托管 SSH 隧道与自动端口转发"| SSH
    Desktop <-->|"create / suspend / resume / destroy"| Recipe
```

---

## 3. 核心概念拆解

### 3.1 三种远程算力模式选型：SSH 主机 vs 配对无头服务器 vs 按工作区沙箱（Recipes）

Orca 原生提供三种远程工作模式。动手前先用下面这张表选对架构，尤其要分清 CLI 中路由参数的区别：

| 对比维度 | 1. SSH 远程开发机（SSH Host） | 2. 配对远程无头服务器（Paired `orca serve`） | 3. 按工作区动态沙箱（`environmentRecipes`） |
| :--- | :--- | :--- | :--- |
| **底层机制** | 本地桌面端 Orca 通过 SSH（复用 `~/.ssh/config`）拨入普通 Linux/macOS 服务器，托管远端 Git Worktree 与终端。 | 远端机器独立运行 `orca serve` 无头服务端；你的笔记本和手机作为平权客户端接入同一个常驻运行时。 | 每次新建工作区时自动触发 `orca.yaml` 中的 `create` 脚本拉起全新云 VM 或容器，闲置自动 `suspend`，删分支自动 `destroy`。 |
| **CLI 指定参数** | `--host ssh:<target-id>`（查 `orca host list`） | `--environment <名称>`（查 `orca environment list`） | 声明于主干 `orca.yaml`；休眠后通过 `orca worktree activate --environment <名>` 唤醒 |
| **合上笔记本后继续跑？** | 依赖发起连接的桌面端保持连接（断网后重连可恢复远端持久化终端）。 | **支持 24 小时全天候独立运行**——桌面端全关也不影响 Agent、第 07 章 Bot 与定时任务。 | **支持独立运行**（Orca-server 模式下），并支持按需休眠省钱与销毁回收。 |
| **环境隔离粒度** | 同一台开发机内按 Git Worktree 隔离 | 同一台常驻服务器托管多个项目、Bot 与自动化 | **每个工作区独占一台全新 VM / 容器级强隔离** |
| **最佳适用场景** | 把吃内存的 Rust / C++ / Docker 微服务编译放到高配云开发机。 | 用家里常开的 Mac mini 或内网服务器打造 24 小时值班 Bot 中枢与移动办公底座。 | 高风险实验探索、互不干扰的纯净端到端压测、或瞬间并发拉起 10 个 Agent 赛马。 |

> [!IMPORTANT]
> **避坑头号铁律：切勿混用 `--host` 与 `--environment`**！正如 `orca host list --help` 特别强调的那样：**已配对的 `orca serve` 服务器**是一个独立运行时连接，必须用 `--environment <名称>` 路由；而 **SSH 目标机器**是当前 Orca 运行时向外拨号挂载的主机，必须用 `--host ssh:<target-id>` 指定。把两者张冠李戴是新手遇到“找不到主机”或“工作区列表为空”的头号原因。

### 3.2 合上笔记本依然 24 小时推进：无头持久运行与手机端随时拍板

如果所有 Agent 和第 07 章配置的研发值班 Bot 都只跑在随身笔记本上，一旦下班合上盖子进入系统休眠，跑了一半的集成测试会挂起、早上 9 点的 Cron 定时巡检会漏触发、群里 `@Bot` 的消息也会石沉大海。

把 `orca serve --supervise` 部署在常驻机器（如接入 Tailscale 的家庭 Mac mini、工作室 Linux 主机或云服务器）后，研发流会发生质变：
- **算力与守护进程全天候在线**：在 `--supervise` 托管模式下，`orca serve` 与底层终端守护进程联动，即便遇到服务自重启或版本升级，正在运行的终端与 Agent 会话依然稳固存活。
- **离开工位也能秒级拍板**：用 **Orca Mobile**（iOS / Android）扫码配对这台常驻服务器。当你在路上买咖啡时，如果远端 Agent 遇到架构取舍提问，或者值班 Bot 将高敏 PR 置为 `Needs you`，通知会直接推送到手机上——掏出手机看一眼根因摘要、点一下确认按钮，远端 Agent 立刻继续推进测试并提交 PR。

### 3.3 端到端加密（E2EE）与 `--refuse-public` 网络暴露防护

远程开发工具掌握着核心代码库与开发者凭据，因此 Orca 在网络与权限层默认采用纵深防御策略：

- **端到端加密配对（E2EE）**：每一次 `orca://pair?...` 配对都会建立绑定独立设备令牌的端到端加密通道（持久化于服务端 `orca-e2ee-keypair.json` 与 `orca-devices.json`）。每次重启 `orca serve` 时，上一次打印但尚未被消费的旧配对链接会自动作废。
- **默认仅限私网 + `--refuse-public` 强制锁死公网**：默认情况下，`orca serve` 仅接受来自本机 `localhost`、局域网私网段（`10.0.0.0/8`、`172.16.0.0/12`、`192.168.0.0/16`、链路本地及 `fc00::/7`）与 **Tailscale 虚拟组网**（`100.64.0.0/10`、`fd7a:115c:a1e0::/48`）的连接。显式加上 `--refuse-public` 后，**无论何种情况都会无条件拒绝任何公网源地址连接**（且禁止与 `--allow-public` 同用），即便云服务器安全组误开端口也不会裸奔。
- **默认禁用远程桌面 GUI 操控**：配对另一台电脑或手机时，默认**不会**授予宿主机桌面 GUI 操控权（`orca computer`），除非服务端显式传入 `--grant-desktop-control`。
- **虚拟机镜像快照身份隔离**：制作云虚拟机快照前，**绝不能在已运行过 `orca serve` 的机器上直接打快照**！否则派生的所有沙箱会共享同一份 `orca-devices.json` 与密钥对。务必在首次启动 `orca serve` 之前打快照（或先彻底清理 Orca runtime user-data 目录；克隆整机镜像后也可设置唯一 `ORCA_INSTANCE_ID` 或运行 `orca serve reset-identity`）。

---

## 4. 递进式实战演练

### 实战 1：连接远程 SSH 主机并在大内存服务器上创建远程 Worktree

假设你手头有一台已在 `~/.ssh/config` 中配置好免密登录的 64 GB 内存 Linux 开发机，希望把重型微服务仓库的并行 Worktree 放到这台机器上运行。

**步骤 1 — 查看 Orca 自动识别的 SSH 主机选择符**

Orca 会自动从 `~/.ssh/config` 被动导入主机别名（也可在 **Settings → SSH Hosts** 手动添加）。在终端执行：

```bash
orca host list
```

**预期输出**：列表中会同时展示本机（`this machine`）与你的远程 SSH 主机（例如选择符 `ssh:ssh-1783599077486-fyasux`、识别出的系统平台 `linux` 及连接状态）。

**步骤 2 — 在 SSH 主机关联项目并拉起远程隔离 Worktree**

首次使用时将远端已有的仓库目录注册进项目（也可在左侧边栏可视化克隆），随后一条命令直接在远端服务器创建独立 Worktree 并启动 Claude：

```bash
# 将远端 SSH 服务器上已有的代码目录绑定为项目主机环境
orca project setup-existing-folder \
  --project github:acme/platform \
  --host ssh:ssh-1783599077486-fyasux \
  --path /home/ubuntu/src/platform

# 直接在 64GB 远程 SSH 主机上新建隔离 Worktree 并指派任务
orca worktree create \
  --project github:acme/platform \
  --host ssh:ssh-1783599077486-fyasux \
  --name perf-load-test \
  --agent claude \
  --prompt "运行完整集成测试集并采样定位高并发下的内存热点。"
```

**步骤 3 — 查看自动探测与转发的远程监听端口**

当远端终端启动了 Web 服务或调试端口（如 `3000` 端口）时，Orca 会自动探测监听端口并建立转发，方便你在本地内嵌浏览器直接预览：

```bash
orca ports --worktree name:perf-load-test
```

*（如果某台旧 SSH 开发机已退租，不想让 `~/.ssh/config` 自动把它重新导回来，可执行 `orca host rm --host ssh:ssh-1783599077486-fyasux` 彻底移除。）*

---

### 实战 2：在常驻服务器或 Mac mini 部署 `orca serve --supervise` 并接入桌面端

下面我们在一台接入了 Tailscale（虚拟内网 IP 为 `100.64.1.20`）的常驻 Linux 主机或无显示器 Mac mini 上启动无头运行时，并用主力笔记本远程接入。

**步骤 1 — 在常驻主机启动锁定 Tailscale 网卡的 `orca serve`**

SSH 登录到常驻主机，绑定 Tailscale 地址并开启 `--refuse-public` 与 `--supervise` 守护模式：

```bash
# macOS 纯 SSH 无屏幕登录特别提示：
# 若 Mac mini 当前没有桌面图形登录会话，请在命令前加上 ORCA_SERVE_RUNTIME=orcad 切换为纯 Node 服务端。
orca serve \
  --port 6768 \
  --bind 100.64.1.20 \
  --pairing-address 100.64.1.20 \
  --refuse-public \
  --supervise
```

**预期反馈**：终端打印监听地址 `100.64.1.20:6768`、确认已启用公网拒绝策略，并输出一条形如 `orca://pair?...` 的一次性配对码。

**步骤 2 — 在主力笔记本执行 `orca environment add` 保存配对**

回到你随身笔记本的本地终端（或打开 **Settings → Remote Orca Servers → Add Server**），将该服务器保存为 `homelab-server`：

```bash
# 使用配对码保存远程 Orca 运行时环境
orca environment add \
  --name homelab-server \
  --pairing-code "orca://pair?..."

# 查看已保存的远程环境列表，并检查远端运行时健康状态
orca environment list
orca status --environment homelab-server
```

**步骤 3 — 跨机器无缝调度远端 Worktree 与定时自动化**

配对完成后，所有支持 `--environment`（或环境变量 `ORCA_ENVIRONMENT=homelab-server`）的 CLI 命令都能直接操控这台 24 小时在线的主机：

```bash
orca worktree list --environment homelab-server
orca automations list --environment homelab-server
```

---

### 实战 3：编写 `orca.yaml` 的 `environmentRecipes` 并用 `orca vm recipe doctor` 校验按需沙箱

如果你希望**每新建一个工作区都自动分配一台全新的云端虚拟机或容器沙箱**（从预登录快照秒级启动、闲置自动休眠、删除分支自动销毁回收），可以在仓库根目录的 `orca.yaml` 中配置 `environmentRecipes`。

**步骤 1 — 在主干分支配置 `orca.yaml` 的 `environmentRecipes`**

> [!WARNING]
> Orca 新建工作区界面读取的是**主工作区（primary checkout，如 `main` 分支）** 上的 `orca.yaml`。虽然 `orca vm recipe doctor` 在任意开发分支都能运行校验，但未合入主干前，UI 的 **"Run on"** 下拉菜单中不会显示该沙箱选项。

参考本章模板 [`./per-workspace-orca.yaml`](./per-workspace-orca.yaml) 将 `create`、`suspend`、`resume`、`destroy` 指向 `./scripts/orca-vm/` 下的生命周期脚本。在 Orca-server 模式的沙箱内部，`create` 脚本使用以下经过官方验证的标准命令启动远端服务并输出配方 JSON：

```bash
# 在远端沙箱内部执行：输出 { schemaVersion, pairingCode, projectRoot } JSON 并保持后台常驻
orca serve \
  --port "$PORT" \
  --project-root "/workspace/repo" \
  --pairing-address "$EXTERNAL_WSS_URL" \
  --recipe-json
```

**步骤 2 — 先跑零成本静态体检，再跑 `--provision` 全链路实测**

千万不要直接花云厂商账单去盲调脚本语法！先跑默认静态模式的 `vm recipe doctor`，确保**不仅没有 `fail`，连每一条 `warn` 都彻底清零**（`warn` 不会让 `ok` 变为 `false`，但往往预示着权限或配对隐患）；静态过关后再加 `--provision` 实测“拉起 → JSON 契约校验 → 自动销毁”全闭环：

```bash
# 1. 免费静态体检：检查脚本路径、可执行权限（chmod +x）以及 suspend/resume 成对配置
orca vm recipe doctor cloud-sandbox --repo-path . --json

# 2. 真实拉起端到端自检：自动执行 create -> 校验返回 JSON -> 执行 destroy 清理资源
orca vm recipe doctor cloud-sandbox --provision --json
```

**步骤 3 — 检查沙箱内 Agent 就绪度与一键唤醒休眠 VM**

工作区在沙箱上跑起来后，在**沙箱内部终端**执行 `orca vm env doctor` 核查 `git`、Agent 设备码登录态（无头环境务必用 `codex login --device-auth` 等设备授权流制作认证快照）、远端仓库 Push 权限与空闲磁盘。当沙箱闲置自动休眠后，在本地桌面随时用 `worktree activate` 唤醒它：

```bash
# 在沙箱内部终端执行：全面体检工具链、Agent 登录态、Git 远端连通性与 setup 脚本
orca vm env doctor --json

# 在本地笔记本终端执行：自动先唤醒处于休眠态的 Recipe VM，再重新打开该工作区
orca worktree activate --worktree branch:feat-billing-v2 --environment cloud-sandbox
```

---

### 实战 4：配对 iOS / Android 手机端 Orca App，离开工位也能回复提问与放行 PR

现在我们把手机上的 **Orca Mobile**（支持 iOS 与 Android）与正在运行的桌面端或常驻 `orca serve` 主机配对——全程无需重启服务，也不会打断任何正在跑的终端。

**步骤 1 — 在运行中的主机生成手机配对二维码**

在运行 Orca 的主机终端执行 `orca pair --mobile`：

```bash
# 方式 A：同一局域网 Wi-Fi 或同一 Tailscale 虚拟网内直连（推荐显式指定 Tailscale IP）
orca pair --mobile --address 100.64.1.20

# 方式 B：跨公网移动网络配对（通过加密 Relay 中继，需主机已登录 `orca auth login`）
orca pair --mobile --relay
```

**步骤 2 — 手机扫码并在离开工位时远程拍板**

1. 打开手机上的 **Orca Mobile** App，扫描终端打印出的二维码完成端到端加密绑定。
2. 发起一项复杂重构任务，或由第 07 章的值班 Bot 触发一条待决策事项（`orca bot item set <n> --status needs-you --ask "热修复 PR #418 单测已全绿，是否转为正式 PR？" --option "确认转正并通知评审" --option "暂缓，等晚高峰结束"`）。
3. 锁屏离开工位：手机收到实时推送后，直接在手机界面查看变更摘要、点选确认按钮或追问一句细节，远端 Agent 随即继续执行。

**步骤 3 — 随时审计设备列表或一键吊销旧手机权限**

更换手机或需要轮换未使用的配对码时，直接在服务端本机执行以下命令管理访问权：

```bash
# 查看当前已配对的所有设备与有效访问链接
orca pair devices

# 秒级吊销指定设备 ID 的访问权限
orca pair revoke <device-id>
```

---

## 5. 本章配套模板导览

本章目录下提供了 2 个经过真实 CLI 参数与 Schema 严格核对的实战配置模板：

| 模板文件 | 适用场景与说明 | 一键复制 / 运行命令 |
| :--- | :--- | :--- |
| [`./orca-serve-headless.sh`](./orca-serve-headless.sh) | 常驻无头运行时启动与移动配对脚本：默认强制开启 `--refuse-public`，支持绑定 Tailscale IP、`--supervise` 守护重启、自动兼容 macOS 纯 SSH 无图形登录模式（`ORCA_SERVE_RUNTIME=orcad`），并提供免重启手机扫码配对快捷入口。 | `chmod +x ./orca-serve-headless.sh && ./orca-serve-headless.sh --dry-run` |
| [`./per-workspace-orca.yaml`](./per-workspace-orca.yaml) | 标准 `orca.yaml` 按工作区动态环境配置模板：同时提供 **Orca-server 快照云沙箱**（含 `create`/`suspend`/`resume`/`destroy`、`timeoutSeconds`、`passEnv`）与 **直连 SSH 主机** 两种配方范例，可直接配合 `orca vm recipe doctor` 校验。 | `cp ./per-workspace-orca.yaml /path/to/repo/orca.yaml` |

---

## 6. 最佳实践与避坑对照表

| ✅ 推荐做法（Do's） | ❌ 常见误区（Don'ts） |
| :--- | :--- |
| **常驻无头服务优先绑定 Tailscale IP（`100.64.x.x`）或内网 IP，并显式加上 `--refuse-public`**，从协议层彻底封死公网直连风险。 | **切勿混淆 `--host ssh:<id>` 与 `--environment <名称>`**——前者用于指定普通 SSH 开发机，后者用于路由到已配对的 `orca serve` 运行时。 |
| **结合 `systemd` 或 `launchd` 使用 `orca serve --supervise`**，确保终端守护进程与服务端在升级或异常恢复时保持会话不断。 | **切勿在已经启动过 `orca serve` 的机器上直接打共享虚拟机快照**——除非先安全删除 Orca user-data 目录，否则克隆出的所有沙箱会撞 `deviceToken` 和加密密钥对！ |
| **在无头沙箱制作 Agent 登录快照时务必使用设备授权流（如 `codex login --device-auth`）**，通过手机或本地浏览器输入验证码完成绑定。 | **切勿在 Recipe 的 `create` 或 `resume` 脚本中用 `echo` 往 `stdout` 打进度日志**——`stdout` 必须且只能输出唯一一个结果 JSON 对象，所有日志一律重定向到 `stderr`（`>&2`）。 |
| **在 `environmentRecipes` 中用 `passEnv` 显式声明环境变量白名单**（如 `[GH_TOKEN, GITHUB_TOKEN]`），防止本机无关密钥全量透传给子脚本。 | **切勿把 Git Token 或云密钥明文写进 `orca.yaml`、`userData` 或状态 JSON 文件**——私库克隆应通过临时环境变量配合 `GIT_ASKPASS` 注入并在拉取后清理。 |
| **需要配对新手机时直接对运行中的实例执行 `orca pair --mobile`**，零停机生成二维码。 | **切勿随意开启 `--grant-desktop-control`**，除非你明确需要让远端配对的另一台 Orca 客户端操控宿主机的桌面 GUI（`orca computer`）。 |

---

## 7. 故障排查

| 报错现象 / 异常表现 | 常见原因 | 解决方案 |
| :--- | :--- | :--- |
| 通过 SSH 登录未接显示器的 Mac mini 启动 `orca serve` 时崩溃（Launch Services 失败），且随后 30 分钟内再启动报 **退出码 `78`** | macOS 打包版默认拉起 Electron 进程，而无图形用户登录的纯 SSH 会话无法注册桌面 Launch Services。 | 在命令前加上环境变量 `ORCA_SERVE_RUNTIME=orcad` 改用纯 Node 服务端运行；首次解除 30 分钟冷却锁时附加 `--force`。 |
| `orca vm recipe doctor` 检查全绿，但新建工作区时 **"Run on"** 菜单里看不到配好的沙箱选项 | 新建工作区选择器只读取仓库**主工作区（primary checkout，如 `main`）** 上的 `orca.yaml`，不读取未合并分支里的配方。 | 将通过校验的 `orca.yaml` 配方合并或同步到主工作区检出目录。 |
| Linux 服务器家目录挂载在 NFS / 网络文件系统上，`orca serve` 启动报 SQLite 共享内存、Unix Socket 或锁占用错误 | 网络文件系统不支持本地 Unix Socket / SQLite WAL 锁，或机器重启后残留了跨主机锁标记。 | 设置 `ORCA_USER_DATA_PATH=/var/lib/orca-local` 指向本地磁盘私有目录；若确认无其他机器共用该配置目录，在 Linux 上用 `orca serve --reclaim-stale-lock [--data-root <目录>] --yes` 清理陈旧锁。 |
| `orca vm recipe doctor --provision` 报返回 JSON 解析失败，但云主机其实已经建出来了 | `create` 脚本里的包管理器或云厂商 CLI 把普通日志打印到了 `stdout`，污染了最终 JSON 输出。 | 将脚本内除最终 JSON 输出之外的所有命令统一加上 `>&2` 重定向到标准错误流，并确保失败时 `trap` 自动回收半成品云主机。 |
| 启动 `orca serve` 时立即退出并返回 **退出码 `3`** | 当前机器的同一用户配置目录下已经有一个桌面端 Orca 或 `orca serve` 实例正在运行。 | 直接使用 `orca pair` 为现有运行实例生成配对码，无需重复启动；若确需完全独立的第二个服务端，请指定不同的 `ORCA_USER_DATA_PATH`。 |

---

## 8. 课后自测与章节导航

完成本章学习后，在 Orca 中运行以下命令检验你对远程 SSH 开发机、`orca serve` 无头部署、按工作区沙箱配方以及手机端安全配对的掌握程度：

```text
/lesson-quiz 08-remote-ssh-and-mobile
```

> *本章命令与参数已基于 Orca `v1.4.320` 实测校验。官方参考文档：[https://orca.dev/docs](https://orca.dev/docs)*

---

[← 上一章：07. Orca Bots 与定时自动化](../07-orca-bots-and-automations/README.md) | [下一章：09. Computer Use 桌面操控与模拟器 →](../09-computer-use-and-emulators/README.md)
