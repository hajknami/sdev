# Windows PowerShell 5.1 / PowerShell 7
[CmdletBinding()]
param(
    [string]$Hub = 'E:\Basalt-Hub',
    [string]$LocalEnginePath = '',
    [string]$ConfigPath = '',
    [switch]$SkipHubImport,
    [switch]$PrepareOnly
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$EngineRepo = 'dunkman/Basalt-Ampere'
$Port = 17444
$EnginePort = 18082
$Root = $PSScriptRoot
$Profile = Join-Path $Root 'profile'
$Data = Join-Path $Profile 'manager'
$Exe = Join-Path $Root 'Basalt-Ampere.exe'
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
function Refresh-Path {
    $p = @($env:Path, [Environment]::GetEnvironmentVariable('Path','Machine'),
          [Environment]::GetEnvironmentVariable('Path','User'),
          (Join-Path $env:USERPROFILE '.cargo\bin'), (Join-Path $env:USERPROFILE '.local\bin'))
    $env:Path = ($p | Where-Object { $_ }) -join ';'
}
function Find-LocalEngine {
    param([string]$Requested)
    $candidates = @()
    if ($Requested) {
        $candidates += $Requested
    } else {
        $candidates += $PSScriptRoot
        $candidates += 'E:\basalt-v0.11.0-ampere.2-windows-x64'
        $previousActive = 'E:\Basalt-Desktop-Ampere\manager\engines\active'
        if (Test-Path -LiteralPath $previousActive -PathType Leaf) {
            $previousTag = [IO.File]::ReadAllText($previousActive).Trim()
            if ($previousTag -match '^v\d+\.\d+\.\d+-ampere\.\d+$') { $candidates += (Join-Path (Split-Path -Parent $previousActive) $previousTag) }
        }
        $hubSettings = Join-Path $Hub 'hub-settings.json'
        if (Test-Path -LiteralPath $hubSettings -PathType Leaf) {
            try {
                $saved = Get-Content -LiteralPath $hubSettings -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($saved.PSObject.Properties['basalt_exe'] -and $saved.basalt_exe) {
                    $candidates += (Split-Path -Parent (Split-Path -Parent ([string]$saved.basalt_exe)))
                }
            } catch { Say 'Could not read Hub engine path; trying the local release folder.' }
        }
        if (Test-Path 'E:\') {
            $candidates += @(Get-ChildItem -LiteralPath 'E:\' -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^basalt-v\d+\.\d+\.\d+-ampere\.\d+-windows-x64$' } |
                Sort-Object LastWriteTime -Descending | Select-Object -ExpandProperty FullName)
        }
    }
    foreach ($candidate in $candidates) {
        if (-not $candidate) { continue }
        $folder = [IO.Path]::GetFullPath([string]$candidate)
        $leaf = Split-Path -Leaf $folder
        if ($leaf -match '^basalt-(v\d+\.\d+\.\d+-ampere\.\d+)-windows-x64$') { $localTag = $Matches[1] }
        elseif ($leaf -match '^(v\d+\.\d+\.\d+-ampere\.\d+)$') { $localTag = $Matches[1] }
        else { continue }
        if ((Test-Path -LiteralPath (Join-Path $folder 'bin\basalt.exe') -PathType Leaf) -and
            (Test-Path -LiteralPath (Join-Path $folder 'serve') -PathType Container) -and
            (Test-Path -LiteralPath (Join-Path $folder 'docs') -PathType Container)) {
            return [pscustomobject]@{Path=$folder;Tag=$localTag}
        }
    }
    throw 'Local Ampere engine not found. Run this launcher with -LocalEnginePath "E:\basalt-v0.11.0-ampere.2-windows-x64". The directory must contain bin\basalt.exe, serve and docs.'
}
function Copy-RuntimeTree([string]$From, [string]$To) {
    if (-not (Test-Path -LiteralPath $From -PathType Container)) { return }
    $null = New-Item -ItemType Directory -Force -Path $To
    & robocopy.exe $From $To /E /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Host
    if ($LASTEXITCODE -ge 8) { throw "Copy failed ($LASTEXITCODE): $From" }
}

