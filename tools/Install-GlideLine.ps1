<#
.SYNOPSIS
    Installs GlideLine (and VISE, if needed) into a GTA VI runner folder.

.DESCRIPTION
    Finds or asks for the folder that contains your runner executable (for
    example vodka.exe), installs VISE from the official release if it is not
    already present, and copies GlideLine's script and HUD font into the
    runner's scripts folder.

    Game files and saves are never touched.

.PARAMETER RunnerDir
    Folder containing the runner executable (vodka.exe, larp.exe, victory.exe,
    ...). If omitted, the installer looks for VODKA and other common runners
    and asks you to pick one if needed.

.PARAMETER ViseBundle
    Optional path to a local VISE Runner Bundle ZIP (or extracted folder).
    When omitted, the latest official Windows runner bundle is downloaded
    from github.com/letilav0/VISE/releases and verified against the release's
    SHA256SUMS.txt.

.PARAMETER ForceVise
    Reinstall or update VISE even when an existing VISE install is found.

.PARAMETER SkipVise
    Do not install or update VISE; only install GlideLine's files.

.PARAMETER KeepViseExtras
    Keep the optional extras that ship in the VISE bundle (VISE trainer menu,
    mouse/keyboard, texture and VFS plugins, locales, example scripts, tools).
    By default a fresh VISE install is trimmed to only what GlideLine needs.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\tools\Install-GlideLine.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\tools\Install-GlideLine.ps1 -RunnerDir "C:\Games\VODKA"
#>

param(
    [Parameter(Position = 0)]
    [string]$RunnerDir = '',

    [string]$ViseBundle = '',

    [switch]$ForceVise,

    [switch]$SkipVise,

    [switch]$KeepViseExtras
)

$ErrorActionPreference = 'Stop'

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {
    # Older Windows PowerShell builds already enable a usable default.
}

$script:KnownRunnerExes = @(
    'vodka.exe',
    'larp.exe',
    'victory.exe',
    'foxhound.exe',
    'darner.exe',
    'jaxe.exe',
    'minixs.exe'
)

function Write-Info([string]$Message) {
    Write-Host $Message
}

