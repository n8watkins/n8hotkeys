# N8 Hotkeys Setup

Version: 1.8.0
Last updated: 2026-11-09

## Run

N8 Tray starts N8 Hotkeys by itself (autostart is on by default).
To run the worker without the tray:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1" -NoTray
```

or `start-n8hotkeys.bat`, which runs the same command.

## Dependency

Ctrl+Alt+O needs the `AudioDeviceCmdlets` module.
N8 Hotkeys never installs it; install it once yourself:

```powershell
Install-Module AudioDeviceCmdlets -Scope CurrentUser
```

## Main Files

- Script: `C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1`
- Bindings, audio devices, log and status code: `C:\Users\natha\scripts\n8tray\n8hotkeys\lib\N8Hotkeys.Core.ps1`
- Full README: `C:\Users\natha\scripts\n8tray\n8hotkeys\README.md`
- Log: `C:\Users\natha\scripts\n8tray\n8hotkeys\logs\n8hotkeys.log`
- Status file: `C:\Users\natha\scripts\n8tray\n8hotkeys\logs\status.json`
- Module manifest: `C:\Users\natha\scripts\n8tray\n8hotkeys\modular.json`
- Module icon: `C:\Users\natha\scripts\n8tray\n8hotkeys\config\n8hotkeys.ico`
- Launcher: `C:\Users\natha\scripts\n8tray\n8hotkeys\start-n8hotkeys.bat`

There is no settings file; the bindings and audio device names are in `lib\N8Hotkeys.Core.ps1`.
A change there takes effect when the worker restarts (N8 Tray: N8 Hotkeys, Restart).

## Recording Markers

N8 Hotkeys does not register `Ctrl+Alt+M` or `Ctrl+Alt+,`; the recording markers belonged to the retired N8 Clips.