Refresh-Path
if (-not ([Environment]::Is64BitOperatingSystem) -or $env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { throw 'Windows x64 is required.' }
if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) { throw 'Extract the complete archive. Basalt-Ampere.exe is missing.' }
$hashFile = Join-Path $Root 'desktop-sha256.txt'
if (-not (Test-Path -LiteralPath $hashFile -PathType Leaf)) { throw 'Desktop checksum file missing.' }
if ((Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash -ne [IO.File]::ReadAllText($hashFile).Trim()) { throw 'Desktop executable checksum mismatch.' }
$null = New-Item -ItemType Directory -Force -Path $Root,$Profile,$Data
# Do not alter live runtime state while the new Desktop is running.
$already = @(Get-CimInstance Win32_Process -Filter "Name='Basalt-Ampere.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.ExecutablePath -and $_.ExecutablePath -eq $Exe })
if ($already.Count) { throw 'Close Basalt Ampere Desktop before running Setup again.' }
if (@(Listener $Port).Count -or @(Listener $EnginePort).Count) { throw 'Port 17444 or 18082 is already in use. Close the other service. No process has been stopped.' }
Say 'Close the old Hub and external Ampere Manager if they are running. This app starts its own local Manager.'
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
$activeFile = Join-Path $Data 'engines\active'
$localEngine = $null
if (-not (Test-Path -LiteralPath $activeFile)) {
    $localEngine = Find-LocalEngine -Requested $LocalEnginePath
    Say "Using existing engine: $($localEngine.Path) ($($localEngine.Tag))"
}
$hubConfig = Join-Path $Hub 'basalt_hub.json'
if (-not (Test-Path -LiteralPath $hubConfig -PathType Leaf)) {
    $previousConfig = 'E:\Basalt-Desktop-Ampere\manager\basalt_config.json'
    if (Test-Path -LiteralPath $previousConfig -PathType Leaf) { $hubConfig = $previousConfig }
}
if ($ConfigPath) {
    $hubConfig = [IO.Path]::GetFullPath($ConfigPath)
    if (-not (Test-Path -LiteralPath $hubConfig -PathType Leaf)) { throw "Config not found: $hubConfig" }
} elseif (-not (Test-Path -LiteralPath $hubConfig -PathType Leaf) -and $null -ne $localEngine) {
    foreach ($candidate in @('basalt_hub.json','basalt_config.json')) {
        $testConfig = Join-Path $localEngine.Path $candidate
        if (Test-Path -LiteralPath $testConfig -PathType Leaf) {
            $hubConfig = $testConfig
            break
        }
    }
}
if (-not $SkipHubImport -and -not (Test-Path $configFile) -and (Test-Path -LiteralPath $hubConfig -PathType Leaf)) {
    try {
        Say "Reading existing Hub config (read-only): $hubConfig"
        $config = Get-Content -LiteralPath $hubConfig -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($config.version -ne 2 -or @($config.models).Count -ne 1) { throw 'Hub config is not v2 with exactly one model. Rerun with -SkipHubImport and configure manually.' }
        $model = $config.models[0]
        if (-not $model.model) { throw 'Config has no model path. Rerun with -SkipHubImport and set model folder manually.' }
        $modelPath = [string]$model.model
        if (-not [IO.Path]::IsPathRooted($modelPath)) {
            $modelPath = [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $hubConfig) $modelPath))
        }
        if (-not (Test-Path -LiteralPath $modelPath -PathType Leaf)) {
            throw "Model file missing: $modelPath. Rerun with -SkipHubImport and set model folder manually."
        }
        $model.model = $modelPath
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
    } catch {
        if ($ConfigPath) { throw }
        Write-Warning ("Could not import the previous configuration; configure the existing model in Desktop. " + $_.Exception.Message)
    }
}
if ($null -ne $localEngine) {
    foreach ($folder in @((Join-Path $localEngine.Path 'models'), (Join-Path $Hub 'models'))) {
        if ((Test-Path -LiteralPath $folder -PathType Container) -and -not @($dirs | Where-Object { $_.path -eq $folder }).Count) {
            $dirs += [ordered]@{path=$folder;writable=$false}
        }
    }
}
$oldSettings = 'E:\Basalt-Desktop-Ampere\manager\manager.json'
if (Test-Path -LiteralPath $oldSettings -PathType Leaf) {
    try {
        $old = Get-Content -LiteralPath $oldSettings -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($d in @($old.model_dirs)) {
            if ($d.path -and (Test-Path -LiteralPath $d.path -PathType Container) -and -not @($dirs | Where-Object { $_.path -eq $d.path }).Count) {
                $dirs += [ordered]@{path=[string]$d.path;writable=$false}
            }
        }
    } catch { Say 'Could not import previous model folders; add them in Models if needed.' }
}
# Keep user-edited settings on subsequent launches. Add the imported model directory as read-only when initializing.
if (-not (Test-Path $settingsFile)) {
    Write-Json $settingsFile ([ordered]@{
        name='Basalt Ampere (This PC)'
        port=$Port; lan=$false; model_dirs=$dirs
        engine_port=$EnginePort; share_api=$false; share_key=$true
        engine_repo=$EngineRepo
    })
} else {
    $configured = Get-Content -LiteralPath $settingsFile -Raw | ConvertFrom-Json
    if ($configured.port -ne $Port -or $configured.engine_port -ne $EnginePort -or $configured.lan -ne $false -or $configured.share_api -ne $false -or $configured.engine_repo -ne $EngineRepo) {
        throw 'Ampere manager.json has modified ports/repository/network settings. Review it before launching.'
    }
    $added = $false
    foreach ($d in @($dirs | Where-Object { -not $_.writable })) {
        if (-not @($configured.model_dirs | Where-Object { $_.path -eq $d.path }).Count) {
            $configured.model_dirs = @($configured.model_dirs) + @([pscustomobject]$d)
            $added = $true
        }
    }
    if ($added) { Write-Json $settingsFile $configured }
}

