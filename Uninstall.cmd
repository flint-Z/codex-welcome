@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0plugins\first-cursor\Install.ps1" -Action Uninstall
set "result=%errorlevel%"
if /I not "%~1"=="--quiet" pause
exit /b %result%