function Write-Ok([string]$Message) {
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Note([string]$Message) {
    Write-Host "[..] $Message" -ForegroundColor Cyan
}

function Write-Warn([string]$Message) {
    Write-Host "[!]  $Message" -ForegroundColor Yellow
}

function Stop-Installer([string]$Message) {
    throw $Message
}

function Get-CleanPath([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) {
        return ''
    }
    $clean = $Path.Trim().Trim('"').Trim("'")
    if ($clean -eq '') {
        return ''
    }
    try {
        return [IO.Path]::GetFullPath($clean).TrimEnd('\')
    } catch {
        return $clean.TrimEnd('\')
    }
}

function Get-RunnerInfo([string]$Folder) {
    $path = Get-CleanPath $Folder
    if ($path -eq '' -or -not (Test-Path -LiteralPath $path)) {
        return $null
    }
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        if ([IO.Path]::GetExtension($path).ToLowerInvariant() -ne '.exe') {
            return $null
        }
        $path = Split-Path -Parent $path
    }
    if (-not (Test-Path -LiteralPath $path -PathType Container)) {
        return $null
    }
    foreach ($name in $script:KnownRunnerExes) {
        $exe = Join-Path $path $name
        if (Test-Path -LiteralPath $exe -PathType Leaf) {
            return [pscustomobject]@{
                Folder   = $path
                ExePath  = $exe
                ExeName  = $name
                ExeStem  = [IO.Path]::GetFileNameWithoutExtension($name)
            }
        }
    }
    return $null
}

function Add-Candidate([System.Collections.Generic.List[string]]$List, [string]$Folder) {
    $info = Get-RunnerInfo $Folder
    if ($null -eq $info) {
        return
    }
    foreach ($existing in $List) {
        if ($existing.ToLowerInvariant() -eq $info.Folder.ToLowerInvariant()) {
            return
        }
    }
    $List.Add($info.Folder)
}

function Find-RunnerCandidates {
    $found = New-Object 'System.Collections.Generic.List[string]'

    # A folder passed explicitly or the folder the user launched us from.
    Add-Candidate $found (Get-Location).Path

    # VODKA launcher settings (normal and local/portable locations).
    $configs = @(
        (Join-Path (Join-Path $env:APPDATA 'app.skuza.vodka') 'launcher-config.json'),
        (Join-Path (Join-Path $env:LOCALAPPDATA 'VODKA') 'launcher-config.json')
    )
    foreach ($configPath in $configs) {
        if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
            continue
        }
        try {
            $config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
            $exe = $config.paths.larpExe
            if (-not [string]::IsNullOrWhiteSpace($exe) -and (Test-Path -LiteralPath $exe -PathType Leaf)) {
                Add-Candidate $found (Split-Path -Parent $exe)
            }
        } catch {
            # Ignore unreadable config files; the user can type the folder.
        }
    }

    # Default VODKA install folder.
    $defaultVodka = Join-Path $env:LOCALAPPDATA 'VODKA'
    Add-Candidate $found $defaultVodka

    return $found
}

function Resolve-RunnerInteractive([string]$Requested) {
    if (-not [string]::IsNullOrWhiteSpace($Requested)) {
        $info = Get-RunnerInfo $Requested
        if ($null -ne $info) {
            return $info
        }
        $looksLikeGame = Test-Path -LiteralPath (Join-Path (Get-CleanPath $Requested) 'game_scarlett_master.exe')
        if ($looksLikeGame) {
            Stop-Installer ("That looks like the game folder. Pick the RUNNER folder instead - the one that contains vodka.exe (or larp.exe, victory.exe, ...).")
        }
        Stop-Installer ("No runner executable found in '{0}'. Expected one of: {1}." -f $Requested, ($script:KnownRunnerExes -join ', '))
    }

    $candidates = @(Find-RunnerCandidates)
    while ($true) {
        Write-Host ''
        if ($candidates.Count -eq 1) {
            Write-Info ("Found runner folder: {0}" -f $candidates[0])
            $answer = Read-Host "Press Enter to use it, or paste a different runner folder path (empty + Ctrl+C to quit)"
            if ([string]::IsNullOrWhiteSpace($answer)) {
                return (Get-RunnerInfo $candidates[0])
            }
            $info = Get-RunnerInfo $answer
            if ($null -ne $info) {
                return $info
            }
            Write-Warn ("No runner executable found there. Expected one of: {0}." -f ($script:KnownRunnerExes -join ', '))
            continue
        }

        if ($candidates.Count -gt 1) {
            Write-Info 'Found more than one runner folder:'
            for ($i = 0; $i -lt $candidates.Count; $i++) {
                Write-Host ("  [{0}] {1}" -f ($i + 1), $candidates[$i])
            }
            $answer = Read-Host "Pick a number, or paste the full path to your runner folder (empty to cancel)"
            if ([string]::IsNullOrWhiteSpace($answer)) {
                return $null
            }
            $number = 0
            if ([int]::TryParse($answer.Trim(), [ref]$number) -and $number -ge 1 -and $number -le $candidates.Count) {
                return (Get-RunnerInfo $candidates[$number - 1])
            }
            $info = Get-RunnerInfo $answer
            if ($null -ne $info) {
                return $info
            }
            Write-Warn ("Not a number in the list and no runner executable found at that path.")
            continue
        }

        Write-Info 'No runner folder was detected automatically.'
        Write-Info ("Look for the folder that contains your runner executable ({0})." -f ($script:KnownRunnerExes -join ', '))
        Write-Info 'VODKA users can check Settings -> Launcher -> Folders in the VODKA launcher.'
        $answer = Read-Host 'Paste the full path to your runner folder (drag the folder into this window), or press Enter to cancel'
        if ([string]::IsNullOrWhiteSpace($answer)) {
            return $null
        }
        $info = Get-RunnerInfo $answer
        if ($null -ne $info) {
            return $info
        }
        $gameFolder = Join-Path (Get-CleanPath $answer) 'game_scarlett_master.exe'
        if (Test-Path -LiteralPath $gameFolder -PathType Leaf) {
            Write-Warn 'That is the game folder. Pick the runner folder that contains vodka.exe / larp.exe / victory.exe instead.'
        } else {
            Write-Warn ("No runner executable found there. Expected one of: {0}." -f ($script:KnownRunnerExes -join ', '))
        }
    }
}

function Assert-NothingRunning([object]$Runner) {
    $blocked = New-Object 'System.Collections.Generic.List[string]'
    foreach ($name in @($Runner.ExeStem, 'game_scarlett_master')) {
        if (-not $blocked.Contains($name)) {
            $blocked.Add($name)
        }
    }
    if (Test-Path -LiteralPath (Join-Path $Runner.Folder 'vodka-launcher.exe') -PathType Leaf) {
        $blocked.Add('vodka-launcher')
    }
    $running = @()
    foreach ($name in $blocked) {
        $proc = Get-Process -Name $name -ErrorAction SilentlyContinue
        if ($null -ne $proc) {
            $running += $name
        }
    }
    if ($running.Count -gt 0) {
        Stop-Installer ("Close {0} and run the installer again." -f (($running | ForEach-Object { $_ + '.exe' }) -join ', '))
    }
}

function Test-VisePresent([string]$Folder) {
    return (
        (Test-Path -LiteralPath (Join-Path $Folder 'vise_core.dll') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $Folder 'vise.ini') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path (Join-Path $Folder 'plugins') 'vise-luau.asi') -PathType Leaf)
    )
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-ViseBundleFromLocal([string]$Source, [string]$TempRoot) {
    if (-not (Test-Path -LiteralPath $Source)) {
        Stop-Installer ("VISE bundle not found: {0}" -f $Source)
    }
    if (Test-Path -LiteralPath $Source -PathType Container) {
        $dir = Get-CleanPath $Source
        $cmd = Get-ChildItem -LiteralPath $dir -Filter 'Install-VISE.cmd' -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($null -eq $cmd) {
            Stop-Installer ("No Install-VISE.cmd found in '{0}'." -f $dir)
        }
        return $cmd
    }

    $extracted = Join-Path $TempRoot 'vise-bundle-local'
    if (Test-Path -LiteralPath $extracted) {
        Remove-Item -LiteralPath $extracted -Recurse -Force
    }
    Expand-Archive -LiteralPath $Source -DestinationPath $extracted -Force
    $cmd = Get-ChildItem -LiteralPath $extracted -Filter 'Install-VISE.cmd' -Recurse -File | Select-Object -First 1
    if ($null -eq $cmd) {
        Stop-Installer ("Install-VISE.cmd was not found inside '{0}'." -f $Source)
    }
    return $cmd
}

