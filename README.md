<p align="center">
  <img src="docs/logo/logo.svg" alt="MuxPod" width="140" height="140">
</p>

<h1 align="center">MuxPod</h1>

<p align="center">
  <b>Your tmux sessions, in your pocket.</b><br>
  <sub>A mobile-first tmux client for Android — SSH in, navigate sessions, and stay productive on the go.</sub>
</p>

<p align="center">
  <a href="https://github.com/moezakura/mux-pod/releases"><img src="https://img.shields.io/github/v/release/moezakura/mux-pod?style=flat-square&color=00c0d1" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/moezakura/mux-pod?style=flat-square" alt="License"></a>
  <img src="https://img.shields.io/badge/platform-Android-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Platform">
  <img src="https://img.shields.io/badge/Flutter-3.24+-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter">
</p>

<p align="center">
  <a href="README.ja.md">🇯🇵 日本語</a>
</p>

---

<div align="center">
  <video src="https://github.com/user-attachments/assets/c7405e41-41ed-43ac-afb0-35091a357117" width="280" autoplay loop muted playsinline></video>
</div>

---

## Why MuxPod?

Ever needed to check on a long-running process, restart a service, or peek at logs while away from your desk?

**MuxPod turns your Android phone into a tmux remote control.**

- 🚀 **Zero server setup** — Works with any server running `sshd`. No agents, no daemons, nothing to install.
- 📱 **Built for mobile** — Not a terminal crammed into a phone. A thoughtful UI designed for touch.
- 🔐 **Secure by default** — SSH keys stored in Android Keystore. Your credentials never leave the device.

---

## App Structure

MuxPod uses a 5-tab navigation with Dashboard at the center for quick session access.

| Dashboard | Servers | Alerts | Keys | Settings |
|:---------:|:-------:|:------:|:----:|:--------:|
| <img src="docs/screens/dashboard.png" width="160"> | <img src="docs/screens/servers.png" width="160"> | <img src="docs/screens/alerts.png" width="160"> | <img src="docs/screens/keys.png" width="160"> | <img src="docs/screens/settings.png" width="160"> |

### 🏠 Dashboard

Your home screen. Recent sessions sorted by last access time with relative timestamps ("Just now", "5 min ago"). **One tap to reconnect** — instantly returns to your last window and pane.

### 📡 Servers

Manage SSH connections. **Tap to expand** a server card and see active tmux sessions with attach/detach status. Create new sessions or jump into existing ones.

### 🔔 Alerts

On Android, expand a saved tmux server under **Servers** and enable **Background alerts**. Allow notifications when prompted. The title shows `server · session`, with `index: window name` below it. Tap the notification to open that window. Any program that rings the terminal bell can trigger an alert, including omp. A bell cannot distinguish a completed task from a prompt for input.

Opening **Alerts** refreshes the current tmux flags on saved servers. This list is not a history of Android notifications.

Background alerts share the terminal's SSH connection for the same saved server. When the terminal closes, the monitor switches to its own lightweight connection. A bell during the switch can be missed. The temporary `alert-bell` hook needs Bash, `mkfifo`, `mktemp` and tmux bell monitoring on the server. It sends no pane output.

In Balanced mode, the terminal stops regular probes and releases CPU and Wi-Fi locks as soon as you leave the app, unless a file transfer is active. It can still reconnect for one minute. After five minutes without a bell, the monitor checks the socket unless the terminal already maintains it. Switching networks restarts monitoring. Retries back off to once every 30 minutes. Android may delay delivery during sleep. Missed events are not replayed.

The **Alerts** tab separately shows tmux window flags:

| Flag | Color | Meaning |
|------|-------|---------|
| Bell | 🔴 Red | Window triggered a bell |
| Activity | 🟠 Orange | Content changed in window |
| Silence | ⚫ Gray | No activity for a while |

**Tap any alert** to jump directly to that window and pane. The alert is automatically cleared.

### 🔑 Keys

Generate **Ed25519** (recommended) or **RSA** (2048/3072/4096-bit) keys on-device. Import existing keys. All stored securely with optional passphrase protection. **One-tap copy** public key to clipboard.

### ⚙️ Settings

