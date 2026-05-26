# N8 Hotkeys Setup

Version: 1.5.3
Last updated: 2026-05-26 00:18:00 -07:00

## Run

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1"
```

Worker-only mode:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1" -NoTray
```

Use worker-only mode when another local tray/control-plane process is managing Hotkeys.

## Main Files

- Script: `C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1`
- Settings: `C:\Users\natha\scripts\n8hotkeys\config\settings.json`
- Full README: `C:\Users\natha\scripts\n8hotkeys\README.md`
- Log: `C:\Users\natha\scripts\n8hotkeys\logs\n8hotkeys.log`
- Module manifest: `C:\Users\natha\scripts\n8hotkeys\modular.json`
- Tray icon: `C:\Users\natha\scripts\n8hotkeys\config\n8hotkeys.ico`
- Custom menu icons: `C:\Users\natha\scripts\n8hotkeys\config\icons\menu`
- Raw icon assets: `C:\Users\natha\scripts\n8hotkeys\config\icons\raw`
- Audio folder: `C:\Users\natha\scripts\n8hotkeys\config\audio`
- Launcher: `C:\Users\natha\scripts\n8hotkeys\start-n8hotkeys.bat`

`start-n8hotkeys.bat` now starts the no-tray hotkeys worker only.
`modular.json` is the Hotkeys module contract for an external tray/control-plane. It points to this script, its worker launch args, settings file, log file, and process monitor hints.

Hotkeys behavior settings live in `config\settings.json`. Tray UI settings and local autostart policy belong to the tray/control-plane project, not this Hotkeys project.

## Marker Audio

Put `.wav` or `.mp3` files in `C:\Users\natha\scripts\n8hotkeys\config\audio`.

- `normal_marker.wav` or `normal_marker.mp3` plays for `Ctrl+Alt+M`
- `big_marker.wav` or `big_marker.mp3` plays for `Ctrl+Alt+,`
- `marker.wav` or `marker.mp3` is the shared fallback

Set marker volume in `config\settings.json` with `markerSoundVolumePercent` from `0` to `100`.
Current marker volume is `15`.

If no marker sound exists, Windows Notify System Generic is used.

Saving `config\settings.json` reloads settings automatically.
Replacing `config\n8hotkeys.ico` needs the Hotkeys listener to restart.
