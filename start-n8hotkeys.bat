@echo off
set "SCRIPT=%~dp0n8hotkeys.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$script=$env:SCRIPT; $escaped=[regex]::Escape($script); $running=Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'powershell*' -and $_.ProcessId -ne $PID -and $_.CommandLine -match $escaped -and $_.CommandLine -match '-NoTray' }; if ($running) { exit 0 }; Start-Process powershell -WindowStyle Hidden -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',$script,'-NoTray')"