function Get-ViseBundleFromLatestRelease([string]$TempRoot) {
    $releaseApi = 'https://api.github.com/repos/letilav0/VISE/releases/latest'
    $headers = @{ 'User-Agent' = 'GlideLine-Installer' }

    Write-Note 'Checking the latest VISE release...'
    try {
        $release = Invoke-RestMethod -Uri $releaseApi -Headers $headers
    } catch {
        Stop-Installer ("Could not check the latest VISE release ({0}). Install VISE manually from https://github.com/letilav0/VISE/releases and run this installer again with -SkipVise, or pass -ViseBundle <path-to-VISE-Runner-Bundle.zip>." -f $_.Exception.Message)
    }

    $zipAsset = $null
    $sumsAsset = $null
    foreach ($asset in $release.assets) {
        if ($asset.name -match '^VISE-Runner-Bundle-.*-windows-x64\.zip$') {
            $zipAsset = $asset
        }
        if ($asset.name -eq 'SHA256SUMS.txt') {
            $sumsAsset = $asset
        }
    }
    if ($null -eq $zipAsset -or $null -eq $sumsAsset) {
        Stop-Installer ("The VISE release '{0}' does not contain the expected Windows runner bundle. Install VISE manually from https://github.com/letilav0/VISE/releases and run this installer again with -SkipVise." -f $release.tag_name)
    }

    $zipPath = Join-Path $TempRoot $zipAsset.name
    $sumsPath = Join-Path $TempRoot 'VISE-SHA256SUMS.txt'
    Write-Note ("Downloading {0} ({1})..." -f $zipAsset.name, $release.tag_name)
    try {
        Invoke-WebRequest -Uri $zipAsset.browser_download_url -OutFile $zipPath -UseBasicParsing
        Invoke-WebRequest -Uri $sumsAsset.browser_download_url -OutFile $sumsPath -UseBasicParsing
    } catch {
        Stop-Installer ("Downloading VISE failed: {0}" -f $_.Exception.Message)
    }

    $sums = Get-Content -LiteralPath $sumsPath -Raw
    $expected = $null
    foreach ($line in ($sums -split "`r?`n")) {
        $trimmed = $line.Trim()
        if ($trimmed -eq '') {
            continue
        }
        if ($trimmed -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
            if ([IO.Path]::GetFileName($Matches[2].Trim()) -eq $zipAsset.name) {
                $expected = $Matches[1].ToLowerInvariant()
                break
            }
        }
    }
    if ($null -eq $expected) {
        Stop-Installer ("No SHA-256 checksum found for {0} in VISE's SHA256SUMS.txt. Installation cancelled." -f $zipAsset.name)
    }

    $actual = Get-Sha256 $zipPath
    if ($actual -ne $expected) {
        Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
        Stop-Installer ("VISE bundle checksum did not match! Expected {0}, got {1}. Installation cancelled." -f $expected, $actual)
    }
    Write-Ok 'VISE download checksum verified.'

    $extracted = Join-Path $TempRoot 'vise-bundle'
    if (Test-Path -LiteralPath $extracted) {
        Remove-Item -LiteralPath $extracted -Recurse -Force
    }
    Expand-Archive -LiteralPath $zipPath -DestinationPath $extracted -Force
    $cmd = Get-ChildItem -LiteralPath $extracted -Filter 'Install-VISE.cmd' -Recurse -File | Select-Object -First 1
    if ($null -eq $cmd) {
        Stop-Installer 'Install-VISE.cmd was not found inside the downloaded VISE bundle.'
    }
    return $cmd
}

