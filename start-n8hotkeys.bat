@echo off
REM Launch N8 Hotkeys worker as a hidden PowerShell script (no exe, no build).
REM The worker's own single-instance mutex prevents duplicates.
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell -WindowStyle Hidden -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File','%~dp0n8hotkeys.ps1','-NoTray')"
