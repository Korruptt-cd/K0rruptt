@echo off
rem K0rruptt: double-click to set up your Larp folder and the KRRPT desktop shortcut.
rem Options work here too, e.g.  Install-K0rruptt.cmd -Larp "D:\Larp" -Buttons playstation
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-k0rruptt.ps1" %*
pause
