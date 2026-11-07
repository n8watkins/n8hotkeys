# N8 Hotkeys Setup

Version: 1.7.0
Last updated: 2026-05-26 12:33:32 -07:00

## Run

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1"
```

Worker-only mode:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1" -NoTray
```

Use worker-only mode when another local tray/control-plane process is managing Hotkeys.

## Main Files

- Script: `C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1`
- Settings: `C:\Users\natha\scripts\n8tray\n8hotkeys\config\settings.json`
- Full README: `C:\Users\natha\scripts\n8tray\n8hotkeys\README.md`
- Log: `C:\Users\natha\scripts\n8tray\n8hotkeys\logs\n8hotkeys.log`
- Module manifest: `C:\Users\natha\scripts\n8tray\n8hotkeys\modular.json`
- Tray icon: `C:\Users\natha\scripts\n8tray\n8hotkeys\config\n8hotkeys.ico`
- Custom menu icons: `C:\Users\natha\scripts\n8tray\n8hotkeys\config\icons\menu`
- Raw icon assets: `C:\Users\natha\scripts\n8tray\n8hotkeys\config\icons\raw`
- Launcher: `C:\Users\natha\scripts\n8tray\n8hotkeys\start-n8hotkeys.bat`

`start-n8hotkeys.bat` now starts the no-tray hotkeys worker only.
`modular.json` is the Hotkeys module contract for an external tray/control-plane. It points to this script, its worker launch args, settings file, log file, and process monitor hints.

Hotkeys reloads `config\settings.json` for compatibility. Tray UI settings and local autostart policy belong to the tray/control-plane project, not this Hotkeys project.

## Recording Markers

Recording marker hotkeys now belong to N8 Clips:

```text
C:\Users\natha\scripts\n8tray\n8clips
```

N8 Hotkeys no longer registers `Ctrl+Alt+M` or `Ctrl+Alt+,`.

Saving `config\settings.json` reloads settings automatically.
Replacing `config\n8hotkeys.ico` needs the Hotkeys listener to restart.
