# setup-framewarp.ps1 — installs (or removes) NVIDIA Reflex 2 Frame Warp for the GTA
# build running through the VODKA layer (AmericasLauncher).
#
#   powershell -ExecutionPolicy Bypass -File setup-framewarp.ps1            # install
#   powershell -ExecutionPolicy Bypass -File setup-framewarp.ps1 -Uninstall # remove
# One-click wrappers for double-click use: install.bat / uninstall.bat.
#
# What it does:
#  1. copies the verified nvngx_latewarp.dll (runtime 310.7.0) into the VODKA dlss folder
#  2. sets the user environment variable LARP_FRAME_WARP_WITH_FG=1 (needed while MFG is on)
#  3. sets frame_warp = on in the title's settings.ini
# Restart AmericasLauncher afterwards so it picks up the new environment variable.

param(
    [string]$VodkaRoot   = "$env:LOCALAPPDATA\AmericasLauncher\sources\vodka",
    [string]$SettingsIni = "$env:LOCALAPPDATA\larp\data\7952987A\settings.ini",
    [switch]$ApplyPatch,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
$ExpectedSha = '4CD075C1602458F731480DB39C8C84965FB15C36E77C5ECC3304A6C199A893D2'
$dllTarget = Join-Path $VodkaRoot 'target\release\dlss\nvngx_latewarp.dll'

function Set-FrameWarpSetting([string]$Value) {
    if (-not (Test-Path $SettingsIni)) {
        # Never launched on this machine: start the file with just the picture
        # section; the layer fills every other key with its default at launch.
        New-Item -ItemType Directory -Force -Path (Split-Path $SettingsIni) | Out-Null
        [System.IO.File]::WriteAllText($SettingsIni, "[picture]`r`n")
        Write-Host "settings.ini did not exist - created it with an empty [picture] section"
    }
    $text = [System.IO.File]::ReadAllText($SettingsIni)
    if ($text -match '(?m)^frame_warp\s*=.*$') {
        $text = [regex]::Replace($text, '(?m)^frame_warp\s*=.*$', "frame_warp = $Value")
    } else {
        $block = "`r`n; Reflex 2 Frame Warp (Experimental). NVIDIA Reflex 2 Frame Warp (requires nvngx_latewarp.dll in dlss/ or streamline/).`r`n; Values: off, on. Takes effect at once. With frame generation on, LARP_FRAME_WARP_WITH_FG=1 makes generated frames warped too.`r`nframe_warp = $Value`r`n"
        if ($text -match '(?m)^reflex\s*=.*\r?\n') {
            $text = [regex]::Replace($text, '(?m)^(reflex\s*=.*\r?\n)', { param($m) $m.Value + $block }, 1)
        } else {
            $text = $text.TrimEnd() + "`r`n" + $block
        }
    }
    [System.IO.File]::WriteAllText($SettingsIni, $text)
    Write-Host "settings.ini: frame_warp = $Value"
}

if ($Uninstall) {
    Set-FrameWarpSetting 'off'
    if (Test-Path $dllTarget) { Remove-Item $dllTarget; Write-Host "removed $dllTarget" }
    [Environment]::SetEnvironmentVariable('LARP_FRAME_WARP_WITH_FG', $null, 'User')
    Write-Host 'removed LARP_FRAME_WARP_WITH_FG'
    Write-Host 'Done. Frame Warp is off.'
    return
}

# 1. runtime DLL
$local = Join-Path $PSScriptRoot 'runtime\nvngx_latewarp.dll'
if (-not (Test-Path $local)) {
    Write-Host 'runtime\nvngx_latewarp.dll is missing. This repo bundles it (NVIDIA proprietary file);'
    Write-Host 'if your copy lacks it, get nvngx_latewarp.dll (runtime 310.7.0) from a THE FINALS copy:'
    Write-Host '  https://github.com/zeozeozeo/nvngx-latewarp-dll/releases  (The Finals v1)'
    Write-Host 'or with DepotDownloader from your own Steam library (THE FINALS is free).'
    Write-Host "Expected SHA-256: $ExpectedSha"
    Write-Host "Then place it at $local and run this script again."
    return
}
$sha = (Get-FileHash $local -Algorithm SHA256).Hash
if ($sha -ne $ExpectedSha) {
    Write-Warning "SHA-256 mismatch! Got $sha`nExpected $ExpectedSha (runtime 310.7.0). Aborting - do not install an unverified DLL."
    return
}
New-Item -ItemType Directory -Force -Path (Split-Path $dllTarget) | Out-Null
Copy-Item $local $dllTarget -Force
Write-Host "installed $dllTarget (SHA-256 verified, runtime 310.7.0)"

# 2. environment variable (FG/MFG compatibility)
[Environment]::SetEnvironmentVariable('LARP_FRAME_WARP_WITH_FG', '1', 'User')
Write-Host 'user environment: LARP_FRAME_WARP_WITH_FG=1'

# 3. settings
Set-FrameWarpSetting 'on'

# 4. optional VODKA v0.7.3 source patch (Reflex 2 v5 + F10 menu toggle)
if ($ApplyPatch) {
    $patch = Join-Path $PSScriptRoot 'patches\vodka-v0.7.3-reflex2-v5.patch'
    if (-not (Test-Path $patch)) {
        Write-Warning "Patch not found: $patch"
    } elseif (-not (Test-Path $VodkaRoot)) {
        Write-Warning "VODKA source folder not found: $VodkaRoot"
    } else {
        git -C $VodkaRoot apply --check --reverse $patch 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "source patch already applied in $VodkaRoot"
        } else {
            git -C $VodkaRoot apply --check $patch
            if ($LASTEXITCODE -ne 0) {
                throw "Patch did not apply cleanly to $VodkaRoot (check VODKA version)"
            }
            git -C $VodkaRoot apply $patch
            Write-Host "applied patches\vodka-v0.7.3-reflex2-v5.patch to $VodkaRoot (rebuild with: cargo build --release --locked -p larp)"
        }
    }
}

Write-Host ''
Write-Warning 'Screen will ghost while calibrating during the first few seconds of camera movement.'
Write-Host 'Done. Restart AmericasLauncher (once, for the environment variable), then launch GTA.'
Write-Host 'In game: move the camera for a few seconds until calibration completes; F9 (expanded) and F10 show the'
Write-Host 'Frame Warp status; AmericasLauncher\logs\game.log shows the telemetry lines.'