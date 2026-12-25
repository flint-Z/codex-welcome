---
name: first-cursor
description: 播放或静音预览 Codex《是你呀》启动动画、打开竖屏对话原片，或说明如何让原图标触发动画。支持 Windows、macOS、Linux 桌面。
---

# Codex Welcome

只问用法时直接回答。原图标自动播放由本机登录助手提供。仅安装聊天插件不会启用助手。Windows 双击仓库的 Install.cmd，macOS 或 Linux 在仓库根目录运行 sh install.sh。助手只处理桌面应用启动。不要改写用户图标或强退客户端。

预览时识别当前桌面操作系统，使用本文件所在的绝对目录作为下文的 DIR，路径要正确引用。先确认目标存在。以下命令会打开用户请求的播放窗口。

- Windows 用 PowerShell 运行 `Start-Process -FilePath (Join-Path $DIR 'hello/Hello.exe') -ArgumentList '--preview' -Wait`。静音时追加第二个参数 `'--mute'`。
- macOS 启动助手已安装时运行 `"$HOME/Library/Application Support/CodexWelcome/CodexWelcome" --preview`。静音时加 `--mute`。未装助手时可直接用 `open "$DIR/hello/Intro.mp4"`。
- Linux 运行 `mpv --no-config --fullscreen -- "$DIR/hello/Intro.mp4"`。静音时在 `--` 前加 `--mute=yes`。

点名竖屏对话版时使用 `hello/Welcome-portrait.mp4`，Windows 用 Start-Process，macOS 用 open，Linux 用 xdg-open。系统播放器自行控制音量。只需文件时给出链接。无法播放时明确告知并提供原片路径。不要读取聊天、摄像头或生成凭据。