function Install-Vise([string]$Folder, [string]$LocalBundle, [string]$TempRoot) {
    if (-not [string]::IsNullOrWhiteSpace($LocalBundle)) {
        $installerCmd = Get-ViseBundleFromLocal $LocalBundle $TempRoot
    } else {
        $installerCmd = Get-ViseBundleFromLatestRelease $TempRoot
    }

    Write-Note 'Installing VISE into the runner folder...'
    & $installerCmd.FullName '/install' $Folder
    if ($LASTEXITCODE -ne 0) {
        Stop-Installer ("VISE installer exited with code {0}. If the runner folder is inside Program Files, try running this installer from an Administrator PowerShell window." -f $LASTEXITCODE)
    }
    if (-not (Test-VisePresent $Folder)) {
        Stop-Installer ("VISE installer finished, but {0} does not look like a VISE folder. Check the VISE output above." -f $Folder)
    }
    Write-Ok 'VISE installed.'
}

function Remove-ViseExtras([string]$Folder) {
    $extras = @(
        'plugins\vise-menu.asi',
        'plugins\vise-mnk.asi',
        'plugins\vise-textures.asi',
        'plugins\vise-vfs.asi',
        'plugins\vise-console.asi',
        'plugins\locales',
        'plugins\.disabled',
        'scripts\examples',
        'scripts\lib',
        'scripts\.disabled',
        'tools'
    )
    $removed = 0
    foreach ($rel in $extras) {
        $target = Join-Path $Folder $rel
        if (Test-Path -LiteralPath $target) {
            Remove-Item -LiteralPath $target -Recurse -Force
            $removed++
        }
    }
    if ($removed -gt 0) {
        Write-Ok ("Trimmed VISE to the minimum: removed {0} optional extras (trainer, M&K, textures, VFS, examples and tools)." -f $removed)
    }
    foreach ($required in @('vise_core.dll', 'xinput1_4.dll', 'vise.ini', 'plugins\vise-luau.asi', 'profiles\1.0.2.1.json', 'profiles\natives.1.0.2.1.json')) {
        if (-not (Test-Path -LiteralPath (Join-Path $Folder $required) -PathType Leaf)) {
            Stop-Installer ("VISE install is incomplete: {0} is missing." -f $required)
        }
    }
}

function Copy-FileWithBackup([string]$Source, [string]$Destination, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
        return $false
    }
    $targetDir = Split-Path -Parent $Destination
    if (-not (Test-Path -LiteralPath $targetDir)) {
        New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
    }
    if (Test-Path -LiteralPath $Destination -PathType Leaf) {
        if ((Get-Sha256 $Source) -eq (Get-Sha256 $Destination)) {
            Write-Info ("{0} is already up to date: {1}" -f $Label, $Destination)
            return $true
        }
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $backup = '{0}.bak-{1}' -f $Destination, $stamp
        Copy-Item -LiteralPath $Destination -Destination $backup -Force
        Write-Warn ("Existing {0} backed up to: {1}" -f $Label, $backup)
    }
    Copy-Item -LiteralPath $Source -Destination $Destination -Force
    Write-Ok ("Installed {0}: {1}" -f $Label, $Destination)
    return $true
}

function Get-ScriptVersion([string]$ScriptPath) {
    try {
        $text = Get-Content -LiteralPath $ScriptPath -Raw
        $match = [regex]::Match($text, '(?m)^\s*local\s+VERSION\s*=\s*"([^"]+)"')
        if ($match.Success) {
            return $match.Groups[1].Value
        }
    } catch {
        # Version is only used for the closing summary.
    }
    return 'unknown'
}

function Test-OverlayEnabled([string]$IniPath) {
    if (-not (Test-Path -LiteralPath $IniPath -PathType Leaf)) {
        return $false
    }
    $text = Get-Content -LiteralPath $IniPath -Raw
    return [regex]::IsMatch($text, '(?im)^\s*enable_overlay\s*=\s*true\s*(?:[;#].*)?$')
}

