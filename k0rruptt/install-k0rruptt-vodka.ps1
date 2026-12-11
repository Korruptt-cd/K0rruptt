# K0rruptt for VODKA: applies K0rruptt's tested settings for 16 GB PCs and 8 GB NVIDIA cards to a VODKA
# folder (vodka.exe + vodka-launcher.exe from vodka-win64.zip), copies your saves over if you ask, and
# makes the KRRPT desktop shortcut with the K0rruptt icon.
#
#   Install-K0rruptt-VODKA.cmd                               double-click: asks for the VODKA folder
#   .\install-k0rruptt-vodka.ps1 -Vodka "D:\Vodka"
#   .\install-k0rruptt-vodka.ps1 -Vodka "D:\Vodka" -CopySavesFrom "D:\Larp\data\7952987A"
#   .\install-k0rruptt-vodka.ps1 -Vodka "D:\Vodka" -FrameGen off -UpscalerMode balanced -Sharpening 0.4
#   .\install-k0rruptt-vodka.ps1 -Vodka "D:\Vodka" -Buttons playstation     PlayStation button prompts
#
# First open vodka-launcher.exe once: finish its PC Setup, point it at your game, install the runtimes,
# then close it. This script only changes settings the launcher already shows, so you can change any of
# them there later:
#   launcher   Series S, stream budget 3000 MB (fits an 8 GB card without the flicker of 2000),
#              resolution if you give one
#   game       DLSS (Performance) with sharpening 0.3, DLSS frame generation 2x with Reflex, 60 fps cap,
#              motion blur off and depth of field off (sharper picture)
# The originals are kept once as *.k0rruptt-original. Your choices are kept in k0rruptt-vodka.ini beside
# vodka.exe: run it again with no options after a VODKA update and it puts the same settings back.
param(
    [string]$Vodka,
    [string]$Resolution,
    [string]$StreamBudget,
    [string]$UpscalerMode,
    [string]$Sharpening,
    [string]$FrameGen,
    [string]$Buttons,
    [string]$CopySavesFrom,
    [switch]$NoShortcut,
    [string]$ShortcutName
)
$ErrorActionPreference = 'Stop'

function Test-VodkaFolder([string]$dir) {
    $dir -and (Test-Path -LiteralPath (Join-Path $dir 'vodka.exe')) -and (Test-Path -LiteralPath (Join-Path $dir 'vodka-launcher.exe'))
}
function Write-Text([string]$file, [string]$text) {
    [IO.File]::WriteAllText($file, $text, (New-Object Text.UTF8Encoding $false))
}
function Save-Original([string]$file) {
    $orig = "$file.k0rruptt-original"
    if ((Test-Path -LiteralPath $file) -and -not (Test-Path -LiteralPath $orig)) { Copy-Item -LiteralPath $file -Destination $orig }
}

# The VODKA folder: as given, else D:\Vodka or C:\Vodka, else asked for.
if (-not $Vodka) { foreach ($guess in 'D:\Vodka', 'C:\Vodka') { if (Test-VodkaFolder $guess) { $Vodka = $guess; break } } }
while (-not (Test-VodkaFolder $Vodka)) {
    if ($Vodka) { Write-Host "No VODKA here (need vodka.exe and vodka-launcher.exe): $Vodka" }
    Write-Host 'Where is your VODKA folder (the one with vodka-launcher.exe)? Drag it into this window and press Enter:'
    $Vodka = (Read-Host).Trim().Trim('"')
}
$Vodka = (Resolve-Path -LiteralPath $Vodka).Path

