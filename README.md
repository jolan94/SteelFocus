<p align="center">
  <img src="https://img.shields.io/badge/macOS-13.0+-blue?style=flat-square&logo=apple" />
  <img src="https://img.shields.io/badge/Swift-5.9-orange?style=flat-square&logo=swift" />
  <img src="https://img.shields.io/badge/license-MIT-green?style=flat-square" />
  <img src="https://img.shields.io/badge/menu_bar-only-blueviolet?style=flat-square" />
</p>

<h1 align="center">🛡️ SteelFocus</h1>
<p align="center">
  A native macOS menu bar app that blocks distracting websites system-wide.<br/>
  No browser extension needed. Works on every browser. Built with SwiftUI.
</p>

---

## ✨ Features

| Feature | Description |
|---|---|
| **System-wide blocking** | Blocks via `/etc/hosts` — works on Safari, Chrome, Firefox, Arc, everything |
| **Multiple Schedule Windows** | Set any number of named time blocks (e.g. "Morning 7–11am", "Night 8pm–12am") |
| **Smart Focus Timer** | On-demand session timer that hands off to schedule blocking when it expires |
| **Password Protection** | All changes require your master password — hard to bypass on impulse |
| **Unlock Delay** | Optional cooldown after entering password before blocking actually stops |
| **Launch at Login** | Starts automatically when your Mac boots |
| **Category Blocking** | Pre-built categories: Social Media, News, Video, Shopping, Gaming |
| **Custom Domains** | Add any domain to your personal blocklist |
| **No Dock Icon** | Lives entirely in the menu bar — stays out of your way |

---

## 🎯 How It Works

SteelFocus uses `/etc/hosts` to redirect blocked domains to `0.0.0.0`, which kills them at the OS level before any browser even tries to load them.

```
you.com → browser → /etc/hosts lookup → 0.0.0.0 (blocked ✓)
```

Because it operates at the network layer, it works across **every browser and app** simultaneously without needing any extensions.

> **Note**: Modifying `/etc/hosts` requires administrator privileges. SteelFocus uses `osascript` with AppleScript to request elevation exactly once per blocking change.

---

## 📅 Schedule + Focus Timer Explained

**Schedule Windows** (persistent blocking):
- Set named blocks like "Morning Focus" (7am–11am, every day)
- Blocking activates automatically at the start of each window
- You can have as many windows as you want

**Focus Timer** (on-demand):
- Start a 30min / 1h / 2h / custom session whenever you want
- When the timer expires:
  - If you're **inside** a schedule window → blocking stays on (schedule takes over)
  - If you're **outside** all schedule windows → blocking turns off

---

## 🚀 Installation

### Option 1: Download DMG
1. Download `SteelFocus.dmg` from [Releases](../../releases)
2. Open the DMG and drag `SteelFocus.app` to your `/Applications` folder
3. Launch it — it will appear in your menu bar
4. On first launch, set your master password and save your emergency code

### Option 2: Build from Source
```bash
# Prerequisites: Xcode 15+, xcodegen
brew install xcodegen

# Clone and build
git clone https://github.com/YOUR_USERNAME/SteelFocus.git
cd SteelFocus
xcodegen generate
open SteelFocus.xcodeproj
```

> Build and run in Xcode. The app is unsigned — macOS may ask you to allow it in **System Settings → Privacy & Security**.

---

## 🔐 Security & Password

- Your password is stored in the macOS **Keychain** (not plain text)
- An **emergency recovery code** is shown once during setup — store it safely
- The **Unlock Delay** feature (0–30 min) makes impulsive bypassing harder
- Blocking can only be disabled by providing the correct password

---

## 🏗️ Architecture

```
SteelFocus/
├── Models/
│   ├── AppSettings.swift        # UserDefaults + published state
│   ├── BlockList.swift          # Categories + custom domains
│   ├── FocusSession.swift       # Timer logic + expiry notifications
│   └── ScheduleWindow.swift     # Named time block model
├── Services/
│   ├── BlockEngine.swift        # Orchestrates blocking + schedule + timer
│   ├── HostsFileManager.swift   # /etc/hosts read/write via AppleScript
│   ├── LoginItemManager.swift   # SMAppService launch-at-login
│   └── PasswordService.swift    # Keychain password storage
└── Views/
    ├── MenuBarPopoverView.swift      # Main popover UI
    ├── SettingsView.swift            # Schedule, Domains, Security tabs
    ├── AddScheduleWindowSheet.swift  # Add/edit time block sheet
    └── OnboardingView.swift          # First-launch setup flow
```

---

## 🛠️ Tech Stack

- **SwiftUI** — UI layer
- **Combine** — Reactive state
- **ServiceManagement** — Login item registration (`SMAppService`)
- **Security.framework** — Keychain password storage
- **AppleScript / osascript** — Privileged `/etc/hosts` editing
- **XcodeGen** — Project file generation from `project.yml`

---

## 🤝 Contributing

Pull requests welcome! Please open an issue first to discuss major changes.

1. Fork the repo
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

---

## 📄 License

MIT License — see [LICENSE](LICENSE) for details.

---

<p align="center">Built with ❤️ for people who want to actually focus.</p>
