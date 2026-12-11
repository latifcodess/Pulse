<div align="center">

**🇬🇧 English** · [🇫🇷 Français](README.fr.md)

<img src="docs/icon.png" width="128" height="128" alt="Pulse icon">

# Pulse

**Your Claude, ChatGPT, Gemini and Copilot limits, at a glance in the menu bar.**

[![Latest version](https://img.shields.io/github/v/release/latifcodess/Pulse?label=version&color=2480E8)](https://github.com/latifcodess/Pulse/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-1E1E24?logo=apple&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![Rust](https://img.shields.io/badge/Rust-core-000000?logo=rust&logoColor=white)

[**⬇︎ Download**](https://github.com/latifcodess/Pulse/releases/latest) · [Installation](#-installation) · [Features](#-features) · [Settings](#%EF%B8%8F-settings) · [Build it yourself](#%EF%B8%8F-building-from-source)

</div>

---

## ✨ Features

- **Your AIs in the menu bar**, in three styles: *Logo + %*, *Rings* (the most compact, ideal with a notch) or *Compact* (only the AI closest to its limit, and when it will hit it). Grouped into a single item or separate, and hidden while they're below a threshold. Blue, then orange and red as the limit gets close.
- **A detailed window on click**: the % of the closest limit, a chart of the current window with a dotted projection up to 100%, a warning such as *"At the current pace, you'll be blocked from 15:32 to 17:00."*, then each limit with its bar, its reset (*"Resets at 17:00 · in 2h 05"*) and its projection (*"Limit around 15:32"* or *"Will last until the reset"*).
- **Projection**: Pulse measures how fast you've been using each limit over the last 30 minutes and tells you whether you'll hit it before the reset.
- **Your color**: 12 colors to choose from (or any color) for percentages and bars below the orange threshold.
- **Light or dark** *(new in 0.5)*: a light theme for the Pulse window, settings and widgets, dark, or following macOS.
- **On the lock screen** *(experimental)*: each AI's logo, % and projected time, under the clock.
- **Notifications**: limit above a threshold, almost reached, available again, session expired. Each alert fires only once.
- **Widgets** for the desktop and Notification Center: small (one AI, with its ring), medium (all 4 AIs) and large (one AI with its chart). A click opens that AI's window.
- **SketchyBar** *(new in 0.4)*: a ready-to-use module shows the AI closest to its limit in [SketchyBar](#-sketchybar), and opens the Pulse window on click.
- **Two ways to connect** each AI: its command-line tool, if it's already installed, or your account, directly in Pulse.
- **Offline**, the last known values stay on screen.
- **Automatic updates**: Pulse tells you when a new version is out and installs it in one click.
- **Unobtrusive**: no Dock icon. English or French interface, following the language of macOS.

---

## 📦 Installation

Pulse is an independent app, not yet notarized by Apple, so macOS asks you to confirm it once, the first time you open it. It takes a minute, and you won't be asked again.

### 1. Install

[**Download the DMG**](https://github.com/latifcodess/Pulse/releases/latest) (`Pulse-x.y.z.dmg`, in the latest release), open it, then drag **Pulse** onto the **Applications** shortcut.

### 2. Allow the app on first launch

1. **Launch Pulse** from Applications. macOS shows a warning like:

   > **"Pulse" Not Opened**
   > Apple could not verify "Pulse" is free of malware that may harm your Mac or compromise your privacy.

   That's expected: click **Done**.
2. Open **System Settings › Privacy & Security** and scroll **all the way down**. Next to *"Pulse" was blocked to protect your Mac.*, click **Open Anyway**, then confirm with your password or Touch ID (and **Open Anyway** once more if asked).

Pulse opens, and macOS won't ask again. Updates installed from Pulse don't ask either.

<details>
<summary>Alternative for advanced users</summary>

Instead of step 2, remove the quarantine flag (the "downloaded from the Internet" marker) in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Pulse.app
```

</details>

### 3. Connect your AIs

Your AIs show up in the menu bar. For each AI that says **not connected**, click it › ⚙️ to open its settings, then choose a **method** (see the table below).

Also accept **notifications** when macOS offers them, if you want alerts.

You're all set 🎉

---

## 🤖 Supported AIs

For each AI, two methods:

- **the official command-line tool**, if it's already signed in on your Mac: Pulse reads its credentials, **never copying or changing them**;
- **your account, connected directly in Pulse**, if you don't have the tool.

| AI | With the command-line tool | With your account in Pulse |
|---|---|---|
| **Claude** | Claude Code: `claude`, then `/login` | claude.ai account, in a Pulse window |
| **ChatGPT** | Codex CLI: `codex login` | ChatGPT account, in a Pulse window (with your email) |
| **Gemini** | Gemini CLI: `gemini`, then "Login with Google" | Google account, in your browser |
| **Copilot** | GitHub CLI: `gh auth login` | GitHub account, with a code to enter on github.com |

> 🔒 The secrets Pulse stores itself (session cookies, tokens of accounts connected in Pulse) are kept in the macOS **Keychain**, never in a file.

---

## 🖱️ Usage

| Where you click | What you get |
|---|---|
| **An AI** in the menu bar | Its window: the chart, its limits, reset times and projection |
| **The grouped item** (or the Compact style) | The window of the AI closest to its limit, with the other AIs' logos at the top to switch between them |
| **Anywhere else** | Closes the window |
| **⟳** in the window | Refreshes right away |
| **⚙️** in the window | That AI's settings |
| **⏻** in the window | Quits Pulse |
| **Pulse x.y** at the bottom of the window | The available update |
| **A widget** | Its AI's window |

> 💡 **Add a widget**: right-click the desktop › **Edit Widgets…**, search for **Pulse**, then pick *"Pulse — one AI"* (small or large) or *"Pulse — all AIs"* (medium). To change the AI: right-click the widget › **Edit**. Data older than 15 min is shown in gray, with *"32 min ago"*.

> 💡 Without grouping, each AI has its own icon: hold **⌘** to move it in the menu bar.

---

## ⚙️ Settings

Open the settings with the ⚙️ button in an AI's window. Changes apply immediately. The sidebar gives access to **General**, **Alerts** and each AI (a green dot means it's connected).

**General**

| Setting | Effect |
|---|---|
| **Menu bar style** | *Logo + %*, *Rings* or *Compact*. |
| **Theme** | *System*, *Light* or *Dark*, for the Pulse window, settings and widgets. The menu bar follows macOS. Default: *System* on a new install, *Dark* after an update from an earlier version. |
| **Color** | The color of percentages, bars and rings below the orange threshold: 12 suggested colors, or a custom one. |
| **Group the AIs into a single item** | All AIs in a single item, or one icon per AI. |
| **Hide an AI while it's below** | Never, 25%, 50% or 75%: the bar stays quiet until it matters. |
| **Open Pulse at login** | Starts Pulse when you log in. |
| **Show on the lock screen** *(experimental)* | Each AI's logo, % and projected time, under the lock screen clock. Off by default; visible to anyone in front of the Mac. |
| **SketchyBar integration** | Writes `~/Library/Application Support/Pulse/usage.json` after every refresh, then runs `sketchybar --trigger pulse_update`; also writes the AI logos to `icons/`. On by default if SketchyBar is installed. See [SketchyBar](#-sketchybar). |
| **Updates** | Installed version, automatic checks, *Check for Updates*. |

**Each AI's page**

| Setting | Effect |
|---|---|
| **Track** | Shows or removes the AI. When it's not tracked, Pulse stops making any request for it. |
| **Connection** | The command-line tool, or your account connected in Pulse. With the tool, Pulse shows the command to run to sign in or out. |
| **Value in the bar** | The 1st limit (e.g. *Session*), the 2nd (e.g. *Week*) or both. |
| **Format** | The percentage used or remaining. |
| **Orange / red threshold** | The color thresholds of the menu bar, the window and the widget. |
| **Refresh every** | From 30 s to 10 min. |

**Alerts**: turn on, edit or add alerts.

| Alert | When |
|---|---|
| **Limit above a threshold** | The chosen limit goes over the threshold (80% and 90% by default). |
| **Limit almost reached** | At the current pace, the limit will be reached in less than 30 min. |
| **Available again** | A new window starts after a limit was almost reached. |
| **Session expired** | The connection to an AI expired. A click opens its settings. |

---

## 🧱 SketchyBar

The ready-to-use module is in [`integrations/sketchybar/`](integrations/sketchybar/) (how to use it: [`README.md`](integrations/sketchybar/README.md)): `pulse.sh` (display), `pulse_click.sh` (click) and `sketchybarrc.example`, a commented snippet to paste into your `sketchybarrc`. It needs [`jq`](https://jqlang.org) (`brew install jq`) and the **SketchyBar integration** option turned on in Pulse. It shows the logo and % of the AI closest to its limit, using the same limit as Pulse's menu bar; a click opens the Pulse window under the icon.

Module settings, written before `pulse.sh` in `script=` (for example `script="PULSE_ICON_STYLE=white $PULSE_DIR/pulse.sh"`):

| Variable | Default | Role |
|---|---|---|
| `PULSE_COLOR_LOW` / `PULSE_COLOR_MID` / `PULSE_COLOR_HIGH` | green / yellow / red | Color of the % below 50%, from 50 to 79%, from 80% (`0xAARRGGBB`). |
| `PULSE_COLOR_EMPTY` | gray | Color of "—", when there's no data. |
| `PULSE_ICON_STYLE` | `color` | `color`: logo in its color; `white`: white logo. |
| `PULSE_ICON_SCALE` | `0.4` | Size of the 32 px logo (0.4 ≈ 13 px). |
| `PULSE_LIMIT` | empty | The limit to show. Empty: the one Pulse shows in its menu bar (`percent`). Otherwise a limit id, such as `five_hour` or `weekly`; an AI without that limit uses its main limit. |

The item name is changed on a single line (`PULSE_ITEM=pulse`): the scripts get it from SketchyBar.

### The contract between Pulse and SketchyBar

To write your own module, here's everything Pulse provides. None of it is written when the **SketchyBar integration** option is off.

**`~/Library/Application Support/Pulse/usage.json`**, rewritten after every refresh, atomically (SketchyBar never reads a half-written file). Only tracked AIs whose % is known are included:

```json
{
  "schema_version": 2,
  "updated": "2026-12-08T14:00:00Z",
  "providers": [
    {
      "id": "claude", "name": "Claude", "percent": 0,
      "resets_at": "2026-12-08T18:00:00Z", "projected_at": null,
      "limits": [
        { "id": "five_hour", "name": "5h", "percent": 0, "resets_at": "2026-12-08T18:00:00Z" },
        { "id": "weekly", "name": "Weekly", "percent": 64, "resets_at": "2026-12-11T09:00:00Z" }
      ]
    },
    {
      "id": "chatgpt", "name": "ChatGPT", "percent": 15,
      "resets_at": null, "projected_at": null,
      "limits": [{ "id": "five_hour", "name": "5h", "percent": 15, "resets_at": null }]
    }
  ]
}
```

| Field | Type | Meaning |
|---|---|---|
| `schema_version` | integer | Format version, currently `2`. It only goes up if a field changes meaning or disappears; adding a field doesn't change it. Version 2: `percent` is now the limit shown in Pulse's menu bar (it used to be the limit closest to its cap), and `limits` was added. |
| `updated` | date | When the file was written. |
| `providers` | array | The AIs, possibly empty. |
| `id` | string | `claude`, `chatgpt`, `gemini` or `copilot`; also the name of the logos. |
| `name` | string | The display name ("Claude", "ChatGPT"…). |
| `percent` | integer | % used of the AI's **main limit**, from 0 to 100: the one Pulse shows in its own menu bar (*Value in the bar* setting of that AI; the 1st limit by default, e.g. Claude's 5-hour session; with *Both*, the higher of the two). |
| `resets_at` | date or `null` | When that main limit resets. |
| `projected_at` | date or `null` | When a limit will be reached at the current pace. |
| `limits` | array | All the AI's limits, in the service's order. Each one has `id`, `name`, `percent` (integer, 0 to 100) and `resets_at` (date or `null`). |
| `limits[].id` | string | Stable id, independent of the language: `five_hour` (other session lengths: `<N>_hour`, or `session`), `weekly`, `daily`, `monthly`, `<N>_day`, `chat`, `completions`, `premium_requests`; for Gemini, the model in lowercase (`2_5_pro`, `2_5_flash`…). |
| `limits[].name` | string | Short English name: `5h`, `Weekly`, `Chat`, `Premium requests`… |

Dates are ISO 8601, in UTC. An unknown value is written as `null`, never omitted. A module written for version 1 keeps working: `percent` is still there, it just follows Pulse's menu bar.

**`pulse_update` event**: after each write, Pulse runs `sketchybar --trigger pulse_update`. On the SketchyBar side: `sketchybar --add event pulse_update`, then `--subscribe <item> pulse_update`.

**Logos, in `~/Library/Application Support/Pulse/icons/`**: written when Pulse launches (and when the option is turned on), only if one is missing or Pulse changed version. 32 × 32 px PNGs, transparent background, 3 px margin:

| File | Content |
|---|---|
| `<id>.png` | The AI's logo in the color Pulse gives it (`claude.png`, `chatgpt.png`, `gemini.png`, `copilot.png`). |
| `<id>-white.png` | The same logo in white. |
| `pulse.png` | The Pulse logo. |

**`pulse://show` link**: `open "pulse://show?x=<X>&y=<Y>"` opens the Pulse window centered under the point (X, Y), without going off screen; X is the horizontal center of your icon and Y the bottom of the bar, in screen coordinates with the origin at the top left. A second call closes it, like a click elsewhere or Esc. Without `x` and `y`, it opens under the menu bar icon.

---

## 🔄 Updates

Pulse checks its [GitHub releases](https://github.com/latifcodess/Pulse/releases):

- **every time the app opens**, including at login;
- **once a day** after that;
- **on demand**, with the **Check for Updates** button (Settings › General).

When a new version exists, a window shows what's new and offers three choices:

- **Install and Relaunch**: Pulse downloads the new version, checks its checksum, signature and compatibility with your Mac, replaces itself and reopens on its own.
- **Later**: the window will come back at the next launch.
- **Skip This Version**: no more automatic window for this version.

Updates installed from Pulse don't trigger the macOS block described above.

---

## 🛠️ Building from source

**Requirements**: macOS 15 or later, Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and [Rust](https://rustup.rs) with both macOS targets:

```sh
rustup target add aarch64-apple-darwin x86_64-apple-darwin
```

Then:

```sh
git clone https://github.com/latifcodess/Pulse.git
cd Pulse
./scripts/build.sh        # → build/Pulse.app (Apple Silicon + Intel)
open build/Pulse.app
```

`build.sh` generates the Xcode project, builds the Rust core and the app in Release, then copies the app to `build/`.

```sh
cd core && cargo test     # Rust core tests
xcodebuild test -project Pulse.xcodeproj -scheme PulseTests -destination 'platform=macOS'   # app tests
```

> The Xcode project is generated from [`project.yml`](project.yml). Edit that file rather than the settings in Xcode, then run `xcodegen generate`. To sign with your own Apple account (you need one for the widget's App Group), add it in Xcode › Settings › Accounts, then replace `DEVELOPMENT_TEAM` in `project.yml` with your Team ID.

> 🌍 **Translations**: the code is written in English; the French translation lives in [`app/Sources/Shared/Localizable.xcstrings`](app/Sources/Shared/Localizable.xcstrings), shared by the app and the widget. Open it in Xcode to add or edit a language.

### Publishing a new version

1. Bump `MARKETING_VERSION` in [`project.yml`](project.yml).
2. Run `./scripts/package.sh`. It bumps the build number on its own (`CURRENT_PROJECT_VERSION`, the same for the app and the widget), checks that the widget is embedded with the same version, team and App Group, then produces the DMG and its checksum in `build/release/`: `Pulse-x.y.z.dmg` and `Pulse-x.y.z.dmg.sha256`.
3. Commit (with `project.yml`) and push, then create a GitHub release with the tag **`vx.y.z`**, release notes and **both files**. The notes are shown in Pulse: write them in English, then in French below a `---` line (template: [`docs/releases/`](docs/releases)). Pulse only shows the part in its language.

A release without a `.sha256` file is refused by Pulse. Drafts and pre-releases are ignored.

---

## 🧩 How it works

```
Pulse.app                      ← menu bar app (Swift)
├── Contents/MacOS/Pulse       ← includes the Rust core (network, alerts, projection)
└── Contents/PlugIns/
    └── PulseWidget.appex      ← widget (only reads the data shared by the app)
```

| Folder | Content |
|---|---|
| [`core/`](core) | **Rust** core: requests to the services, tolerant parsing of their responses, projection, alert engine, updates. Exposed to Swift with [UniFFI](https://mozilla.github.io/uniffi-rs/). |
| [`app/Sources/Pulse/`](app/Sources/Pulse) | SwiftUI + AppKit app: menu bar (`NSStatusItem`), AI windows (`NSPopover`), settings, notifications, account sign-in |
| [`app/Sources/PulseWidget/`](app/Sources/PulseWidget) | **WidgetKit** widget: small, medium and large |
| [`app/Sources/Shared/`](app/Sources/Shared) | Interface components shared by the app and the widget (logo, ring, bar, projection chart, colors), the shared data format and the translated strings ([`Localizable.xcstrings`](app/Sources/Shared/Localizable.xcstrings): English, the development language, and French) |
| [`design/`](design) | Interface mockups (HTML), the reference for colors, sizes and spacing |
| [`scripts/`](scripts) | Build, DMG, icon |

- The **Rust core** does everything that can be tested without an interface: it queries the services, and a missing field in a response gives "unavailable", never a crash.
- After each refresh, the app writes a small JSON file to an **App Group** (limits, projection, history of the current window); the **sandboxed** widget only reads that file, with no network or Keychain access.
- The chart points are kept in memory while Pulse runs: after a launch, the curve fills in as refreshes come in.
- Opening at login relies on `SMAppService`.
- The lock screen display uses private **SkyLight** functions (the framework that talks to the WindowServer), like "notch" apps do. All that code is isolated in [`LockScreenWindow.swift`](app/Sources/Pulse/LockScreenWindow.swift); if one of these functions disappears in a macOS version, the option is simply grayed out.

> ⚠️ Pulse uses internal, undocumented APIs of these services. They can change without notice: a limit shown as "unavailable" often comes from that.

---

## ❓ Troubleshooting

<details>
<summary><b>An AI says "not connected"</b></summary>

Open its settings (⚙️ in its window) and look at the **method**:

- **Command-line tool**: the tool isn't installed or isn't signed in. The page shows the command to run in Terminal (e.g. `codex login`).
- **Account**: click **Sign In…**.

</details>

<details>
<summary><b>An AI says "expired" or "unavailable"</b></summary>

- **Expired**: the sign-in is no longer accepted. Sign in again with the tool (Claude Code, Codex, `gemini`, `gh auth login`) or in Pulse's settings.
- **Unavailable**: the service answered something unexpected. Try again later with ⟳; if it lasts, the service may have changed its API.

</details>

<details>
<summary><b>macOS asks for Keychain access</b></summary>

Pulse reads Claude Code's token and its own secrets from the Keychain. Click **Always Allow** so you're not asked again.

</details>

<details>
<summary><b>The widget doesn't show up in the list</b></summary>

1. Make sure Pulse is in the **Applications** folder and has been opened at least once.
2. If there are several copies of Pulse on your Mac, keep only the one in Applications.
3. Close and reopen the widget gallery (right-click the desktop › **Edit Widgets…**).

</details>

<details>
<summary><b>macOS says the app can't be opened</b></summary>

Follow the [Allow the app on first launch](#2-allow-the-app-on-first-launch) step.

</details>

<details>
<summary><b>Uninstalling the app</b></summary>

1. In Pulse, Settings › General: turn off **Open Pulse at login**, then click **Quit Pulse**.
2. Move **Pulse.app** from the Applications folder to the Trash.
3. Optional: in the **Keychain Access** app, delete the items named `ch.latifcodess.pulse` (the accounts connected in Pulse).

</details>

---

<div align="center">
<sub>Made with ❤️ in Swift and Rust · Logos via <a href="https://simpleicons.org">Simple Icons</a> · Pulse isn't affiliated with Anthropic, OpenAI, Google or GitHub.</sub>
</div>
