# Windows PowerShell 5.1 / PowerShell 7
[CmdletBinding()]
param(
    [string]$Root = '',
    [string]$Hub = 'E:\Basalt-Hub',
    [string]$DesktopExe = '',
    [string]$EngineArchive = '',
    [switch]$SkipHubImport,
    [switch]$BuildOnly,
    [switch]$Rebuild,
    [switch]$Stop
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Tag = 'v0.1.2'
$Commit = 'a1b2a130069a61c42b9f7fa9da4bca769878e4a1'
$EngineTag = 'v0.11.0-ampere.4'
$EngineRepo = 'dunkman/Basalt-Ampere'
$Port = 17443
$EnginePort = 18081
if (-not $Root) {
    if (Test-Path 'E:\') { $Root = 'E:\Basalt-Desktop-Ampere' }
    else { $Root = Join-Path $env:LOCALAPPDATA 'Basalt-Desktop-Ampere' }
}
$Root = [IO.Path]::GetFullPath($Root)
$Hub = [IO.Path]::GetFullPath($Hub)
if ($Root.TrimEnd('\') -eq $Hub.TrimEnd('\') -or $Root.StartsWith($Hub.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'The Ampere Desktop root must be separate from the existing Hub.'
}
$Source = Join-Path $Root 'source'
$Data = Join-Path $Root 'manager'
$Profile = Join-Path $Root 'desktop-profile'
$Exe = Join-Path $Root 'basalt-manager-ampere.exe'
$Patch = Join-Path $PSScriptRoot 'ampere-manager.patch'
$Stamp = Join-Path $Root 'manager-build.txt'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
function Say([string]$Message) { Write-Host "[Ampere] $Message" -ForegroundColor Cyan }
function Run([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program exited with code $LASTEXITCODE." }
}
function Capture([string]$Program, [string[]]$Arguments) {
    $lines = @(& $Program @Arguments)
    if ($LASTEXITCODE -ne 0) { throw "$Program exited with code $LASTEXITCODE." }
    return ($lines -join "`n")
}
function Write-Json([string]$Path, $Value) {
    $s = $Value | ConvertTo-Json -Depth 100
    $null = $s | ConvertFrom-Json
    $temp = $Path + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
    [IO.File]::WriteAllText($temp, $s + "`r`n", $Utf8)
    if (Test-Path -LiteralPath $Path) {
        [IO.File]::Replace($temp, $Path, $null)
    } else { [IO.File]::Move($temp, $Path) }
}
function Tool([string]$Name, [string]$Hint) {
    $found = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $found) { throw "Missing $Name. $Hint. Open a new PowerShell and run this again." }
    return $found.Source
}
function Listener([int]$Number) {
    return @(Get-NetTCPConnection -State Listen -LocalPort $Number -ErrorAction SilentlyContinue)
}
function Own-Manager {
    return @(Get-CimInstance Win32_Process -Filter "Name='basalt-manager-ampere.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.ExecutablePath -and $_.ExecutablePath -eq $Exe })
}
function Refresh-Path {
    $p = @($env:Path, [Environment]::GetEnvironmentVariable('Path','Machine'),
          [Environment]::GetEnvironmentVariable('Path','User'),
          (Join-Path $env:USERPROFILE '.cargo\bin'), (Join-Path $env:USERPROFILE '.local\bin'))
    $env:Path = ($p | Where-Object { $_ }) -join ';'
}
Refresh-Path
if ($Stop) {
    if (@(Listener $EnginePort).Count -gt 0) { throw 'Stop the engine in Basalt Desktop first; then use -Stop.' }
    foreach ($p in (Own-Manager)) { Stop-Process -Id $p.ProcessId -ErrorAction Stop }
    Say 'Ampere Manager stopped. Existing Hub untouched.'
    return
}
if (-not ([Environment]::Is64BitOperatingSystem) -or $env:PROCESSOR_ARCHITECTURE -eq 'ARM64') {
    throw 'This package is for Windows x64 with NVIDIA SM 8.6.'
}
if (-not (Test-Path -LiteralPath $Patch -PathType Leaf)) { throw "Extract all ZIP files first: missing $Patch" }
$null = New-Item -ItemType Directory -Force -Path $Root,$Data,$Profile
$BuildId = "$Commit " + (Get-FileHash -LiteralPath $Patch -Algorithm SHA256).Hash
$NeedBuild = $Rebuild -or -not (Test-Path -LiteralPath $Exe) -or -not (Test-Path -LiteralPath $Stamp)
if (-not $NeedBuild) { $NeedBuild = ([IO.File]::ReadAllText($Stamp).Trim() -ne $BuildId) }
# A CI artifact contains the exact compiled Manager, patch identity and binary checksum.
$bundleExe = Join-Path $PSScriptRoot 'basalt-manager-ampere.exe'
$bundleStamp = Join-Path $PSScriptRoot 'manager-build.txt'
$bundleHash = Join-Path $PSScriptRoot 'manager-sha256.txt'
if ($NeedBuild -and -not $Rebuild -and (Test-Path $bundleExe) -and (Test-Path $bundleStamp) -and (Test-Path $bundleHash)) {
    if (@(Own-Manager).Count -gt 0) { throw 'Stop Ampere Manager with -Stop before replacing it.' }
    if ([IO.File]::ReadAllText($bundleStamp).Trim() -ne $BuildId) { throw 'Prebuilt Manager does not match the included patch.' }
    if ((Get-FileHash -LiteralPath $bundleExe -Algorithm SHA256).Hash -ne [IO.File]::ReadAllText($bundleHash).Trim()) {
        throw 'Prebuilt Manager SHA-256 mismatch; download the artifact again.'
    }
    if ($bundleExe -ne $Exe) { Copy-Item -LiteralPath $bundleExe -Destination $Exe -Force }
    [IO.File]::WriteAllText($Stamp,$BuildId,$Utf8)
    $NeedBuild = $false
    Say 'Using the prebuilt Windows Manager from the verified artifact checksum.'
}
if ($NeedBuild) {
    if (@(Own-Manager).Count -gt 0) { throw 'Stop the Ampere Manager with -Stop before rebuilding.' }
    $git = Tool 'git.exe' 'Install Git: winget install --id Git.Git -e'
    $cargo = Tool 'cargo.exe' 'Install Rust: winget install --id Rustlang.Rustup -e'
    $rustup = Tool 'rustup.exe' 'Install Rustup: winget install --id Rustlang.Rustup -e'
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path $vswhere)) { throw 'Install Visual Studio 2022 Build Tools, C++ Desktop development + Windows SDK (see README).' }
    $vs = (Capture $vswhere @('-latest','-products','*','-requires','Microsoft.VisualStudio.Component.VC.Tools.x86.x64','-property','installationPath')).Trim()
    if (-not $vs) { throw 'MSVC C++ x64 Build Tools missing. Install the C++ Desktop workload + Windows SDK.' }
    $vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
    if (-not (Test-Path $vcvars)) { throw "MSVC environment missing: $vcvars" }
    $environment = @(& cmd.exe /d /c ('call "' + $vcvars + '" >nul && set'))
    if ($LASTEXITCODE -ne 0) { throw 'Could not initialize Visual C++ build environment.' }
    foreach ($line in $environment) {
        if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1],$Matches[2],'Process') }
    }
    $env:AWS_LC_SYS_PREBUILT_NASM = '1'
    $null = Tool 'cmake.exe' 'Install CMake: winget install --id Kitware.CMake -e'
    Say "Installing/checking stable Rust and x64 MSVC target"
    Run $rustup @('toolchain','install','stable','--profile','minimal')
    Run $rustup @('target','add','--toolchain','stable','x86_64-pc-windows-msvc')
    if (-not (Test-Path -LiteralPath $Source)) {
        Say "Cloning official Desktop $Tag"
        Run $git @('-c','core.autocrlf=false','clone','--depth','1','--branch',$Tag,'https://github.com/jesdga95/basalt-desktop.git',$Source)
    }
    if ((Capture $git @('-C',$Source,'rev-parse','HEAD')).Trim() -ne $Commit) {
        throw "Unexpected source revision. Move $Source aside and rerun. No automatic deletion."
    }
    & $git -C $Source apply --check $Patch
    if ($LASTEXITCODE -eq 0) {
        Run $git @('-C',$Source,'apply',$Patch)
    } else {
        & $git -C $Source apply --reverse --check $Patch
        if ($LASTEXITCODE -ne 0) { throw 'Source has unexpected changes. Move the source folder aside and rerun.' }
        Say 'Patch already applied.'
    }
    $oldTargetDir = $env:CARGO_TARGET_DIR
    $targetDir = Join-Path $Root 'cargo-target'
    $env:CARGO_TARGET_DIR = $targetDir
    Push-Location $Source
    try {
        Say 'Running Ampere-specific Rust tests (no physical GPU needed)...'
        Run $cargo @('+stable','test','--release','--locked','-p','basalt-manager','--features','ampere','--target','x86_64-pc-windows-msvc','ampere_port_')
        Say 'Building patched Manager (first build takes time)...'
        Run $cargo @('+stable','build','--locked','--release','-p','basalt-manager','--features','ampere','--target','x86_64-pc-windows-msvc')
        $built = Join-Path $targetDir 'x86_64-pc-windows-msvc\release\basalt-manager.exe'
        if (-not (Test-Path -LiteralPath $built -PathType Leaf)) { throw 'Manager binary missing after build.' }
        Copy-Item -LiteralPath $built -Destination $Exe -Force
        [IO.File]::WriteAllText($Stamp, $BuildId, $Utf8)
    } finally { Pop-Location; $env:CARGO_TARGET_DIR = $oldTargetDir }
}
if ($BuildOnly) { Say "Built: $Exe"; return }

