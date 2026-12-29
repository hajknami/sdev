@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Enable-Web.ps1" %*
set "RC=%ERRORLEVEL%"
pause
exit /b %RC%
