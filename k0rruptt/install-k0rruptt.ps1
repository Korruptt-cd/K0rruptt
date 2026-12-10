# K0rruptt: sets up a larp package folder (the Larp\ folder from larp's FULL zip) with K0rruptt's
# tested settings for 16 GB PCs and 8 GB cards, and makes a desktop shortcut with the K0rruptt icon.
#
#   Install-K0rruptt.cmd                                  double-click: asks for the Larp folder
#   .\install-k0rruptt.ps1 -Larp "D:\Larp"
#   .\install-k0rruptt.ps1 -Larp "D:\Larp" -Buttons playstation    PlayStation button icons always
#   .\install-k0rruptt.ps1 -Larp "D:\Larp" -StreamBudget default   the game's own texture budget
#   .\install-k0rruptt.ps1 -Larp "D:\Larp" -Resolution 1080p      output size (1080p, 1440p, 936p, 720p, 1920x1080...)
#   .\install-k0rruptt.ps1 -Larp "D:\Larp" -FrameRate 30         a 30 fps cap (default 60, as larp's own)
#   .\install-k0rruptt.ps1 -Larp "D:\Larp" -NoShortcut
#
# Your choices are kept in Larp\k0rruptt.ini: after a larp update, run it again with no options and
# it puts the same settings back (any option you give replaces the kept one).
#
# What it changes in the Larp folder (the originals are kept once as *.larp-original):
#   bin\launch.ps1  a K0rruptt block: borderless full screen, at most 8 ms of a frame for a new
#                   shader (fewer hitches while driving), and the button icons you pick.
#   options.ini     stream_budget (3000 MB by default: textures fit an 8 GB card without the
#                   flicker of 2000) and frame_rate (60 by default, as larp's package; 30 or 40 on request).
# Run it again after updating larp: the block is put back, never twice.
param(
    [string]$Larp,
    [ValidateSet('auto', 'playstation', 'xbox')][string]$Buttons = 'auto',
    [string]$StreamBudget = '3000',
    [string]$Resolution = 'default',
    [ValidateSet('30', '40', '60')][string]$FrameRate = '60',
    [switch]$NoShortcut,
    [string]$ShortcutName = 'KRRPT'
)
$ErrorActionPreference = 'Stop'

function Test-LarpFolder([string]$dir) {
    $dir -and (Test-Path -LiteralPath (Join-Path $dir 'bin\larp.exe')) -and (Test-Path -LiteralPath (Join-Path $dir 'bin\launch.ps1'))
}

# The Larp folder: as given, else D:\Larp or C:\Larp, else asked for.
if (-not $Larp) { foreach ($guess in 'D:\Larp', 'C:\Larp') { if (Test-LarpFolder $guess) { $Larp = $guess; break } } }
while (-not (Test-LarpFolder $Larp)) {
    if ($Larp) { Write-Host "No larp here (need bin\larp.exe and bin\launch.ps1): $Larp" }
    Write-Host 'Where is your Larp folder (the one with series-s.cmd)? Drag it into this window and press Enter:'
    $Larp = (Read-Host).Trim().Trim('"')
}
$Larp = (Resolve-Path -LiteralPath $Larp).Path

# The choices from last time (Larp\k0rruptt.ini), unless given now.
$kept = Join-Path $Larp 'k0rruptt.ini'
if (Test-Path -LiteralPath $kept) {
    foreach ($line in Get-Content -LiteralPath $kept) {
        if ($line -match '^\s*(\w+)\s*=\s*(.*?)\s*$' -and -not $PSBoundParameters.ContainsKey($Matches[1])) {
            switch ($Matches[1]) {
                'Buttons' { $Buttons = $Matches[2] }
                'StreamBudget' { $StreamBudget = $Matches[2] }
                'Resolution' { $Resolution = $Matches[2] }
                'FrameRate' { $FrameRate = $Matches[2] }
                'ShortcutName' { $ShortcutName = $Matches[2] }
                'NoShortcut' { $NoShortcut = [bool]::Parse($Matches[2]) }
            }
        }
    }
}
if ($Buttons -notin 'auto', 'playstation', 'xbox') { throw "Buttons is auto, playstation or xbox, not $Buttons" }
if ($Resolution -notmatch '^(default|4k|2160p|1440p|1080p|936p|720p|[1-9][0-9]{2,4}x[1-9][0-9]{2,4})$') { throw "Resolution is default, 1080p, 1440p, 936p, 720p, 4k or WxH, not $Resolution" }
if ($StreamBudget -notmatch '^(default|[1-9][0-9]{0,6})$') { throw "StreamBudget is default or a number of MB, not $StreamBudget" }
Write-Host "K0rruptt: setting up $Larp"

# Before anything: is this a whole larp (FULL zip) that knows where the game is?
$problems = @()
$nvidia = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'NVIDIA' }).Count -gt 0
if ($nvidia -and -not (Test-Path -LiteralPath (Join-Path $Larp 'bin\dlss'))) {
    $problems += "No bin\dlss folder: this Larp folder came from an UPDATE zip only. Install larp's FULL zip first (the UPDATE zip only updates a FULL install)."
}
$gameDirFile = Join-Path $Larp 'game-dir.txt'
$gameDir = if (Test-Path -LiteralPath $gameDirFile) { (Get-Content -LiteralPath $gameDirFile -TotalCount 1).Trim() } else { '' }
if (-not $gameDir -or -not (Test-Path -LiteralPath (Join-Path $gameDir 'game_scarlett_master.exe'))) {
    Write-Host '  larp does not know where the game is yet: running its configure.cmd.'
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Larp 'bin\configure.ps1')
    $gameDir = if (Test-Path -LiteralPath $gameDirFile) { (Get-Content -LiteralPath $gameDirFile -TotalCount 1).Trim() } else { '' }
    if (-not $gameDir -or -not (Test-Path -LiteralPath (Join-Path $gameDir 'game_scarlett_master.exe'))) {
        $problems += 'larp has no game folder: run configure.cmd in the Larp folder and pick the folder with game_scarlett_master.exe.'
    }
}
if ($problems) {
    Write-Host ''
    foreach ($p in $problems) { Write-Host "PROBLEM: $p" -ForegroundColor Red }
    Write-Host 'Nothing was changed. Fix the above and run Install-K0rruptt.cmd again.'
    exit 1
}
Write-Host "  game: $gameDir"