# Choices: given now, else kept from last time, else K0rruptt's defaults.
$kept = Join-Path $Vodka 'k0rruptt-vodka.ini'
$choice = [ordered]@{ Resolution = 'default'; StreamBudget = '3000'; UpscalerMode = 'performance'; Sharpening = '0.3'; FrameGen = '2x'; Buttons = 'auto'; ShortcutName = 'KRRPT'; NoShortcut = 'False' }
if (Test-Path -LiteralPath $kept) {
    foreach ($line in Get-Content -LiteralPath $kept) {
        if ($line -match '^\s*(\w+)\s*=\s*(.*?)\s*$' -and $choice.Contains($Matches[1])) { $choice[$Matches[1]] = $Matches[2] }
    }
}
foreach ($name in 'Resolution', 'StreamBudget', 'UpscalerMode', 'Sharpening', 'FrameGen', 'Buttons', 'ShortcutName') {
    if ($PSBoundParameters.ContainsKey($name)) { $choice[$name] = (Get-Variable $name -ValueOnly) }
}
if ($PSBoundParameters.ContainsKey('NoShortcut')) { $choice.NoShortcut = [string][bool]$NoShortcut }
if ($choice.Resolution -notmatch '^(default|[1-9][0-9]{2,4}x[1-9][0-9]{2,4})$') { throw "Resolution is default or WxH (like 1920x1080), not $($choice.Resolution)" }
if ($choice.StreamBudget -notmatch '^(default|[1-9][0-9]{0,6})$') { throw "StreamBudget is default or a number of MB, not $($choice.StreamBudget)" }
if ($choice.UpscalerMode -notin 'native', 'ultra quality', 'quality', 'balanced', 'performance', 'ultra performance') { throw "UpscalerMode is quality, balanced, performance... not $($choice.UpscalerMode)" }
if ($choice.Sharpening -notin 'off', '0.1', '0.2', '0.3', '0.4', '0.5', '0.6', '0.7', '0.8', '0.9', '1') { throw "Sharpening is off or 0.1 .. 1, not $($choice.Sharpening)" }
if ($choice.Buttons -notin 'auto', 'keys', 'xbox', 'playstation') { throw "Buttons is auto, keys, xbox or playstation, not $($choice.Buttons)" }
if ($choice.FrameGen -notin 'off', '2x', '3x', '4x') { throw "FrameGen is off, 2x, 3x or 4x, not $($choice.FrameGen)" }
Write-Host "K0rruptt: setting up VODKA in $Vodka"

# Checks before anything changes.
if (Get-Process -Name 'vodka-launcher', 'vodka' -ErrorAction SilentlyContinue) {
    Write-Host 'PROBLEM: close vodka-launcher (and the game) first: the launcher saves its settings over ours.' -ForegroundColor Red
    exit 1
}
if (-not @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'NVIDIA' }).Count) {
    Write-Host 'Note: no NVIDIA card found. VODKA is made for NVIDIA RTX cards only; on AMD use the larp version of K0rruptt.' -ForegroundColor Yellow
}
$configFile = Join-Path $Vodka 'launcher-config.json'
if (-not (Test-Path -LiteralPath $configFile)) { $configFile = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json' }
if (-not (Test-Path -LiteralPath $configFile)) {
    Write-Host 'PROBLEM: VODKA has not been set up yet. Open vodka-launcher.exe once: do its PC Setup, point it at your game folder, install the runtimes, close it, then run this again.' -ForegroundColor Red
    exit 1
}

# The launcher's own settings (launcher-config.json).
$config = Get-Content -LiteralPath $configFile -Raw | ConvertFrom-Json
if (-not $config.launch) { $config | Add-Member -NotePropertyName launch -NotePropertyValue ([pscustomobject]@{}) }
function Set-Field($object, [string]$name, $value) {
    if ($object.PSObject.Properties[$name]) { $object.$name = $value } else { $object | Add-Member -NotePropertyName $name -NotePropertyValue $value }
}
Set-Field $config.launch 'console' 'series-s'
Set-Field $config.launch 'streamBudget' $(if ($choice.StreamBudget -eq 'default') { $null } else { [int64]$choice.StreamBudget })
Set-Field $config.launch 'resolution' $choice.Resolution
Save-Original $configFile
Write-Text $configFile ($config | ConvertTo-Json -Depth 20)
Write-Host "  launcher: Series S, stream budget $($choice.StreamBudget), resolution $($choice.Resolution)"

# The game's settings (settings.ini in the data folder).
$gameDir = "$($config.paths.gameDir)"
if (-not $gameDir -or -not (Test-Path -LiteralPath (Join-Path $gameDir 'game_scarlett_master.exe'))) {
    Write-Host '  Note: the launcher has no game folder yet. Set it in vodka-launcher.exe before you play.' -ForegroundColor Yellow
}
$dataDir = "$($config.paths.dataDir)"
if (-not $dataDir) { $dataDir = Join-Path $env:LOCALAPPDATA 'larp\data' }
$titleDir = Join-Path $dataDir '7952987A'

if ($CopySavesFrom) {
    $from = $CopySavesFrom.Trim().Trim('"')
    if (-not (Test-Path -LiteralPath (Join-Path $from 'saves'))) { throw "No saves folder in $from (give the folder that holds saves and storage, like D:\Larp\data\7952987A)" }
    if (Test-Path -LiteralPath (Join-Path $titleDir 'saves')) {
        $backup = "$titleDir-before-k0rruptt-$(Get-Date -Format yyyyMMdd-HHmmss)"
        Copy-Item -LiteralPath $titleDir -Destination $backup -Recurse
        Remove-Item -LiteralPath (Join-Path $titleDir 'saves'), (Join-Path $titleDir 'storage') -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "  VODKA's own saves backed up to $backup"
    }
    New-Item -ItemType Directory -Path $titleDir -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $from 'saves') -Destination (Join-Path $titleDir 'saves') -Recurse -Force
    if (Test-Path -LiteralPath (Join-Path $from 'storage')) { Copy-Item -LiteralPath (Join-Path $from 'storage') -Destination (Join-Path $titleDir 'storage') -Recurse -Force }
    Write-Host "  saves copied from $from"
}

