[CmdletBinding()]
param([string]$PythonVersion = '3.12',[switch]$Disable,[switch]$SkipBrowserDownload)
Set-StrictMode -Version 2.0
$ErrorActionPreference='Stop'
$root = $PSScriptRoot
$profile = Join-Path $root 'profile'
$web = Join-Path $profile 'agent\web'
$enabled = Join-Path $web 'enabled'
if ($Disable) {
    if (Test-Path -LiteralPath $enabled) { Remove-Item -LiteralPath $enabled -Force }
    Write-Host 'Web tools disabled. New calls will be rejected.'
    return
}
Write-Host 'This enables public Internet requests in the Basalt agent. Search queries go to DuckDuckGo; public URLs go to their websites.'
Write-Host 'Do not include secrets or private files in these queries. Browser sessions are temporary and do not use your personal browser profile.'
if (-not (Test-Path -LiteralPath (Join-Path $root 'Basalt-Ampere.exe') -PathType Leaf)) { throw 'Extract the whole package first.' }
$path = @($env:PATH,[Environment]::GetEnvironmentVariable('Path','Machine'),[Environment]::GetEnvironmentVariable('Path','User'),(Join-Path $env:USERPROFILE '.local\bin'),(Join-Path $env:LOCALAPPDATA 'Programs\uv'))
$env:PATH = ($path | Where-Object { $_ }) -join ';'
$uv = Get-Command uv.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $uv) { throw 'uv is not installed. Install uv, then rerun Enable-Web.cmd. No GitHub login is needed.' }
$null = New-Item -ItemType Directory -Force -Path $web
$venv = Join-Path $web '.venv'
$py = Join-Path $venv 'Scripts\python.exe'
if (Test-Path -LiteralPath $enabled) { Remove-Item -LiteralPath $enabled -Force }
if (-not (Test-Path -LiteralPath $py -PathType Leaf)) {
    & $uv.Source venv --python $PythonVersion $venv
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the web environment.' }
}
$requirements = Join-Path $root 'web-requirements.txt'
& $uv.Source pip install --python $py -r $requirements
if ($LASTEXITCODE -ne 0) { throw 'Could not install Playwright/DDGS.' }
& $py -I -c 'from playwright.sync_api import sync_playwright; from ddgs import DDGS; print("Web Python dependencies ready")'
if ($LASTEXITCODE -ne 0) { throw 'Web Python import failed.' }
if (-not $SkipBrowserDownload) {
    & $py -I -m playwright install chromium
    if ($LASTEXITCODE -ne 0) { throw 'Chromium installation failed.' }
}
& $py -I -c 'from playwright.sync_api import sync_playwright; p=sync_playwright().start(); b=p.chromium.launch(headless=True); b.close(); p.stop(); print("Chromium launch OK")'
if ($LASTEXITCODE -ne 0) { throw 'Chromium not available. Run Enable-Web.cmd without -SkipBrowserDownload.' }
[IO.File]::WriteAllText($enabled,'enabled',[Text.UTF8Encoding]::new($false))
Write-Host 'Web search and fetch are enabled. Open a chat in Basalt Desktop and ask for an Internet search.' -ForegroundColor Green