function Main {
    Write-Host ''
    Write-Host 'GlideLine installer' -ForegroundColor White
    Write-Host '==================' -ForegroundColor White
    Write-Host ''

    $repoRoot = Split-Path -Parent $PSScriptRoot
    $sourceScript = Join-Path (Join-Path $repoRoot 'scripts') 'glideline.luau'
    $sourceFontDir = Join-Path (Join-Path $repoRoot 'scripts') 'fonts'
    if (-not (Test-Path -LiteralPath $sourceScript -PathType Leaf)) {
        Stop-Installer ("Could not find GlideLine's script at '{0}'. Run this installer from an extracted repository or release ZIP." -f $sourceScript)
    }

    $runner = Resolve-RunnerInteractive $RunnerDir
    if ($null -eq $runner) {
        Write-Info 'Install cancelled.'
        exit 2
    }
    Write-Ok ("Runner folder: {0}" -f $runner.Folder)
    Assert-NothingRunning $runner

    $viseReady = Test-VisePresent $runner.Folder
    if ($SkipVise) {
        if ($viseReady) {
            Write-Info 'VISE is already installed; skipping VISE check as requested.'
        } else {
            Write-Warn 'VISE was not detected and -SkipVise was set. GlideLine will be copied, but VISE is required for it to load.'
        }
    } elseif ($viseReady -and -not $ForceVise) {
        Write-Ok 'VISE is already installed; keeping the current version.'
    } else {
        $tempRoot = Join-Path ([IO.Path]::GetTempPath()) 'glideline-install'
        if (-not (Test-Path -LiteralPath $tempRoot)) {
            New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null
        }
        Install-Vise $runner.Folder $ViseBundle $tempRoot
        if (-not $KeepViseExtras) {
            Remove-ViseExtras $runner.Folder
        }
    }

    $scriptsDir = Join-Path $runner.Folder 'scripts'
    $destScript = Join-Path $scriptsDir 'glideline.luau'
    Copy-FileWithBackup $sourceScript $destScript 'GlideLine script' | Out-Null

    $fontDir = Join-Path $scriptsDir 'fonts'
    $fontSource = Join-Path $sourceFontDir 'Rajdhani-SemiBold.ttf'
    if (Test-Path -LiteralPath $fontSource -PathType Leaf) {
        Copy-FileWithBackup $fontSource (Join-Path $fontDir 'Rajdhani-SemiBold.ttf') 'Rajdhani font' | Out-Null
    } else {
        Write-Warn 'Font file not found next to the installer; GlideLine will use the fallback HUD font.'
    }
    $oflSource = Join-Path $sourceFontDir 'OFL.txt'
    if (Test-Path -LiteralPath $oflSource -PathType Leaf) {
        Copy-FileWithBackup $oflSource (Join-Path $fontDir 'OFL.txt') 'font licence' | Out-Null
    }

    $version = Get-ScriptVersion $destScript
    $iniPath = Join-Path $runner.Folder 'vise.ini'
    if ((Test-Path -LiteralPath $iniPath -PathType Leaf) -and -not (Test-OverlayEnabled $iniPath)) {
        Write-Warn ("GlideLine's HUD and tuning window need 'enable_overlay = true' under [vise] in {0}. The glide will still work without it." -f $iniPath)
    }

    Write-Host ''
    Write-Host ("Done. GlideLine v{0} is installed." -f $version) -ForegroundColor Green
    Write-Host ''
    Write-Host ("  Runner:  {0}" -f $runner.Folder)
    Write-Host ("  Script:  {0}" -f $destScript)
    if ($viseReady -or -not $SkipVise) {
        Write-Host ("  VISE:    {0}" -f $runner.Folder)
    }
    Write-Host ''
    Write-Host 'Next steps:'
    Write-Host '  1. Start the game normally through your runner or launcher.'
    Write-Host ('  2. In {0}, look for:' -f (Join-Path $runner.Folder 'vise.log'))
    Write-Host '       [glideline] loaded ...'
    Write-Host '       [glideline] all 10 required natives resolved'
    Write-Host '  3. On a bike, F9 toggles GlideLine and Insert opens the VISE overlay.'
    Write-Host ''
    Write-Host 'To turn GlideLine off later:'
    Write-Host '  - VODKA launcher: open Mods and use the VISE / glideline.luau switches.'
    Write-Host '  - Other runners: rename scripts\glideline.luau to glideline.luau.disabled.'
    Write-Host ''
    Write-Host 'Game files and saves were not modified.'
    Write-Host ''
}

try {
    Main
    exit 0
} catch {
    Write-Host ''
    Write-Host ("Install failed: {0}" -f $_.Exception.Message) -ForegroundColor Red
    exit 1
}
