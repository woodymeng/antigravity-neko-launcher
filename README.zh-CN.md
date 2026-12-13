<p align="center">
  <img src="assets/demo.gif" alt="Antigravity Neko Boot 开机动画预览" width="760" />
</p>

<h1 align="center">Antigravity Neko Boot（极其猫三姐妹反重力启动器）</h1>

<p align="center">
  <strong>给 Google Antigravity 2.x 换上一场脱离地心引力的二次元开机大片。</strong><br/>
  <sub>全息元素周期表点火 · Gemini 4 极其猫三姐妹动态演出 · 实时窗口无缝交接 · 零 <code>app.asar</code> 修改</sub>
</p>

<p align="center">
  <a href="./README.md">English</a> | <strong>简体中文</strong>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/Platform-macOS%2013%2B%20%7C%20Windows%2010%2F11-18181b?style=flat-square" />
  <img alt="Zero Invasion" src="https://img.shields.io/badge/app.asar-零侵入不破签名-2f855a?style=flat-square" />
  <img alt="Native" src="https://img.shields.io/badge/Native-Swift%20%7C%20WPF-2563eb?style=flat-square" />
  <a href="./LICENSE"><img alt="License" src="https://img.shields.io/badge/License-MIT-7c3aed?style=flat-square" /></a>
</p>

---

## 为什么做这个启动器？

