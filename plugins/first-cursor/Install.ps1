#Requires -Version 5.1
[CmdletBinding()]
param([switch]$NoShortcut)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$runtime = Join-Path $PSScriptRoot 'skills/first-cursor/hello'
$exe = Join-Path $runtime 'Hello.exe'
$version = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'plugin.json') -Encoding UTF8 -Raw | ConvertFrom-Json).version
$id = 'first-cursor@codex-welcome'
$cli = (Get-Command codex.exe,codex.cmd,codex -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $cli) { throw '未找到 Codex CLI。请确认可以运行 codex plugin --help。' }
foreach ($file in 'Hello.exe','Intro.mp4','Sleep.png','Welcome-portrait.mp4') {
    if (-not (Test-Path -LiteralPath (Join-Path $runtime $file) -PathType Leaf)) { throw "缺少文件 $file" }
}
if (-not $NoShortcut) {
    $dest = Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'Codex · 是你呀.lnk'
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($dest)
    if ((Test-Path -LiteralPath $dest) -and ($shortcut.TargetPath -ne $exe -or $shortcut.Arguments)) {
        throw "同名快捷方式已指向其他目标。已保留 $dest，可使用 -NoShortcut 跳过快捷方式。"
    }
}
function Invoke-WelcomeCodexJson {
    param([string[]] $CommandArgs)
    $rows = & $cli @CommandArgs --json
    if ($LASTEXITCODE -ne 0) { throw "命令失败 codex $CommandArgs" }
    return ($rows -join [Environment]::NewLine | ConvertFrom-Json)
}
$beforeEncoding = [Console]::OutputEncoding
try {
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $markets = (Invoke-WelcomeCodexJson @('plugin','marketplace','list')).marketplaces
    $mine = $markets | Where-Object { $_.name -eq 'codex-welcome' }
    if ($mine) {
        if ($mine.root -ne $root) { throw "已注册的 codex-welcome 位于 $($mine.root)。未替换该来源，请直接在原目录安装或使用独立预览。" }
    } else {
        $null = Invoke-WelcomeCodexJson @('plugin','marketplace','add',$root)
    }
    $install = Invoke-WelcomeCodexJson @('plugin','add',$id)
    $installed = (Invoke-WelcomeCodexJson @('plugin','list','--marketplace','codex-welcome')).installed
    if (-not ($installed | Where-Object { $_.pluginId -eq $id -and $_.enabled -and $_.version -eq $version })) { throw '安装后未发现已启用的目标版本。' }
} finally { [Console]::OutputEncoding = $beforeEncoding }
if (-not $NoShortcut) {
    $shortcut.TargetPath = $exe
    $shortcut.Arguments = ''
    $shortcut.WorkingDirectory = $runtime
    $shortcut.WindowStyle = 1
    $shortcut.Description = '播放《是你呀》，同时打开 Codex。Esc 跳过，M 静音。'
    $shortcut.IconLocation = "$exe,0"
    $shortcut.Save()
    if ($shell.CreateShortcut($dest).TargetPath -ne $exe) { throw '快捷方式校验失败。' }
    Write-Host "桌面入口  $dest"
}
Write-Host "已启用 $id  $version"
Write-Host '在新会话中输入「静音重播是你呀」或「播放是你呀的竖屏对话版」。'