Settings are organized into four purpose-based categories:

- **Display** — appearance, terminal rendering, and screen controls
- **Behavior** — key overlay, input, scroll send, and pane navigation
- **Connection & Transfer** — SSH connections and image transfer
- **About** — app information and licenses

**Search settings** (top of the screen) filters every item across all categories in both English and Japanese, so you can jump straight to a setting by name.

The layout is responsive: on phones a category opens as a full-screen detail, while on wider screens (tablets / landscape) the category list and detail sit side-by-side in a two-pane master-detail view.

---

## Terminal Experience

The terminal screen is where MuxPod shines — purpose-built for mobile tmux interaction.

### 🗂️ Breadcrumb Navigation

Tap **Session → Window → Pane** in the header to switch contexts instantly. The pane selector shows a **visual layout** of your split panes with accurate proportions.

| Terminal | Pane Selector |
|:--------:|:-------------:|
| <img src="docs/screens/terminal.png" width="200"> | <img src="docs/screens/terminal_panes.png" width="200"> |

### 👆 Touch Gestures

| Gesture | Action |
|---------|--------|
| **Hold + Swipe** | Send arrow keys (↑↓←→) — perfect for editors like vim/nano |
| **Pinch** | Zoom in/out (50%–500%) |
| **Tap pane indicator** | Quick pane switcher with visual layout |

### ⌨️ Special Keys Bar

Dedicated buttons for terminal essentials:

```
[ESC] [TAB] [CTRL] [ALT] [SHIFT] [ENTER] [S-RET] [/] [-]
[←] [↑] [↓] [→]  [⚡ DirectInput]  [Input...]
```

- **Modifier keys toggle** — Tap CTRL, then type 'c' for Ctrl-C
- **S-RET** — Shift+Enter for Claude Code confirmation
- **DirectInput mode** — Real-time keystroke streaming with live indicator

### 📋 Terminal Modes

Choose from three exclusive modes in the terminal options menu:

- **Normal** — Key input and live view (default).
- **Scroll Send** — Drag to send scroll (wheel / PgUp / PgDn) to the app running in the pane. Local scrolling and text selection are disabled.
- **Select** — Browse history and select text. Terminal updates are buffered while you select, so content won't jump. Selected text copies to system clipboard.

### Inline images from omp

Open the tmux pane in MuxPod before asking omp to display an image. If omp shows a text label instead, start it in that pane with:

```sh
PI_FORCE_IMAGE_PROTOCOL=kitty PI_KITTY_PLACEHOLDERS=1 PI_NO_KITTY_FILES=1 omp
```

MuxPod reads inline PNGs with Kitty Unicode placeholders from a tmux control client. The client streams live pane output over SSH and counts as attached, but `ignore-size` keeps it from resizing windows. MuxPod does not use the `read-only` flag because it can block keyboard input on tmux 3.8. No server helper is needed. Images sent before attachment or while disconnected are not in the tmux text history. Ask omp to send them again. File references, Sixel and iTerm2 images are not supported.

### ⚡ Connection Resilience

- **Auto-reconnect** — Up to 5 retries with exponential backoff
- **Input queuing** — Type while disconnected; commands send automatically on reconnect
- **Latency indicator** — Real-time ping display (green < 100ms, red > 500ms)
- **Adaptive polling** — 50ms–500ms based on activity for battery optimization

### Deep Linking

Open MuxPod directly to a specific server, session, window, or pane from external apps using the `muxpod://` URL scheme.

**URL format:**

```
muxpod://connect?server=<id>&session=<name>&window=<name>&pane=<index>
```

| Parameter | Required | Description |
|-----------|----------|-------------|
| `server` | Yes | Matches the connection's **Deep Link ID** first, then falls back to **connection name** (case-insensitive) |
| `session` | No | tmux session name to attach to. If omitted, uses the first available session |
| `window` | No | tmux window name to switch to |
| `pane` | No | Pane index within the window (0-based) |

**Setup:**

1. Open a connection in **Servers** > **Edit**
2. Set a **Deep Link ID** (e.g., `macbook-pro`) — this is a stable identifier you use in URLs
3. Use the same ID in your external scripts/notifications

