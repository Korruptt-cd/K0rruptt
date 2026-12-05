# K0rruptt launcher: Darner's scripts\build-darner.ps1 with K0rruptt's tested
# settings for 16 GB PCs and 8 GB cards (RTX 4060 Laptop, 16 GB RAM).
#
#   .\play-k0rruptt.ps1 -Exe "D:\MyDump\game_scarlett_master.exe"
#   .\play-k0rruptt.ps1 -Exe ... -DualSense            DualSense buttons
#   .\play-k0rruptt.ps1 -Exe ... -SeriesX              Series X profile (heavier)
#   .\play-k0rruptt.ps1 -Exe ... -Dlss quality         another DLSS mode
#   .\play-k0rruptt.ps1 -Exe ... -Preload              build every shader first
#   .\play-k0rruptt.ps1 -Exe ... -Build release        optimised build: more fps, 10-15 minutes to build once
#   .\play-k0rruptt.ps1 -Exe ... -More @{ DARNER_SHARPEN = '0.5' }   change or add a switch
#
# Run it from a normal PowerShell window in this folder (not as administrator).
param(
    [Parameter(Mandatory)][string]$Exe,
    [ValidateSet('off', 'dlaa', 'quality', 'balanced', 'performance', 'ultraperformance')][string]$Dlss = 'performance',
    [switch]$SeriesX,
    [switch]$DualSense,
    [switch]$Preload,
    [ValidateSet('fast', 'release', 'fullrelease', 'diag')][string]$Build = 'fast',
    [object[]]$More = @()
)

$settings = [ordered]@{
    # K0rruptt memory fix (16 GB)
    DARNER_LIST_LAZY          = '1'
    DARNER_LIST_POOL_MOST     = '192'
    DARNER_NO_MIRROR          = '1'
    # Picture
    DARNER_MENU_S_RES         = '540'
    DARNER_DLSS_PRESET        = 'k'
    DARNER_TEXTURE_QUALITY    = ''
    DARNER_TEXTURE_STAGE_MB   = '256'
    DARNER_SHARPEN            = '0.3'
    DARNER_SHARPENER          = 'cas'
    DARNER_FULLSCREEN         = '1'
    DARNER_PANEL              = '1'
    # Light without ray tracing
    DARNER_AMBIENT            = '1.3'
    DARNER_AMBIENT_HOLD       = '0.6'
    DARNER_SHADOW_LIFT        = '0.09'
    DARNER_PROBE_NEUTRAL      = '0.3'
    DARNER_EXPOSURE           = '0.3'
    # Speed: keep the relay on (off, fps falls to about 5)
    DARNER_RELAY              = '2'
    DARNER_THIN_THREADS       = '4'
    DARNER_MENU_FRAMEGEN      = '0'
    DARNER_LEAVE_OUT          = '02384a60fda6f2d0,731a39171b568298'
}
if ($DualSense) { $settings.DARNER_CONTROLS = 'dualsense' }

$launcher = Join-Path $PSScriptRoot 'scripts\build-darner.ps1'
$params = @{ Exe = $Exe; Dlss = $Dlss; Build = $Build; NoMenu = $true; More = @($settings) + $More }
if (-not $SeriesX) { $params.SeriesS = $true }
if ($Preload) { $params.Preload = $true }

Write-Host 'K0rruptt: starting (the first start builds for a few minutes)'
& $launcher @params
exit $LASTEXITCODE
