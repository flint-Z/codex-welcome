# Codex Welcome · 是你呀

**继续点原来的 Codex 图标。** 登录助手识别桌面应用启动，在原窗口上方播放 5.6 秒的本地动画。无需 API 密钥，也不会新建桌面启动图标。

![对话开场、苏醒、认出你、笑着迎上来和 Codex 落版](docs/preview.jpg)

[看竖屏对话版 · 10.6 秒](plugins/first-cursor/skills/first-cursor/hello/Welcome-portrait.mp4) · [看横屏启动片 · 5.6 秒](plugins/first-cursor/skills/first-cursor/hello/Intro.mp4) · [三平台检查](https://github.com/flint-Z/codex-welcome/actions/workflows/verify.yml)

## 安装

[下载 ZIP](https://github.com/flint-Z/codex-welcome/archive/refs/heads/main.zip) 并完整解压，或在终端中运行以下命令。

```sh
git clone https://github.com/flint-Z/codex-welcome.git
cd codex-welcome
```

| 系统 | 一次性安装 | 需要的环境 |
| --- | --- | --- |
| Windows x64 | 双击根目录的 **Install.cmd** | 微软商店包 OpenAI.Codex、.NET Framework 4.x、系统 H.264 和 AAC 解码器 |
| macOS | 在仓库目录运行 `sh install.sh` | 桌面应用和 Xcode 命令行工具，缺少时运行 `xcode-select --install` |
| Linux 桌面 | 在仓库目录运行 `sh install.sh` | Python 3.9+、mpv、支持 XDG 自动启动的桌面环境 |

macOS 和 Linux 共用一个安装命令，脚本通过 `uname` 自动选择平台。Ubuntu 或 Debian 可先执行 `sudo apt install python3 mpv`，Fedora 用 `sudo dnf install python3 mpv`，Arch 用 `sudo pacman -S python mpv`。请以当前桌面用户身份安装助手，不要给安装脚本加 sudo。

如果 Codex 正在运行，先保存工作。**完全退出再从原图标打开**即可验证。安装时不会打断现有窗口。无需更改 Dock、任务栏、开始菜单或应用列表。升级旧版的用户可以移除之前自己创建的「Codex · 是你呀」快捷方式，保留系统原图标。

## 播放规则

这是非官方的外部动画。助手会随当前用户登录运行，检测到目标应用打开后，本地播放器会覆盖显示动画。应用和动画同时加载，原窗口有可能先出现一下。助手不修改 Codex 程序文件。新建对话、发送消息、切换标签或回到已有窗口不会触发开场。

- **Windows** 按应用包身份和主窗口匹配。首次前台显示时在窗口所在显示器上播放。最小化再恢复不重播。关闭所有主窗口一秒以上再打开也会播放。
- **macOS** 监听 Codex.app 或 ChatGPT.app 的系统激活通知。每个新进程首次激活播放一次。点红色关闭按钮可能让进程继续运行，使用 ⌘Q 完全退出。
- **Linux** 每 450 毫秒检查当前用户的 Codex 或 ChatGPT 桌面进程，识别带 Electron 应用资源的安装包。进程启动即触发，包括没有前台窗口的启动。非标准打包、容器或进程名可能无法识别。Wayland 下全屏、置顶与焦点取决于合成器。
- 适用于桌面应用。终端里的 Codex CLI、网页和浏览器标签不会触发。关闭到托盘时，程序可能仍在运行。

**单击、空格或 Esc** 跳过。**M** 切换静音。Windows 和 macOS 保存静音偏好，Linux 仅当次生效。

## 预览、检查和卸载

| 操作 | Windows PowerShell | macOS / Linux |
| --- | --- | --- |
| 单独预览 | `.\plugins\first-cursor\Install.ps1 -Action Preview` | `sh install.sh preview` |
| 查看助手状态 | `.\plugins\first-cursor\Install.ps1 -Action Status` | `sh install.sh status` |
| 卸载助手和登录项 | 双击 **Uninstall.cmd** | `sh install.sh uninstall` |

更新时在克隆目录运行 `git pull --ff-only`，再运行安装程序。安装助手不会退出 Codex，不需要修改系统级启动设置。请保留此目录供预览、更新和卸载。Windows 播放器未签名，遇到拦截请检查源码，支持运行 `.\Build.ps1` 自行编译。

## 可选的 Codex 聊天插件

自动开场仅需上面的平台安装步骤。想在聊天中重播，再在仓库根目录用支持插件的 Codex CLI 运行以下命令。已注册过来源时跳过第一行。

```sh
codex plugin marketplace add .
codex plugin add first-cursor@codex-welcome
codex plugin list --marketplace codex-welcome
```

新会话中输入「播放 Codex 启动动画」「静音重播是你呀」或「播放是你呀的竖屏对话版」。对话版是预制的 1080 × 1920、60 fps 短片，由系统播放器打开。只安装聊天插件不会启用登录助手。

移除聊天插件用 `codex plugin remove first-cursor@codex-welcome`。再用 `codex plugin marketplace remove codex-welcome` 移除本项目的来源。

## 登录项和隐私

| 平台 | 安装目录 | 当前用户登录项 |
| --- | --- | --- |
| Windows | `%LOCALAPPDATA%\CodexWelcome` | 启动文件夹里的 `Codex Welcome.lnk` |
| macOS | `~/Library/Application Support/CodexWelcome` | `~/Library/LaunchAgents/com.flintz.codex-welcome.plist` |
| Linux | `$XDG_DATA_HOME/codex-welcome`，默认在 `~/.local/share` | `$XDG_CONFIG_HOME/autostart/codex-welcome.desktop`，默认在 `~/.config` |

检测和播放在本机完成。助手不读取对话、窗口标题、屏幕内容或摄像头，不上传使用记录，不处理 API 密钥。认出观众的情节是动画表演。登录项可以单独卸载。Windows 沿用旧版的静音偏好文件 `%LOCALAPPDATA%\FirstCursor\audio.txt`。

[Windows 检测逻辑](platform/Watch.cs) · [Windows 播放器](plugins/first-cursor/skills/first-cursor/hello/Hello.cs) · [macOS](platform/Mac.swift) · [Linux](platform/linux.py) · [自动化检查](.github/workflows/verify.yml)

动画《是你呀》V5，插件 7.0.0。作者 [flint-Z](https://github.com/flint-Z)。配音来自豆包「团子」，配乐和输入声由 Sound 生成。Codex 名称与图标的权利归相应权利人。本项目为个人创作，与 OpenAI 无官方合作或赞助关系。
