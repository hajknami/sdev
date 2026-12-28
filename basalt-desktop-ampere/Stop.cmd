@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start-Basalt-Desktop-Ampere.ps1" -Stop %*
echo.
pause
