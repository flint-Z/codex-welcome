@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0plugins\first-cursor\Install.ps1" %*
set "result=%errorlevel%"
if /I not "%~1"=="-NoShortcut" pause
exit /b %result%