if (@(Listener $Port).Count -gt 0 -and @(Own-Manager).Count -eq 0) {
    throw "Port $Port belongs to another process. No process has been stopped."
}
$own = @(Own-Manager)
if ($own.Count -eq 0) {
    # Never start a second LLM instance beside the existing Hub.
    $busy = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
        Where-Object { $_.LocalPort -in @(3000,8080,8081,$EnginePort) })
    if ($busy.Count -gt 0) {
        $busy | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table | Out-Host
        throw 'Stop Basalt Hub services first (or any service using these ports). No processes were killed.'
    }
    $smi = Tool 'nvidia-smi.exe' 'Install the current NVIDIA driver'
    $rows = (Capture $smi @('--query-gpu=index,name,memory.total,compute_cap,driver_version','--format=csv,noheader,nounits')) -split "`r?`n"
    $cards = @($rows | Where-Object { $_.Trim() } | ConvertFrom-Csv -Header Index,Name,Memory,SM,Driver |
        ForEach-Object { [pscustomobject]@{ Index=[int]$_.Index.Trim(); Name=$_.Name.Trim(); Memory=[int]$_.Memory.Trim(); SM=$_.SM.Trim(); Driver=$_.Driver.Trim() } })
    $ampere = @($cards | Where-Object { $_.SM -eq '8.6' })
    if ($ampere.Count -lt 1) { throw 'No SM 8.6 GPU detected.' }
    if ([int]($ampere[0].Driver.Split('.')[0]) -lt 580) { throw 'NVIDIA driver R580 or newer required.' }
    $cards | Format-Table -AutoSize | Out-Host
    $main = @($ampere | Where-Object { $_.Name -match 'RTX 3080$' })
    $peer = @($ampere | Where-Object { $_.Name -match 'RTX 3060$' -and $_.Memory -ge 11000 })
    $gpuList = [string]$ampere[0].Index
    $dual = ($main.Count -eq 1 -and $peer.Count -eq 1)
    if ($dual) { $gpuList = '{0},{1}' -f $main[0].Index,$peer[0].Index }
    Say "GPU selection: $gpuList"
    $null = New-Item -ItemType Directory -Force -Path (Join-Path $Data 'models'),(Join-Path $Data 'engines')
    $settingsFile = Join-Path $Data 'manager.json'
    $configFile = Join-Path $Data 'basalt_config.json'
    $dirs = @([ordered]@{path=(Join-Path $Data 'models');writable=$true})
    $hubConfig = Join-Path $Hub 'basalt_hub.json'
    if (-not $SkipHubImport -and -not (Test-Path $configFile) -and (Test-Path -LiteralPath $hubConfig -PathType Leaf)) {
        Say "Reading existing Hub config (read-only): $hubConfig"
        $config = Get-Content -LiteralPath $hubConfig -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($config.version -ne 2 -or @($config.models).Count -ne 1) { throw 'Hub config is not v2 with exactly one model. Rerun with -SkipHubImport and configure manually.' }
        $model = $config.models[0]
        if (-not $model.model -or -not [IO.Path]::IsPathRooted([string]$model.model) -or -not (Test-Path -LiteralPath $model.model -PathType Leaf)) {
            throw 'Hub model file missing or relative. Rerun with -SkipHubImport and set model folder manually.'
        }
        $model | Add-Member -NotePropertyName 'gpu' -NotePropertyValue $gpuList -Force
        if ($dual) { $model | Add-Member -NotePropertyName 'gpu-mode' -NotePropertyValue 'peer' -Force }
        else { $model.PSObject.Properties.Remove('gpu-mode') }
        $model.PSObject.Properties.Remove('gpu-share')
        # Never share writable runtime state, caches, dumps, or traces with the original Hub.
        $engine = $null
        if ($config.PSObject.Properties['engine']) { $engine = $config.engine }
        foreach ($section in @($model,$engine)) {
            if ($null -eq $section) { continue }
            foreach ($k in @('conversation-cache-dir','expert-profile-save','trace-dir','diag-dump','dump-residual','dump-routing','dump-mixed','dump-final-r','ppl-out','draft-log','script-filter')) {
                $section.PSObject.Properties.Remove($k)
            }
        }
        # Preserve only non-network server tuning settings. Manager binds its own private loopback port.
        $server = [ordered]@{host='127.0.0.1';port=$EnginePort}
        if ($config.PSObject.Properties['server'] -and $null -ne $config.server) {
            foreach ($k in @('pool-spread','more-samplers','gbnf-grammar','max-payload-mib','model-cache-mib','max-loaded-models','max-queue','queue-timeout','thinking-temperature','force-call-on-reopen')) {
                if ($config.server.PSObject.Properties[$k]) { $server[$k] = $config.server.$k }
            }
        }
        $copy = [ordered]@{version=2;models=@($model);server=$server}
        if ($engine) { $copy['engine']=$engine }
        $modelDir = Split-Path -Parent ([string]$model.model)
        if ($modelDir -ne (Join-Path $Data 'models')) { $dirs += [ordered]@{path=$modelDir;writable=$false} }
        Write-Json $configFile $copy
        Say "Imported model settings into $configFile; original Hub unchanged."
    }
    # Keep user-edited settings on subsequent launches. Add the imported model directory as read-only when initializing.
    if (-not (Test-Path $settingsFile)) {
        Write-Json $settingsFile ([ordered]@{
            name='Basalt Ampere (local)'
            port=$Port; lan=$false; model_dirs=$dirs
            engine_port=$EnginePort; share_api=$false; share_key=$true
            engine_repo=$EngineRepo
        })
    } else {
        $configured = Get-Content -LiteralPath $settingsFile -Raw | ConvertFrom-Json
        if ($configured.port -ne $Port -or $configured.engine_port -ne $EnginePort -or $configured.lan -ne $false -or $configured.share_api -ne $false -or $configured.engine_repo -ne $EngineRepo) {
            throw 'Ampere manager.json has modified ports/repository/network settings. Review it before launching.'
        }
    }

    $activeFile = Join-Path $Data 'engines\active'
    if (-not (Test-Path $activeFile)) {
        $gh = Tool 'gh.exe' 'Install GitHub CLI: winget install --id GitHub.cli -e'
        Run $gh @('auth','status','--hostname','github.com')
        $uv = Tool 'uv.exe' 'Install uv: winget install --id astral-sh.uv -e'
        $name = "basalt-$EngineTag-windows-x64.zip"
        $release = (Capture $gh @('api',"repos/$EngineRepo/releases/tags/$EngineTag")) | ConvertFrom-Json
        $asset = @($release.assets | Where-Object { $_.name -eq $name })
        if ($asset.Count -ne 1 -or $release.tag_name -ne $EngineTag -or $release.draft -or $release.prerelease) { throw 'Cannot find the pinned Ampere release asset.' }
        $sha = [string]$asset[0].digest
        if ($sha -notmatch '^sha256:([0-9a-fA-F]{64})$') { throw 'GitHub archive digest missing.' }
        $expected = $Matches[1]
        $expectedUrl = "https://github.com/$EngineRepo/releases/download/$EngineTag/$name"
        if ($asset[0].browser_download_url -ne $expectedUrl) { throw 'Unexpected release download URL.' }
        $downloadDir = Join-Path $Root 'downloads'
        $null = New-Item -ItemType Directory -Force -Path $downloadDir
        if ($EngineArchive) {
            $archive = [IO.Path]::GetFullPath($EngineArchive)
        } else {
            $archive = Join-Path $downloadDir $name
            if (-not (Test-Path -LiteralPath $archive)) {
                Say "Downloading $name (models will not be downloaded)."
                Run $gh @('release','download',$EngineTag,'--repo',$EngineRepo,'--pattern',$name,'--dir',$downloadDir)
            }
        }
        if (-not (Test-Path -LiteralPath $archive -PathType Leaf)) { throw "Archive missing: $archive" }
        if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $expected -or (Get-Item -LiteralPath $archive).Length -ne [long]$asset[0].size) {
            throw "Archive size or SHA-256 mismatch: $archive. Move the damaged file aside and try again."
        }
        Say 'Verifying signed GitHub Actions provenance...'
        Run $gh @('attestation','verify',$archive,'--repo',$EngineRepo,'--signer-workflow',"$EngineRepo/.github/workflows/release.yml",'--source-ref',"refs/tags/$EngineTag")
        $dest = Join-Path $Data "engines\$EngineTag"
        if (-not (Test-Path $dest)) {
            $stage = Join-Path $Data ('engines\stage-' + [Guid]::NewGuid().ToString('N'))
            try {
                Expand-Archive -LiteralPath $archive -DestinationPath $stage
                $engineRoot = $stage
                if (-not (Test-Path (Join-Path $engineRoot 'bin\basalt.exe'))) {
                    $candidate = @(Get-ChildItem -LiteralPath $stage -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'bin\basalt.exe') })
                    if ($candidate.Count -ne 1) { throw 'Unexpected release archive layout.' }
                    $engineRoot = $candidate[0].FullName
                }
                Move-Item -LiteralPath $engineRoot -Destination $dest
            } finally { if (Test-Path $stage) { Remove-Item -LiteralPath $stage -Recurse -Force } }
            [IO.File]::WriteAllText((Join-Path $dest '.manifest-verified'), $EngineTag, $Utf8)
        } elseif (-not (Test-Path (Join-Path $dest '.manifest-verified'))) {
            throw "Existing engine destination was not installed by this script: $dest. Move it aside and rerun."
        }
        if (-not (Test-Path (Join-Path $dest 'bin\basalt.exe'))) { throw 'Ampere binary missing.' }
        Push-Location $dest
        try {
            Say 'Preparing the isolated Python environment with uv sync...'
            Run $uv @('sync','--locked','--no-progress')
        } finally { Pop-Location }
        if (-not (Test-Path (Join-Path $dest '.venv\Scripts\python.exe'))) { throw 'Python environment is missing.' }
        [IO.File]::WriteAllText($activeFile,$EngineTag,$Utf8)
    }
    # Active engine must belong to an Ampere release; no Blackwell binaries.
    $active = [IO.File]::ReadAllText($activeFile).Trim()
    if ($active -notmatch '^v\d+\.\d+\.\d+-ampere\.\d+$' -or -not (Test-Path (Join-Path $Data "engines\$active\bin\basalt.exe"))) {
        throw 'Unexpected active engine marker. Check the Ampere installation.'
    }

    Say 'Starting Ampere Manager on loopback only...'
    $oldVisible = $env:CUDA_VISIBLE_DEVICES
    $env:CUDA_VISIBLE_DEVICES = $null
    $logTime = Get-Date -Format 'yyyyMMdd-HHmmss'
    $outLog = Join-Path $Root "manager-$logTime.log"
    $errLog = Join-Path $Root "manager-$logTime.err.log"
    try {
        $manager = Start-Process -FilePath $Exe -ArgumentList ('--data-dir "' + $Data + '" --port ' + $Port + ' serve') -WorkingDirectory $Root -RedirectStandardOutput $outLog -RedirectStandardError $errLog -PassThru -WindowStyle Hidden
    } finally { $env:CUDA_VISIBLE_DEVICES=$oldVisible }
    for ($i=0;$i -lt 60;$i++) {
        $manager.Refresh()
        if ($manager.HasExited) { throw "Manager exited. See $errLog" }
        if (@(Listener $Port).Count -gt 0) { break }
        Start-Sleep -Milliseconds 500
    }
    if (@(Listener $Port).Count -eq 0) { throw "Manager did not listen. See $errLog" }
} else { Say 'Ampere Manager is already running.' }