if (-not (Test-Path -LiteralPath $activeFile)) {
    $EngineTag = $localEngine.Tag
    $dest = Join-Path $Data "engines\$EngineTag"
    if (Test-Path -LiteralPath $dest) {
        if (-not (Test-Path -LiteralPath (Join-Path $dest '.local-engine-import') -PathType Leaf)) {
            throw "Existing target engine cannot be identified as a local import: $dest"
        }
    } else {
        $stage = Join-Path $Data ('engines\stage-' + [Guid]::NewGuid().ToString('N'))
        $null = New-Item -ItemType Directory -Path $stage
        try {
            Say 'Copying only the existing engine runtime. Models are not copied.'
            foreach ($tree in @('bin','serve','docs','tools','data\profiles','data\draft-vocab','data\bench','.venv')) {
                Copy-RuntimeTree (Join-Path $localEngine.Path $tree) (Join-Path $stage $tree)
            }
            foreach ($file in @('pyproject.toml','uv.lock','LICENSE','THIRD_PARTY_LICENSES','README.md','data\flags.toml')) {
                $from = Join-Path $localEngine.Path $file
                if (Test-Path -LiteralPath $from -PathType Leaf) {
                    $target = Join-Path $stage $file
                    $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target)
                    Copy-Item -LiteralPath $from -Destination $target
                }
            }
            if (-not (Test-Path -LiteralPath (Join-Path $stage 'bin\basalt.exe') -PathType Leaf)) { throw 'Local engine binary missing after copy.' }
            [IO.File]::WriteAllText((Join-Path $stage '.local-engine-import'),$localEngine.Path,$Utf8)
            Move-Item -LiteralPath $stage -Destination $dest
        } finally { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force } }
    }
    $python = Join-Path $dest '.venv\Scripts\python.exe'
    $pythonOk = $false
    if (Test-Path -LiteralPath $python -PathType Leaf) {
        & $python -c 'import sys; print(sys.prefix)'
        $pythonOk = ($LASTEXITCODE -eq 0)
    }
    if (-not $pythonOk) {
        $uv = Tool 'uv.exe' 'Install uv or prepare the Python environment in the original engine folder'
        Push-Location $dest
        try {
            Say 'Preparing Python with uv using local cache (offline)...'
            & $uv sync --locked --offline --no-progress
            if ($LASTEXITCODE -ne 0) { throw "Offline Python setup failed. Run uv sync in the copied engine directory: $dest. No GitHub login is needed." }
        } finally { Pop-Location }
    }
    if (-not (Test-Path -LiteralPath $python -PathType Leaf)) { throw 'Python environment is missing.' }
    # User supplied an existing local engine. Do not write .manifest-verified: it is not an attested download.
    [IO.File]::WriteAllText($activeFile,$EngineTag,$Utf8)
    Say "Imported local engine $EngineTag; no GitHub login or engine download was used."
}
# Active engine must belong to an Ampere release; no Blackwell binaries.
$active = [IO.File]::ReadAllText($activeFile).Trim()
if ($active -notmatch '^v\d+\.\d+\.\d+-ampere\.\d+$' -or -not (Test-Path (Join-Path $Data "engines\$active\bin\basalt.exe"))) {
    throw 'Unexpected active engine marker. Check the Ampere installation.'
}


Say "Native profile prepared: $Profile"
if ($PrepareOnly) { return }
$oldProfile = $env:BASALT_NATIVE_PROFILE
$oldVisible = $env:CUDA_VISIBLE_DEVICES
try {
    $env:BASALT_NATIVE_PROFILE = $Profile
    $env:CUDA_VISIBLE_DEVICES = $null
    Start-Process -FilePath $Exe -WorkingDirectory $Root
} finally {
    $env:BASALT_NATIVE_PROFILE = $oldProfile
    $env:CUDA_VISIBLE_DEVICES = $oldVisible
}
Say 'Basalt Desktop is starting its own native local Manager. No address or pairing code is needed.'