New-Item -ItemType Directory -Path $titleDir -Force | Out-Null
$ini = Join-Path $titleDir 'settings.ini'
Save-Original $ini
$text = if (Test-Path -LiteralPath $ini) { [IO.File]::ReadAllText($ini) } else { '' }
$bom = $text.Length -gt 0 -and $text[0] -eq [char]0xFEFF   # (StartsWith says yes on an empty string in PowerShell 5.1)
if ($bom) { $text = $text.Substring(1) }
$nl = if ($text.Contains("`r`n") -or -not $text) { "`r`n" } else { "`n" }
$want = [ordered]@{
    upscaler            = 'dlss'
    upscaler_mode       = $choice.UpscalerMode
    upscaler_sharpening = $choice.Sharpening
    frame_generation    = $choice.FrameGen
    frame_generator     = 'dlss'
    reflex              = 'on'
    frame_rate          = '60'
    motion_blur         = 'off'
    depth_of_field      = 'off'
}
foreach ($key in $want.Keys) {
    $line = "$key = $($want[$key])"
    $pattern = "(?m)^[ \t]*$([regex]::Escape($key))[ \t]*=[^\r\n]*"
    if ([regex]::IsMatch($text, $pattern)) {
        $text = [regex]::Replace($text, $pattern, $line)
    } else {
        $text = $text.TrimEnd() + $nl + $line + $nl
    }
}
Write-Text $ini $(if ($bom) { [char]0xFEFF + $text } else { $text })
Write-Host "  game: DLSS $($choice.UpscalerMode), sharpening $($choice.Sharpening), frame gen $($choice.FrameGen), 60 fps cap, motion blur and depth of field off"

# Button prompts (bindings.ini: the launcher's own file for this, beside the game unless it was moved).
if ($choice.Buttons -ne 'auto') {
    $bindings = "$($config.paths.bindings)"
    if (-not $bindings) { $bindings = if ($gameDir) { Join-Path $gameDir 'bindings.ini' } else { Join-Path (Split-Path $configFile) 'bindings.ini' } }
    Save-Original $bindings
    $btext = if (Test-Path -LiteralPath $bindings) { [IO.File]::ReadAllText($bindings) } else { '' }
    $bnl = if ($btext.Contains("`r`n") -or -not $btext) { "`r`n" } else { "`n" }
    if ([regex]::IsMatch($btext, '(?mi)^[ \t]*Prompts[ \t]*=')) {
        $btext = [regex]::Replace($btext, '(?mi)^[ \t]*Prompts[ \t]*=[^\r\n]*', "Prompts = $($choice.Buttons)")
    } else {
        $btext = $btext.TrimEnd() + $(if ($btext) { $bnl } else { '' }) + "Prompts = $($choice.Buttons)$bnl"
    }
    Write-Text $bindings $btext
    Write-Host "  button prompts: $($choice.Buttons) ($bindings)"
}

# The icon and the KRRPT shortcut to the launcher.
$icon = Join-Path $Vodka 'k0rruptt.ico'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'k0rruptt.ico') -Destination $icon -Force
if ($choice.NoShortcut -ne 'True') {
    $link = Join-Path ([Environment]::GetFolderPath('Desktop')) "$($choice.ShortcutName).lnk"
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
    $lnk.TargetPath = Join-Path $Vodka 'vodka-launcher.exe'
    $lnk.WorkingDirectory = $Vodka
    $lnk.IconLocation = "$icon,0"
    $lnk.Description = 'Play with K0rruptt (VODKA)'
    $lnk.Save()
    Write-Host "  shortcut: $link"
}

$keptText = "# K0rruptt's choices for this VODKA folder (install-k0rruptt-vodka.ps1 reads them when run again)$nl"
foreach ($name in $choice.Keys) { $keptText += "$name = $($choice[$name])$nl" }
Write-Text $kept $keptText

Write-Host ''
Write-Host 'Done. Open VODKA with the shortcut and press Play. Every setting above can be changed in the launcher.'
Write-Host 'Undo: copy the *.k0rruptt-original files back.'