Say "Pairing address: 127.0.0.1:$Port"
Run $Exe @('--data-dir',$Data,'--port',"$Port",'pair')
Say "Manager settings: $Data"
Say 'Open Basalt Desktop 0.1.2 -> connect to another computer -> enter the address and pairing code.'
if (-not $DesktopExe) {
    $possible = @(
        (Join-Path $env:LOCALAPPDATA 'Basalt\current\basalt-desktop.exe'),
        (Join-Path $env:LOCALAPPDATA 'Basalt\current\Basalt.exe'),
        (Join-Path $env:LOCALAPPDATA 'Basalt Desktop\current\basalt-desktop.exe'),
        (Join-Path $env:LOCALAPPDATA 'Basalt Desktop\current\Basalt.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Basalt\Basalt.exe')
    )
    $DesktopExe = $possible | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if ($DesktopExe) {
    $DesktopExe = [IO.Path]::GetFullPath($DesktopExe)
    if (-not (Test-Path -LiteralPath $DesktopExe -PathType Leaf)) { throw "Desktop executable not found: $DesktopExe" }
    $oldProfile = $env:BASALT_NATIVE_PROFILE
    try {
        $env:BASALT_NATIVE_PROFILE = $Profile
        Start-Process -FilePath $DesktopExe -WorkingDirectory $Profile
    } finally { $env:BASALT_NATIVE_PROFILE = $oldProfile }
} else {
    Say 'Desktop was not found automatically. Install official v0.1.2 and rerun with -DesktopExe "C:\path\to\basalt-desktop.exe".'
    Say 'Do not select This computer in Desktop; use the address above to pair with the Ampere Manager.'
}
