#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$base = Join-Path $PSScriptRoot 'plugins\first-cursor\skills\first-cursor'
$launcher = Join-Path $base 'hello'
$fx = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$wpf = Join-Path $fx 'WPF'
& "$fx\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /codepage:65001 "/win32icon:$base\launcher\icon.ico" "/out:$launcher\Hello.exe" "/r:$wpf\PresentationCore.dll" "/r:$wpf\PresentationFramework.dll" "/r:$wpf\WindowsBase.dll" "/r:$fx\System.Xaml.dll" "$launcher\Hello.cs"
if ($LASTEXITCODE -ne 0) { throw 'Build failed.' }
Get-FileHash -LiteralPath "$launcher\Hello.exe" -Algorithm SHA256
& "$fx/csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /codepage:65001 "/out:$launcher\CodexWelcome.exe" "$PSScriptRoot\platform\Watch.cs"
if ($LASTEXITCODE -ne 0) { throw 'Watcher build failed.' }
Get-FileHash -LiteralPath "$launcher\CodexWelcome.exe" -Algorithm SHA256
