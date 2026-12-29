[CmdletBinding()]
param(
    [string]$PythonVersion = '3.12',
    [switch]$Disable,
    [switch]$SkipBrowserDownload,
    [switch]$AutoLaunch
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$exe = Join-Path $root 'Basalt-Ampere.exe'
$web = Join-Path $root 'profile\agent\web'
$enabled = Join-Path $web 'enabled'
$venv = Join-Path $web '.venv'
$py = Join-Path $venv 'Scripts\python.exe'
$check = Join-Path $root 'web_setup_check.py'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if ($Disable) {
    if (Test-Path -LiteralPath $enabled) { Remove-Item -LiteralPath $enabled -Force }
    Write-Host 'Web tools disabled. New calls will be rejected.'
    return
}
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Extract this hotfix beside Basalt-Ampere.exe.' }
if (-not (Test-Path -LiteralPath $check -PathType Leaf)) { throw 'web_setup_check.py is missing. Extract the complete hotfix.' }

function Test-WebPython {
    if (-not (Test-Path -LiteralPath $py -PathType Leaf)) { return $false }
    # Pass a script FILE, not Python code containing nested native-command quotes.
    & $py -I -X utf8 $check --imports-only | Out-Host
    return ($LASTEXITCODE -eq 0)
}
function Open-Desktop {
    $running = @(Get-Process -Name 'Basalt-Ampere' -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -eq $exe })
    if ($running.Count -eq 0) {
        Start-Process -FilePath $exe -WorkingDirectory $root
    }
}
$null = New-Item -ItemType Directory -Force -Path $web
$lockPath = Join-Path $web 'setup.lock'
$lock = $null
$transcribing = $false
try {
    # Never run two installers against the same venv.
    try {
        $lock = [IO.File]::Open($lockPath,[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
    } catch { throw 'Another web setup is running. Please wait and try again.' }
    if ($AutoLaunch) {
        Start-Transcript -Path (Join-Path $web 'setup.log') -Force | Out-Null
        $transcribing = $true
        if ((Test-Path -LiteralPath $enabled -PathType Leaf) -and (Test-WebPython)) {
            Write-Host 'Web is already enabled. No downloads or extra browser process.'
            Open-Desktop
            return
        }
    }

    Write-Host 'Enabling public Internet requests for the Basalt agent.'
    Write-Host 'Searches may go to DuckDuckGo, Yandex, Brave, Bing, Google or Mojeek; public URLs go to their websites.'
    Write-Host 'Do not send secrets or private files. Browser contexts are temporary.'
    $path = @($env:PATH,[Environment]::GetEnvironmentVariable('Path','Machine'),
        [Environment]::GetEnvironmentVariable('Path','User'),
        (Join-Path $env:USERPROFILE '.local\bin'),(Join-Path $env:LOCALAPPDATA 'Programs\uv'))
    $env:PATH = ($path | Where-Object { $_ }) -join ';'
    $uv = Get-Command uv.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $uv) { throw 'uv is not installed. Install uv, then rerun the web setup.' }
    if (Test-Path -LiteralPath $enabled) { Remove-Item -LiteralPath $enabled -Force }
    if (-not (Test-Path -LiteralPath $py -PathType Leaf)) {
        & $uv.Source venv --python $PythonVersion $venv
        if ($LASTEXITCODE -ne 0) { throw 'Could not create the web environment.' }
    }
    $requirements = Join-Path $root 'web-requirements.txt'
    & $uv.Source pip install --link-mode copy --python $py -r $requirements
    if ($LASTEXITCODE -ne 0) { throw 'Could not install Playwright/DDGS.' }
    if (-not (Test-WebPython)) { throw 'Web Python import failed.' }
    if (-not $SkipBrowserDownload) {
        & $py -I -m playwright install chromium
        if ($LASTEXITCODE -ne 0) { throw 'Chromium installation failed.' }
    }
    & $py -I -X utf8 $check
    if ($LASTEXITCODE -ne 0) { throw 'Chromium is not available. Run Enable-Web.cmd to repair it.' }
    [IO.File]::WriteAllText($enabled,'enabled',$utf8)
    Write-Host 'Web search and fetch are enabled.' -ForegroundColor Green
    if ($AutoLaunch) { Open-Desktop }
} finally {
    if ($transcribing) { Stop-Transcript | Out-Null }
    if ($null -ne $lock) { $lock.Dispose() }
}
