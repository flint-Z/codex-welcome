---
name: first-cursor
description: 当用户明确要在 Windows 上播放、预览或重播 Codex 开机动画《是你呀》、打开竖屏对话版，或询问本机启动器用法时使用。
---

# Codex 启动动画 · 是你呀

只问用法时直接回答。所有路径均相对当前 SKILL.md 所在目录。将该目录的绝对路径赋给 PowerShell 变量 `$dir`。播放前确认目标文件存在，缺少文件时说明具体路径，不擅自换片。

## 播放

默认预览第五版 5.6 秒横屏启动动画，不启动第二个客户端。以下命令会显示播放窗口。

```powershell
$exe = Join-Path $dir 'hello/Hello.exe'
$player = Start-Process -FilePath $exe -ArgumentList '--preview' -PassThru -Wait
$player.ExitCode
```

静音预览用 `-ArgumentList '--preview','--mute'`。退出码 0 表示播完或跳过。出错时提供同目录 Intro.mp4 的链接。

明确点名「竖屏对话版」时，用系统播放器打开含问答的 10.6 秒原片。用户仅想要文件时直接给出该文件的链接。如要求静音打开竖屏原片，给出文件链接并说明需通过系统播放器静音。

```powershell
Start-Process -FilePath (Join-Path $dir 'hello/Welcome-portrait.mp4')
```

## 启动和控制

双击桌面「Codex · 是你呀」会在播放横屏动画时请求 Windows 激活 Codex。单击、空格或 Esc 跳过，M 切换并记住静音。系统原图标直接打开客户端。竖屏原片由系统播放器控制。认出观众是预制情节，不使用摄像头。不要强退应用、访问私人对话或模拟按键。
