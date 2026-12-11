@echo off
rem K0rruptt for VODKA: double-click to apply K0rruptt's settings to your VODKA folder and make the KRRPT shortcut.
rem Options work here too, e.g.  Install-K0rruptt-VODKA.cmd -Vodka "D:\Vodka" -CopySavesFrom "D:\Larp\data\7952987A"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-k0rruptt-vodka.ps1" %*
pause
