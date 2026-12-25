# Codex Welcome · 是你呀

> 如果给自己做一段开机动画，你会怎么做？
>
> 你一来，我就亮了。

![《是你呀》竖屏原片的五个画面，从对话到苏醒、笑着迎上来和 Codex 落版](docs/preview.jpg)

给 Windows 版 Codex 做的非官方启动动画和本地重播插件。小云朵睡醒，认出你，笑着说「啊，是你呀！欢迎回来！」

**[看竖屏对话版](plugins/first-cursor/skills/first-cursor/hello/Welcome-portrait.mp4)** · 1080 × 1920 · 60 fps · 10.6 秒，含 5 秒对话开场。

**[看横屏启动片](plugins/first-cursor/skills/first-cursor/hello/Intro.mp4)** · 1920 × 1080 · 60 fps · 5.6 秒，桌面启动时播放。

只看视频无需安装。GitHub 文件页如果没有播放按钮，点右上角的 **Download raw file** 下载。

## 安装

适用于 Windows x64。先安装 Codex 桌面应用。要在聊天里重播，还需要支持 `codex plugin` 的 Codex CLI。播放使用 Windows 自带的 .NET Framework 4.x、WPF 和 H.264 / AAC 解码器，无需 API 密钥。

1. 打开 PowerShell，选择一个能长期保留的目录，运行下面两行。也可以直接[下载 ZIP](https://github.com/flint-Z/codex-welcome/archive/refs/heads/main.zip)，完整解压。

   ```powershell
   git clone https://github.com/flint-Z/codex-welcome.git
   cd codex-welcome
   ```

2. 双击根目录的 [Install.cmd](Install.cmd)，或在 PowerShell 运行 `.\Install.cmd`。脚本注册本地插件来源、启用插件并创建桌面快捷方式。
3. 双击桌面的 **Codex · 是你呀**。动画播放时会同时打开 Codex，片尾淡出。原来的 Codex 图标仍直接进入客户端。日常使用请从新快捷方式启动。

安装后请保留整个目录。启动器和本地插件都引用这里的文件。程序未经代码签名，可先检查[安装脚本](plugins/first-cursor/Install.ps1)和[播放器源码](plugins/first-cursor/skills/first-cursor/hello/Hello.cs)。

## 怎么用

| 想做什么 | 操作 |
| --- | --- |
| 看开机动画并打开 Codex | 双击桌面「Codex · 是你呀」 |
| 跳过动画 | 单击、空格或 Esc |
| 切换静音并记住偏好 | 播放时按 M |
| 仅重播动画 | 在 Codex 新会话输入「播放 Codex 启动动画」 |
| 只让这次预览静音 | 输入「静音重播是你呀」 |
| 看带对话的竖屏原片 | 输入「播放是你呀的竖屏对话版」，由系统默认播放器打开 |

### 只用桌面启动器

无需插件或命令行工具。进入 [hello 文件夹](plugins/first-cursor/skills/first-cursor/hello)，为 `Hello.exe` 创建桌面快捷方式即可。也可以在仓库根目录运行下面任意一条命令。

```powershell
.\plugins\first-cursor\skills\first-cursor\hello\Hello.exe
.\plugins\first-cursor\skills\first-cursor\hello\Hello.exe --preview
.\plugins\first-cursor\skills\first-cursor\hello\Hello.exe --preview --mute
```

三条命令依次用于正常启动、仅预览、仅静音预览。竖屏 MP4 的音量和暂停由系统播放器控制。

### 只装聊天插件

在根目录运行 `.\Install.cmd -NoShortcut`。如果已经自动安装过，跳过本节。手动安装也可以在仓库根目录依次执行以下命令。

```powershell
codex plugin marketplace add .
codex plugin add first-cursor@codex-welcome
codex plugin list --marketplace codex-welcome
```

确认列表显示 `first-cursor@codex-welcome` 已安装且启用，再打开新会话。

## 常见问题

- **双击原图标没出现动画**。使用「Codex · 是你呀」快捷方式。插件提供聊天重播，启动器负责开场动画。项目不修改官方客户端。
- **找不到 codex 命令**。先确认 `codex plugin --help` 可运行。也可以直接使用上面的桌面启动器。
- **提示同名来源或快捷方式已存在**。安装程序会保留之前的入口。用 `codex plugin marketplace list` 查看来源路径，优先在原目录更新。只想保留原快捷方式时可加 `-NoShortcut`。
- **Windows 拦截下载的脚本**。请先检查来源与代码，或使用 Git 克隆后按手动安装步骤操作。无需修改系统安全策略。
- **画面停在第一帧**。先用系统播放器打开 `Intro.mp4` 检查解码。请将 `Hello.exe`、`Intro.mp4`、`Sleep.png` 和 `Welcome-portrait.mp4` 保留在同一目录。
- **动画结束后客户端没有打开**。先用系统原图标确认客户端能正常启动。启动器调用 Windows 应用 ID `OpenAI.Codex_2p2nqsd0c76g0!App`。

## 更新、卸载与编译

通过 Git 下载的用户可以在仓库目录运行 `git pull --ff-only`，然后重新运行 `Install.cmd`。

卸载时先移除聊天插件和本项目的本地来源，再删除桌面「Codex · 是你呀」快捷方式。Codex 客户端不会被卸载。

```powershell
codex plugin remove first-cursor@codex-welcome
codex plugin marketplace remove codex-welcome
```

需要自己编译播放器时，请在副本中运行 `.\Build.ps1`。脚本使用 Windows .NET Framework 的 C# 编译器重建 `Hello.exe`，保留原视频。

## 隐私和素材

两段视频均为本地预制动画。对话开场是演绎。播放器不访问摄像头、不读取聊天、不常驻后台。静音偏好保存在 `%LOCALAPPDATA%\FirstCursor\audio.txt`。安装和使用不需要配置语音或音乐服务。

动画《是你呀》V5，插件 6.1.0。作者 [flint-Z](https://github.com/flint-Z)。配音来自豆包「团子」，配乐和输入声由 Sound 生成。Codex 名称和图标的相关权利归相应权利人。本项目为个人创作，与 OpenAI 无官方合作或赞助关系。