function Save-Original([string]$file) {
    $orig = "$file.larp-original"
    if (-not (Test-Path -LiteralPath $orig)) { Copy-Item -LiteralPath $file -Destination $orig }
}
function Write-Text([string]$file, [string]$text) {
    [IO.File]::WriteAllText($file, $text, (New-Object Text.UTF8Encoding $false))
}

# bin\launch.ps1: the K0rruptt block after the launcher's own switches.
$launch = Join-Path $Larp 'bin\launch.ps1'
Save-Original $launch
$text = [IO.File]::ReadAllText($launch)
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$text = [regex]::Replace($text, '(?s)# >>> K0rruptt.*?# <<< K0rruptt\r?\n', '')
$block = @(
    '# >>> K0rruptt (install-k0rruptt.ps1 writes this block; run it again to change it)'
    "`$env:LARP_DISPLAY_MODE = 'borderless'       # full screen at start (Alt+Enter switches back)"
    "`$env:LARP_PIPELINE_WAIT_MS = '8'            # a new shader holds a frame at most 8 ms"
)
if ($Buttons -ne 'auto') {
    $block += "`$env:LARP_PROMPTS = '$Buttons'"
    $block += "`$env:LARP_CONTROLS = 'pad'                # the controller layout, not keyboard keys"
}
if ($Resolution -ne 'default') { $block += "`$env:LARP_RESOLUTION = '$Resolution'" }
$block += '# <<< K0rruptt'
$blockText = ($block -join $nl) + $nl
$anchor = [regex]::Match($text, "(?m)^\`$env:LARP_TRAINER = .*\r?\n")
if (-not $anchor.Success) { $anchor = [regex]::Match($text, "(?m)^(?=\`$logs = )") }
if (-not $anchor.Success) { throw "bin\launch.ps1 has changed in this larp version: tell K0rruptt (nothing was changed)" }
$at = $anchor.Index + $anchor.Length
$text = $text.Substring(0, $at) + $blockText + $text.Substring($at)
Write-Text $launch $text
Write-Host ('  bin\launch.ps1: full screen, 8 ms shader wait' + $(if ($Buttons -ne 'auto') { ", $Buttons buttons" } else { '' }) + $(if ($Resolution -ne 'default') { ", $Resolution" } else { '' }))

# options.ini: stream_budget, and a frame_rate the launcher takes.
$options = Join-Path $Larp 'options.ini'
if (-not (Test-Path -LiteralPath $options)) { Write-Text $options "frame_rate = 60$nl" }
Save-Original $options
$text = [IO.File]::ReadAllText($options)
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
if ($text -match '(?m)^[ \t]*stream_budget[ \t]*=') {
    $text = [regex]::Replace($text, '(?m)^[ \t]*stream_budget[ \t]*=[^\r\n]*', "stream_budget = $StreamBudget")
} else {
    $text = $text.TrimEnd() + "$nl${nl}stream_budget = $StreamBudget$nl"
}
if ($text -match '(?m)^[ \t]*frame_rate[ \t]*=') {
    $text = [regex]::Replace($text, '(?m)^[ \t]*frame_rate[ \t]*=[^\r\n]*', "frame_rate = $FrameRate")
} else {
    $text = $text.TrimEnd() + "${nl}frame_rate = $FrameRate$nl"
}
Write-Text $options $text
Write-Host "  options.ini: stream budget $StreamBudget, frame rate $FrameRate"

# The icon and a double-click starter beside series-s.cmd.
$icon = Join-Path $Larp 'k0rruptt.ico'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'k0rruptt.ico') -Destination $icon -Force
Write-Text (Join-Path $Larp 'Play-K0rruptt.cmd') "@echo off`r`nrem K0rruptt: larp as a Series S (the setting for 6-12 GB cards).`r`ncall `"%~dp0series-s.cmd`" %*`r`n"
Write-Host '  Play-K0rruptt.cmd'

if (-not $NoShortcut) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $link = Join-Path $desktop "$ShortcutName.lnk"
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
    $lnk.TargetPath = Join-Path $Larp 'Play-K0rruptt.cmd'
    $lnk.WorkingDirectory = $Larp
    $lnk.IconLocation = "$icon,0"
    $lnk.Description = 'Play with K0rruptt (larp)'
    $lnk.Save()
    Write-Host "  shortcut: $link"
}

Write-Text $kept ("# K0rruptt's choices for this folder (install-k0rruptt.ps1 reads them when run again)$nl" +
    "Buttons = $Buttons${nl}StreamBudget = $StreamBudget${nl}Resolution = $Resolution${nl}FrameRate = $FrameRate${nl}ShortcutName = $ShortcutName${nl}NoShortcut = $([bool]$NoShortcut)$nl")
Write-Host ''
Write-Host 'Done. On an NVIDIA card, run this ONCE in PowerShell as administrator (8 GB cards need it):'
Write-Host "  & `"$(Join-Path $Larp 'bin\larp.exe')`" nv-profile --mb 1024"
Write-Host 'Then play with the shortcut or Play-K0rruptt.cmd. Undo: copy the *.larp-original files back.'
