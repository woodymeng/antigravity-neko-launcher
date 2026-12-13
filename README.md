<p align="center">
  <img src="assets/demo.gif" alt="Antigravity Neko Boot Preview" width="760" />
</p>

<h1 align="center">Antigravity Neko Boot</h1>

<p align="center">
  <strong>Turn every Google Antigravity launch into a zero-gravity anime opening sequence.</strong><br/>
  <sub>Holographic Periodic Table Ignition · Gemini 4 Neko Trio Animation · Live-Window Handoff · Zero <code>app.asar</code> Modification</sub>
</p>

<p align="center">
  <strong>English</strong> | <a href="./README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/Platform-macOS%2013%2B%20%7C%20Windows%2010%2F11-18181b?style=flat-square" />
  <img alt="Zero Invasion" src="https://img.shields.io/badge/app.asar-Zero%20Modification-2f855a?style=flat-square" />
  <img alt="Native" src="https://img.shields.io/badge/Native-Swift%20%7C%20WPF-2563eb?style=flat-square" />
  <a href="./LICENSE"><img alt="License" src="https://img.shields.io/badge/License-MIT-7c3aed?style=flat-square" /></a>
</p>

---

## Why Antigravity Neko Boot?

Cold-starting **Google Antigravity 2.x** takes several seconds while the local language server and workspace warm up. Instead of staring at a plain loading screen, **Antigravity Neko Boot** bridges that exact warm-up window with an anime-grade hybrid opening sequence — inspired by [dragon-codex-boot](https://github.com/yushua0808-cpu/dragon-codex-boot) and the Bilibili *"Gemini-tan / Neko Trio"* community culture.

- **True Standalone Antigravity Launcher**: Built for every Antigravity user — not tied to any single theme or extension. As a built-in bonus, it launches with `--remote-debugging-port=0` so native CDP ecosystem plugins (themes, localization, quota HUDs) activate automatically on every cold start.
- **Zero `app.asar` Modification**: Never unpacks or patches official Antigravity files, never breaks Apple/Microsoft code signatures, and never interferes with official auto-updates.
- **Unhurried Hybrid Cinema Sequence (~8.6s, `Esc` / Click to skip anytime)**:
  1. **Act 1–2 (0.0s – 2.15s) · Periodic Table Ignition**: A 60/120fps holographic periodic table unfolds in deep space; **`1 H`**, **`6 C`**, and **`10 Ne`** light up one by one, firing converging energy beams into a central four-color Gemini star shockwave.
  2. **Act 3 (2.15s – 8.1s) · Gemini 4 Neko Trio Live Sequence**: Seamless flash-bridge into hardware-decoded full animation of **Carbon**, **Neon**, and **Hydrogen** with a restraint transparent HUD and randomized character quotes.
  3. **Act 4 (8.1s – Live) · Live-Window Handoff**: Timed directly to the final starburst peak, the launcher smoothly morphs toward your real Antigravity window bounds and hands off focus seamlessly.
- **Office-Safe by Default + Optional Easter Egg Audio**: Muted out of the box. Enable sound (`--sound` or `./scripts/set-sound.sh on`) for a starlight arpeggio, subtle meows, and a cute `"极其～"` voice cue (drop `assets/audio/jiqi.wav` to customize).
- **Bring Your Own MP4**: Drop any 720p/1080p MP4 into `assets/videos/trio.mp4` (or set `customVideoPath` in config) to make it your own custom boot movie.

---

## Meet the Gemini 4 Neko Trio

All three switchable Dock / Taskbar icons (`.icns` & `.ico`) are original artwork included right out of the box:

| <img src="assets/neon.jpg" width="144" /> | <img src="assets/carbon.jpg" width="144" /> | <img src="assets/hydrogen.jpg" width="144" /> |
| :---: | :---: | :---: |
| **`10 Ne` · Neon（氖基米）** *(Default)* | **`6 C` · Carbon（碳基米）** | **`1 H` · Hydrogen（氢基米）** |
| Balanced daily engineering & charismatic centerpiece | Deep architecture & heavyweight flagship reasoning | Ultra-fast lightweight sprinter & cheerful energy |
| Cloud blue-violet hair, neon pink/cyan highlights, heterochromia | Obsidian-violet hair, rimless glasses, holographic crystal cube | Snow-white & ice-blue twin-tails, bubbles & Nano Banana charm |

---

## Quick Start

### macOS (13.0+ · Apple Silicon & Intel)

```bash
git clone https://github.com/woodymeng/antigravity-neko-launcher.git
cd antigravity-neko-launcher

# Build native Swift app bundle (Universal 2 binary + icons + boot animation) & install to /Applications
./scripts/install.sh neon
```
Open `/Applications` and drag **Antigravity Studio** onto your Dock. *(If you updated from an older icon, run `killall Dock` once to refresh the Dock icon cache.)*

#### macOS Everyday Commands
```bash
# Preview the full ~8.6s boot sequence (without restarting Antigravity)
"/Applications/Antigravity Studio.app/Contents/MacOS/AntigravityNekoLauncher" --preview

# Preview with sound (starlight chord + meow + "极其～")
"/Applications/Antigravity Studio.app/Contents/MacOS/AntigravityNekoLauncher" --preview --sound

# Switch Dock icon anytime (neon / carbon / hydrogen)
./scripts/switch-mascot.sh carbon
./scripts/switch-mascot.sh hydrogen
./scripts/switch-mascot.sh neon

# Toggle persistent sound setting (default: off)
./scripts/set-sound.sh on
./scripts/set-sound.sh off

# Clean, reversible uninstall (never touches /Applications/Antigravity.app)
./scripts/uninstall.sh
```

### Windows (10 / 11)
1. Download the **-Windows.zip** package from [GitHub Releases](https://github.com/woodymeng/antigravity-neko-launcher/releases/latest) and extract the entire archive. The **x64** build includes .NET 10. Install [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/) if it is missing.
2. Double-click **install.bat** to add **Antigravity Studio** with the Neon icon to your desktop and Start menu. It installs to `%LOCALAPPDATA%\AntigravityNekoBoot\app` for your account without administrator rights. It leaves the official Antigravity shortcuts alone and backs up any existing Antigravity Studio shortcuts.
3. Launch from the new shortcut. Keep the extracted folder and open PowerShell there to preview, switch mascots or uninstall.

```powershell
.\app\AntigravityNekoLauncher.exe --preview
.\app\AntigravityNekoLauncher.exe --preview --sound
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\switch-mascot.ps1 carbon
```

Replace `carbon` with `neon` or `hydrogen` to switch again. You may need to re-pin a cached taskbar icon. Run **uninstall.bat** to remove the launcher. It restores backed-up shortcuts and keeps your settings. If you replaced a shortcut later, it preserves the newer one and reports the backup location.

To build from source, install the .NET 10 SDK and run these commands at the repository root. The ZIP and extracted package are created in dist.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\build.ps1
.\dist\Windows\install.bat
```

---

## Configuration & Customization

Use `~/.config/antigravity-neko/config.json` on macOS or `%LOCALAPPDATA%\AntigravityNekoBoot\config.json` on Windows. Create the file if needed. All fields are optional.

Windows looks in `%LOCALAPPDATA%\Programs\Antigravity\Antigravity.exe` and the Program Files folders. For a custom install, add `"antigravityPath": "D:\\Apps\\Antigravity\\Antigravity.exe"` to the JSON object. Use an absolute local path for a custom video. The Windows voice cue requires a local Chinese voice or your own clip.

```json
{
  "soundEnabled": false,
  "volume": 0.72,
  "customVideoPath": null,
  "maxHandoffWaitSec": 2.5,
  "handoffLeadSec": 0.55,
  "extraArgs": []
}
```

- **Custom Boot Video**: Place an MP4 at `assets/videos/trio.mp4` and rebuild, or set `"customVideoPath": "~/Movies/my-boot.mp4"`.
- **Custom `"极其～"` Voice Clip**: Place `assets/audio/jiqi.wav` or `jiqi.mp3` and rebuild.

---

## Security & Trust Model

| Aspect | Antigravity Neko Boot | Traditional `app.asar` Patchers |
| :--- | :--- | :--- |
| **Modifies `Antigravity.app` / `app.asar`** | **Never** (external standalone launcher) | Unpacks & overwrites core files |
| **Breaks Official Code Signature** | **Never** | Yes (requires ad-hoc re-signing) |
| **Survives Official Auto-Updates** | **Always** | Breaks on most client updates |
| **Network Requests / Telemetry** | Offline local playback, no launcher telemetry | Varies |
| **Requires `sudo` / Disabling SIP** | **Never** | Sometimes |
| **Uninstall** | Delete launcher app / run `uninstall.sh` | Must restore backup or reinstall official client |

---

## Acknowledgements & License

- Inspired by [yushua0808-cpu/dragon-codex-boot](https://github.com/yushua0808-cpu/dragon-codex-boot) and the creative Bilibili Gemini-tan (*"极其猫 / 哈基米"*) community.
- All code and original catgirl artwork in this repository are released under the [MIT License](LICENSE).
- If this launcher brings a smile to your daily coding sessions, a **Star ⭐** is the best encouragement!
