#Requires -Version 5.1
[CmdletBinding()]
param([ValidateSet('Install','Uninstall','Status','Preview','Check')][string]$Action='Install')
$ErrorActionPreference='Stop'
if (-not [Environment]::Is64BitOperatingSystem) { throw '需要 Windows x64。' }
$source = Join-Path $PSScriptRoot 'skills/first-cursor/hello'
$folder = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'CodexWelcome'
$dest = Join-Path $folder 'CodexWelcome.exe'
$marker = Join-Path $folder 'owner.txt'
$id = 'flint-Z/codex-welcome/v7'
$startup = Join-Path ([Environment]::GetFolderPath('Startup')) 'Codex Welcome.lnk'
$files = @('Intro.mp4','Sleep.png','Hello.exe','CodexWelcome.exe')
function Invoke-WelcomeMonitor([string]$path,[string]$mode) {
    $proc = Start-Process -FilePath $path -ArgumentList $mode -PassThru -Wait -WindowStyle Hidden
    return $proc.ExitCode
}
if ($Action -eq 'Preview') {
    Start-Process -FilePath (Join-Path $source 'Hello.exe') -ArgumentList '--preview'
    return
}
if ($Action -eq 'Check') {
    if ((Invoke-WelcomeMonitor (Join-Path $source 'CodexWelcome.exe') '--self-test') -ne 0) { throw '启动事件测试失败。' }
    Write-Host '启动事件测试通过。'
    return
}
if ($Action -eq 'Status') {
    $running = (Test-Path -LiteralPath $dest) -and ((Invoke-WelcomeMonitor $dest '--status') -eq 0)
    Write-Host "当前用户检测助手运行中  $running"
    Write-Host "随登录启动  $(Test-Path -LiteralPath $startup)"
    return
}
if ((Test-Path -LiteralPath $folder) -and
    (-not (Test-Path -LiteralPath $marker) -or (Get-Content -LiteralPath $marker -Raw).Trim() -ne $id)) {
    throw "保留已有目录，未写入 $folder"
}
$shell = New-Object -ComObject WScript.Shell
if (Test-Path -LiteralPath $startup) {
    $old = $shell.CreateShortcut($startup)
    if ($old.TargetPath -ne $dest -or $old.Arguments -ne '--watch') { throw '已有其他同名登录项，未作修改。' }
}
if ($Action -eq 'Install') {
    foreach ($name in $files) {
        if (-not (Test-Path -LiteralPath (Join-Path $source $name) -PathType Leaf)) { throw "缺少文件 $name" }
    }
    Write-Host '安装当前用户的登录助手。仅在 Codex 主窗口打开时播放动画，不创建桌面快捷方式。'
}
if (Test-Path -LiteralPath $dest) {
    $null = Invoke-WelcomeMonitor $dest '--stop'
    for($i=0; $i -lt 40; $i++) {
        $active=Get-Process -Name CodexWelcome -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $dest }
        if (-not $active) { break }
        Start-Sleep -Milliseconds 100
    }
    if ($active) { throw '上次运行尚未退出，请稍后重试。' }
}
if ($Action -eq 'Uninstall') {
    if (Test-Path -LiteralPath $startup) { Remove-Item -LiteralPath $startup }
    foreach($file in ($files+@('owner.txt'))) {
        $path=Join-Path $folder $file
        if (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path }
    }
    if ((Test-Path -LiteralPath $folder) -and -not (Get-ChildItem -Force -LiteralPath $folder)) { Remove-Item -LiteralPath $folder }
    Write-Host '已停止并移除本用户的启动动画助手及登录项。'
    return
}
New-Item -ItemType Directory -Force -Path $folder | Out-Null
Set-Content -LiteralPath $marker -Value $id -Encoding Ascii
foreach ($name in $files) { Copy-Item -LiteralPath (Join-Path $source $name) -Destination (Join-Path $folder $name) -Force }
$link = $shell.CreateShortcut($startup)
$link.TargetPath=$dest
$link.Arguments='--watch'
$link.Description='Codex Welcome · 检测 Codex 主窗口首次出现并播放本地动画'
$link.WorkingDirectory=$folder
$link.Save()
Start-Process -FilePath $dest -ArgumentList '--watch' -WindowStyle Hidden
Start-Sleep -Milliseconds 600
if ((Invoke-WelcomeMonitor $dest '--status') -ne 0) { throw '检测助手未能启动。' }
Write-Host '已启用。下次打开原来的 Codex 图标即可。运行 Uninstall.cmd 可完整移除助手。'