**Example — Claude Code finish notification with deep link:**

```
muxpod://connect?server=macbook-pro&session=dev&window=claude&pane=0
```

This will: find the server by ID `macbook-pro` → SSH connect → attach to session `dev` → switch to window `claude` → focus pane `0`.

Works on both **Android** (intent filter) and **iOS** (URL type). Supports cold start (app not running) and hot links (app in background).

**Use with [claude-telegram-notify](https://github.com/launch52-ai/claude-telegram-notify)** to get Telegram notifications when Claude Code finishes or needs input, with tappable deep links that open MuxPod directly to the right terminal.

---

## Jump Host (SSH Bastion)

MuxPod can reach servers that are only accessible through an SSH jump host (bastion). Turn on **Connect via jump host** in the connection form and define up to **5 hops** in chain order — each hop has its own host, port, username, and authentication method (password or SSH key).

- **Forward target (optional)** — defaults to the target host above; set it to reach a different host:port through the chain.
- **Credentials** — jump passwords are stored only in the device's secure storage (never in the connection JSON). Test the connection with a password that is not saved yet.
- **Test connection** — the Test Connection button validates the **entire jump chain**, so a failing hop fails the test.
- **Protocol** — standard SSH only (direct-tcpip forwarding). `ProxyCommand` strings and SOCKS proxies are not supported. The server must allow TCP forwarding (`AllowTcpForwarding`).

### SSH Keepalive

MuxPod keeps connections alive with periodic probes. The probe timeout can be customized at two levels:

1. **Per connection** — set **Probe timeout (seconds)** in the connection form (5–300, empty = unset).
2. **Global** — Settings → Connection → SSH → **SSH keepalive probe timeout** (Auto / 5 / 10 / 15 / 20 / 30 / 60 s).

Priority: **per connection > global > auto**. When unset, the auto formula applies: **10 s for direct connections, 10 s + 5 s per hop via jump hosts**. The default behavior of existing direct connections is unchanged.

### Known Limitations

- **Downgrade**: connections saved with jump host or per-connection keepalive settings lose those settings when opened with an older app version (the JSON fields are ignored by older releases).
- Sorting/reordering hops (drag & drop) and per-hop host key override are not available yet.

---

## Quick Start

### Install

Download the latest APK from [**Releases**](https://github.com/moezakura/mux-pod/releases).

### Or build from source

```bash
git clone https://github.com/moezakura/mux-pod.git
cd mux-pod
flutter pub get
flutter build apk --release
```

### Connect

1. **Add a server** — Tap + on Servers tab, enter host/port/username
2. **Authenticate** — Choose password or SSH key (generate in Keys tab)
3. **Navigate** — Expand server → select session → tap window → choose pane
4. **Interact** — Use touch gestures, special keys bar, or DirectInput mode

---

## Requirements

| Component | Requirement |
|-----------|-------------|
| **Device** | Android 8.0+ (API 26) |
| **Server** | Any SSH server (OpenSSH, Dropbear, etc.) |
| **tmux** | Any version (tested with 2.9+) |

---

## Tech Stack

| | |
|---|---|
| **Framework** | Flutter 3.24+ / Dart 3.x |
| **SSH** | [dartssh2](https://pub.dev/packages/dartssh2) |
| **Terminal** | [xterm](https://pub.dev/packages/xterm) |
| **State** | [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) |
| **Security** | [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) |

<details>
<summary>Full dependency list</summary>

- `cryptography`, `pointycastle` — Key generation
- `flutter_local_notifications` — Alert system
- `flutter_foreground_task` — Background connection
- `wakelock_plus` — Keep screen on
- `shared_preferences` — Settings storage

</details>

---

## Development

```bash
# Run in debug mode
flutter run

# Static analysis
flutter analyze

# Run tests
flutter test
```

See [docs/](docs/) for architecture details and coding conventions.

---

## Contributing

Contributions welcome! Feel free to:

- 🐛 Report bugs
- 💡 Suggest features
- 🔧 Submit PRs

---

## License

[Apache License 2.0](LICENSE) © 2025 mox

---

<p align="center">
  <sub>Built with ☕ and Flutter</sub>
</p>