**Google Antigravity 2.x** 每次冷启动时，后台的语言服务与工作台需要几秒钟预热。与其盯着单调的加载界面干等，不如把这几秒钟变成一场赏心悦目的二次元开机演出——灵感致敬 [dragon-codex-boot](https://github.com/yushua0808-cpu/dragon-codex-boot)（龙娘 Codex 启动器）与 B站爆火的 **Gemini 4 极其猫 / 哈基米三姐妹（碳基米 · 氖基米 · 氢基米）** 社区二创文化。

- **纯正独立的 Antigravity 开机启动器**：面向所有反重力用户，不绑定任何单一主题或扩展；同时开箱自动附带 `--remote-debugging-port=0`，顺手让 `Claude Studio`、各类原生汉化/配额插件在每次冷启动后自动激活，省去手动敲命令的麻烦。
- **彻底零侵入、不破官方签名**：绝不拆包或改写 `app.asar`，不触碰官方安装目录，不影响官方自动更新，随时一键删除无痕还原。
- **舒展电影级混合开机演出（约 8.6 秒，恰好覆盖冷启动预热，随时按 `Esc` / 点击秒跳）**：
  1. **第 1–2 幕（0.0s – 2.15s）· 全息元素周期表唤醒**：深空星海中浮现全息化学元素周期表，**`1 H`（氢基米）**、**`6 C`（碳基米）**、**`10 Ne`（氖基米）** 依次点亮并射出三色能量束，在画面正中央汇聚成四色 Gemini 四芒星冲击波。
  2. **第 3 幕（2.15s – 8.1s）· 极其猫三姐妹动态大片**：星芒闪白零帧延迟切入硬件解码的完整动态三姐妹演出，搭配极克制的透明 HUD 与随机极其猫玩梗台词。
  3. **第 4 幕（8.1s – 就绪）· 实时窗口无缝交接（Live-Window Handoff）**：精准踩在片尾四芒星璀璨白光爆发瞬间，探测真实 Antigravity 窗口坐标并平滑缩放淡出，无声交接焦点到已就绪的工作台。
- **默认静音不社死 + 可选喵喵与“极其～”彩蛋**：开箱默认完全静音，办公室/图书馆放心用；开启音效后解锁赛博星光和弦 + 俏皮喵喵声 + 一声“极其～”语音彩蛋（支持放入 `assets/audio/jiqi.wav` 替换任意自录/CV 配音）。
- **自由替换自定义 MP4**：把任意自己喜欢的 720p/1080p MP4 放进 `assets/videos/trio.mp4`（或在配置里指定本地路径），即可变身你的专属开机大片。

---

## Gemini 4 极其猫三姐妹（程序坞 / 任务栏图标一键切换）

三只猫娘均采用统一画风的原创高清插画，开箱内置全套 macOS 圆角阴影 `.icns` 与 Windows 多尺寸 `.ico` 图标：

| <img src="assets/neon.jpg" width="144" /> | <img src="assets/carbon.jpg" width="144" /> | <img src="assets/hydrogen.jpg" width="144" /> |
| :---: | :---: | :---: |
| **`10 Ne` · 氖基米（Neon）** *（默认）* | **`6 C` · 碳基米（Carbon）** | **`1 H` · 氢基米（Hydrogen）** |
| 均衡主力 · 高情商元气门面担当 | 深度推理旗舰 · 冷静优雅大姐头 | 轻量极速工兵 · 风一样的元气小妹 |
| 云端蓝紫霓虹挑染、电光蓝×粉异色瞳、四色星发夹与发光耳机 | 黑曜石蓝紫长发、无框细边眼镜、掌心全息星轨立方体 | 雪白渐天蓝双马尾、蓝×金异色瞳、失重气泡与小香蕉彩蛋 |

---

## 快速开始

### macOS（13.0+ · Apple Silicon & Intel 通用）

```bash
git clone https://github.com/woodymeng/antigravity-neko-launcher.git
cd antigravity-neko-launcher

# 一键编译原生 Swift 启动器（Apple Silicon 与 Intel 双架构）并安装到 /Applications
./scripts/install.sh neon
```
打开访达 → **应用程序**，把 **Antigravity Studio** 拖到程序坞即可！*(若替换旧图标后程序坞未立刻刷新，终端执行一次 `killall Dock` 即可。)*

#### 日常常用命令
```bash
# 单独预览完整 8.6 秒开机大片（不重启当前 Antigravity）
"/Applications/Antigravity Studio.app/Contents/MacOS/AntigravityNekoLauncher" --preview

# 预览带音效版（星光和弦 + 喵喵声 + “极其～”语音彩蛋）
"/Applications/Antigravity Studio.app/Contents/MacOS/AntigravityNekoLauncher" --preview --sound

# 随时一键切换程序坞猫娘图标（neon / carbon / hydrogen）
./scripts/switch-mascot.sh carbon
./scripts/switch-mascot.sh hydrogen
./scripts/switch-mascot.sh neon

# 永久开关音效（默认 off 静音）
./scripts/set-sound.sh on
./scripts/set-sound.sh off

# 无痕卸载（绝不触碰原版 /Applications/Antigravity.app）
./scripts/uninstall.sh
```

### Windows（10 / 11）
1. 从 [GitHub Releases](https://github.com/woodymeng/antigravity-neko-launcher/releases/latest) 下载名字以 **-Windows.zip** 结尾的发布包，完整解压到本地文件夹。支持 Windows 10/11 **x64**，自带 .NET 10 运行库。需要 [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/)，缺少时请先安装。
2. 双击 **install.bat**，在桌面和开始菜单创建默认氖基米图标的 **Antigravity Studio**。程序安装到当前用户的 `%LOCALAPPDATA%\AntigravityNekoBoot\app`，无需管理员权限。原版 Antigravity 快捷方式保持不变，同名的 Antigravity Studio 快捷方式会先备份。
3. 平时从新快捷方式启动。保留解压目录，在该目录打开 PowerShell 即可预览、切换图标或卸载。

```powershell
.\app\AntigravityNekoLauncher.exe --preview
.\app\AntigravityNekoLauncher.exe --preview --sound
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\switch-mascot.ps1 carbon
```

把 `carbon` 换成 `neon` 或 `hydrogen` 即可切换。已固定到任务栏的图标可能需要重新固定。双击 **uninstall.bat** 卸载时会还原备份并保留个人配置。若同名快捷方式后来被替换，卸载会保留新快捷方式并提示备份位置。

想自己编译？安装 .NET 10 SDK，在仓库根目录运行下方命令。生成的压缩包和安装目录均在 dist 下。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\build.ps1
.\dist\Windows\install.bat
```

---

## 自定义配置

macOS 使用 `~/.config/antigravity-neko/config.json`，Windows 使用 `%LOCALAPPDATA%\AntigravityNekoBoot\config.json`。文件不存在时可自行创建，所有字段均可选。

Windows 默认查找 `%LOCALAPPDATA%\Programs\Antigravity\Antigravity.exe` 和 Program Files 下的安装。若安装在其他目录，请在 JSON 中添加字段 `"antigravityPath": "D:\\Apps\\Antigravity\\Antigravity.exe"`。自定义视频也请使用本地绝对路径。Windows 语音彩蛋需要本机中文语音或自备配音。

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

- **更换自定义开机视频**：直接覆盖 `assets/videos/trio.mp4` 后重新构建，或在配置中填写 `"customVideoPath": "~/Movies/my-boot.mp4"`。
- **更换自定义“极其～”配音**：放入 `assets/audio/jiqi.wav` 或 `jiqi.mp3` 后重新构建即可生效。

---

## 安全与零侵入对比

| 对比维度 | Antigravity Neko Boot（本项目） | 传统 `app.asar` 拆包补丁 |
| :--- | :--- | :--- |
| **是否修改 `Antigravity.app` / `app.asar`** | **绝不修改**（纯外部独立启动器） | 解包并覆盖官方核心文件 |
| **是否破坏官方代码签名** | **完全保留** | 会破坏签名（需本地自签名） |
| **官方自动更新兼容性** | **永久兼容，无需重打补丁** | 每次更新容易失效或报错 |
| **联网与隐私** | 本地离线播放，启动器自身不采集遥测 | 视具体项目而定 |
| **系统权限要求** | **无需 `sudo`、无需关闭 SIP** | 部分需要管理员权限 |
| **卸载成本** | 直接删掉启动器或跑 `uninstall.sh` | 需恢复备份或重装官方包 |

---

## 致谢与开源协议

- 致敬 [yushua0808-cpu/dragon-codex-boot](https://github.com/yushua0808-cpu/dragon-codex-boot) 带来的无缝启动动画灵感，以及充满活力的 B站 Gemini 娘（极其猫 / 哈基米）二创社区。
- 本仓库所有源码与三姐妹原创插画均基于 [MIT License](LICENSE) 开源。
- 如果左龙娘（Codex）、右猫娘（Antigravity）让你的程序坞更有灵魂，欢迎点一颗 **Star ⭐** 支持！
