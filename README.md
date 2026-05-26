# N8 Hotkeys

Version: 1.5.3
Last updated: 2026-05-26 00:18:00 -07:00

Global hotkey listener for N8's setup. Runs silently in the background - no AutoHotkey required.

## Version Notes

| Version | Updated | Notes |
|---|---:|---|
| 1.5.3 | 2026-05-26 00:18:00 -07:00 | Added Git hygiene for Hotkeys as an independent module repo. |
| 1.5.2 | 2026-05-25 23:16:00 -07:00 | Clarified Hotkeys as an independent worker module and moved tray-hub architecture details out of the Hotkeys docs. |
| 1.5.1 | 2026-05-25 19:18:00 -07:00 | Documented external tray ownership and moved hotkeys tray actions into the module panel. |
| 1.5.0 | 2026-05-25 19:05:00 -07:00 | Added `-NoTray` worker mode so an external tray/control plane can own the tray icon separately. |
| 1.4.8 | 2026-05-25 18:52:00 -07:00 | Restored images and custom paint after confirming offscreen menu reuse fixed flicker. |
| 1.4.7 | 2026-05-25 18:45:00 -07:00 | Made all themed panels honor `ui.useCustomPaint` and kept the tray menu alive offscreen instead of hiding/showing. |
| 1.4.6 | 2026-05-25 18:36:00 -07:00 | Added `ui.useCustomPaint` diagnostic toggle and disabled opacity reveal for flicker testing. |
| 1.4.5 | 2026-05-25 18:29:00 -07:00 | Added `ui.showImages` diagnostic toggle for testing menu flicker without PNG icons. |
| 1.4.4 | 2026-05-25 18:22:00 -07:00 | Added Status icon and reused the custom tray menu instead of rebuilding it on every open to reduce flicker. |
| 1.4.3 | 2026-05-25 18:15:00 -07:00 | Added dedicated Reset UI Defaults icon. |
| 1.4.2 | 2026-05-25 18:10:00 -07:00 | Added a themed Settings panel and shortened the main tray menu to reduce clutter and flicker. |
| 1.4.1 | 2026-05-25 17:58:00 -07:00 | Added speaker icon, tightened the Status window layout, added corner close, removed the Status scrollbar, and reduced custom menu flicker. |
| 1.4.0 | 2026-05-25 14:23:34 -07:00 | Added configurable menu sizing, styled status/about, config folder access, marker sound test, reset UI defaults, settings validation feedback, organized icon assets, and restart handoff verification. |
| 1.3.15 | 2026-05-25 14:13:53 -07:00 | Refreshed document/log and README/book icon assets. |
| 1.3.14 | 2026-05-25 14:01:59 -07:00 | Refreshed the app folder icon asset. |
| 1.3.13 | 2026-05-25 14:00:03 -07:00 | Narrowed and shortened the custom tray menu, then optically centered row text with smaller icons. |
| 1.3.12 | 2026-05-25 13:55:54 -07:00 | Replaced Settings cog and reduced all button row icon sizes. |
| 1.3.11 | 2026-05-25 13:51:35 -07:00 | Added cog icon to the Settings row in the custom tray menu. |
| 1.3.10 | 2026-05-25 13:48:48 -07:00 | Reduced button row icon size and enlarged bold row labels. |
| 1.3.9 | 2026-05-25 13:47:11 -07:00 | Reduced the N8 brand icon size in the menu header and tray icon. |
| 1.3.8 | 2026-05-25 13:45:59 -07:00 | Made custom tray menu row and status text bolder for better readability. |
| 1.3.7 | 2026-05-25 13:43:30 -07:00 | Replaced N8 asset, reduced the menu header icon, and enlarged header text. |
| 1.3.6 | 2026-05-25 13:40:10 -07:00 | Reduced row icon size and enlarged the N8 mark in the tray icon and menu header. |
| 1.3.5 | 2026-05-25 13:38:05 -07:00 | Added folder and power icons to the custom tray menu. |
| 1.3.4 | 2026-05-25 13:34:41 -07:00 | Narrowed the custom tray menu and switched rows to cropped, larger menu icons. |
| 1.3.3 | 2026-05-25 13:31:55 -07:00 | Refreshed N8 asset for both the Windows tray icon and custom menu header. |
| 1.3.2 | 2026-05-25 13:28:02 -07:00 | Tightened custom tray menu layout, enlarged row icons, and added orange restarting status. |
| 1.3.1 | 2026-05-25 13:23:54 -07:00 | Added rounded gradient custom tray menu styling and wired in first PNG menu assets. |
| 1.3.0 | 2026-05-25 13:09:41 -07:00 | Moved settings/assets into `config`, made Settings open in VS Code, and added a custom left-click tray popup. |
| 1.2.1 | 2026-05-25 12:29:49 -07:00 | Added Open Settings, Restart N8 Hotkeys, BAT duplicate guard, and log rotation. |
| 1.2.0 | 2026-05-25 09:58:53 -07:00 | Added `settings.json` for marker/audio settings and `Ctrl+Alt+A` to focus BF6. |
| 1.1.6 | 2026-05-25 09:46:10 -07:00 | Lowered marker volume to 15% and switched BF6 gating to foreground-window detection. |
| 1.1.5 | 2026-05-25 09:39:08 -07:00 | Added marker sound volume control and BF6-only marker hotkeys. |
| 1.1.4 | 2026-05-25 09:32:35 -07:00 | Added MP3 marker sound support. |
| 1.1.3 | 2026-05-25 09:29:36 -07:00 | Changed missing-marker-sound fallback to Windows Notify System Generic. |
| 1.1.2 | 2026-05-25 09:22:15 -07:00 | Added custom tray icon asset, dedicated audio folder, top-level setup doc, and tray icon double-click to open the N8Hotkeys folder. |
| 1.1.1 | 2026-05-25 09:15:27 -07:00 | Added dated docs, setup README, and per-marker custom sound support. |
| 1.1 | 2026-05-25 | Added logging, tray icon/menu, marker confirmation sound, custom tray icon support, top-level window cycling, and BF6 minimized-state blocking. |
| 1.0 | 2026-05-25 | Initial global hotkey listener and marker writer. |

## Bindings

| Hotkey | Action | Blocked in BF6? |
|---|---|---|
| Ctrl+Alt+R | Open / bring forward OBS | Yes, if BF6 is foreground |
| Ctrl+Alt+A | Bring BF6 forward if running | No |
| Ctrl+Alt+X | Open / cycle Chrome windows | Yes, if BF6 is foreground |
| Ctrl+Alt+Z | Show terminals forward, then hide them backward | Yes, if BF6 is foreground |
| Ctrl+Alt+D | Open / bring forward Discord, close focused window to tray | Yes, if BF6 is foreground |
| Ctrl+Alt+Q | Open ChatGPT | Yes, if BF6 is foreground |
| Ctrl+Alt+O | Toggle audio output (Realtek speakers / HyperX headset) | Yes, if BF6 is foreground |
| Ctrl+Alt+P | Toggle mic input (LifeCam / HyperX headset) | Yes, if BF6 is foreground |
| Ctrl+Alt+M | Drop normal marker | BF6 foreground only |
| Ctrl+Alt+, | Drop big marker | BF6 foreground only |

## Battlefield Blocking

When `bf6.exe` is the foreground window, app/system hotkeys are blocked.
If BF6 is minimized, closed, or visible in the background but not focused, app/system hotkeys are allowed.

Markers (M and ,) only work when BF6 is the foreground window.

## Terminal Cycle

`Ctrl+Alt+Z` walks through terminal windows like this:

```text
show 1 -> show 2 -> show 3 -> hide 3 -> hide 2 -> hide 1 -> repeat
```

## Run Modes

Run Hotkeys as a standalone utility with its own tray icon:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1"
```

Run Hotkeys as a worker without its own tray icon:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1" -NoTray
```

`-NoTray` is intended for an external tray/control-plane process that starts, stops, and monitors Hotkeys as a background worker.

Hotkeys exposes this module contract:

```text
C:\Users\natha\scripts\n8hotkeys\modular.json
```

That manifest describes the module name, entry script, launch args, settings path, log path, and monitor hints. Hotkeys owns the hotkey behavior; the external tray owns tray UI and local autostart policy.

## Standalone Tray Menu

If `n8hotkeys.ps1` is run directly without `-NoTray`, it can show its legacy standalone `N8 Hotkeys` tray menu.

Right-click options:
- Open Hotkey Log
- Settings
- Status / About
- Reload Settings
- Restart N8 Hotkeys
- Exit N8 Hotkeys

When `Restart App` is pressed, the custom menu briefly switches to an orange `Restarting` state before the listener relaunches.

The standalone themed Settings panel includes:
- Open `settings.json`
- Open Config Folder
- Open README
- Open Hotkey Log
- Open Audio Folder
- Test Marker Sound
- Reset UI Defaults
- Current config health, marker volume, and UI sizing summary

Custom menu assets live in:

```text
C:\Users\natha\scripts\n8hotkeys\config\icons\menu
```

Current wired assets:
- `n8_icon_tight.png` for the menu header
- `file_menu.png` for the log row
- `folder_menu.png` for the app folder row
- `reading_menu.png` for the README row
- `settings_menu.png` for settings
- `speaker_menu.png` for test marker sound
- `check_menu.png` for config health
- `status_menu.png` for status
- `ui_reload_menu.png` for reset UI defaults
- `reload_menu.png` for reload config
- `restart_menu.png` for restart app
- `power_menu.png` for exit

Raw/source icon assets are kept in:

```text
C:\Users\natha\scripts\n8hotkeys\config\icons\raw
```

The older flat copies under `config\icons` are preserved for compatibility, but new menu wiring reads from `config\icons\menu`.

## Settings

Editable settings live at:

```text
C:\Users\natha\scripts\n8hotkeys\config\settings.json
```

The running listener watches `config\settings.json`. Saving the file automatically reloads marker/audio settings in memory. It does not restart the app. In standalone mode, you can also use the tray menu and choose `Reload Settings` / `Reload Config`.

Settings currently cover:
- Marker sound volume
- Audio folder and marker sound filenames
- Marker output folder/file
- Normal/big marker labels and pre/post-roll seconds

Asset reload behavior:
- Replacing marker audio files is picked up on the next marker press.
- Changing `config\settings.json` reloads automatically within about one second.
- Replacing `config\n8hotkeys.ico` needs `Restart N8 Hotkeys` from the tray menu.

## Custom Tray Icon

The tray icon uses:

```text
C:\Users\natha\scripts\n8hotkeys\config\n8hotkeys.ico
```

This icon is generated from the current N8 PNG asset and refreshed when `config\n8hotkeys.ico` is replaced.

If that file is missing or invalid, the script falls back to the default Windows app icon.

## Logging

The script writes meaningful events to:

```text
C:\Users\natha\scripts\n8hotkeys\logs\n8hotkeys.log
```

The log rotates at about 1 MB and keeps up to 5 backups.

## Git Notes

This folder is intended to stand alone as its own repo. Commit scripts, docs, icons, `modular.json`, and `config\settings.example.json`.

Do not commit local machine state:
- `config\settings.json`
- `logs\`
- local marker sound files in `config\audio`

## Markers

Pressing Ctrl+Alt+M or Ctrl+Alt+, writes an entry to:

```text
C:\Users\natha\Videos\streaming\_Incoming\markers_current.csv
```

After saving a marker, the script plays the first matching sound in this order:

| Marker | First choice | Fallback |
|---|---|---|
| Normal (`Ctrl+Alt+M`) | `normal_marker.wav` or `normal_marker.mp3` | `marker.wav` or `marker.mp3`, then Windows Notify System Generic |
| Big (`Ctrl+Alt+,`) | `big_marker.wav` or `big_marker.mp3` | `marker.wav` or `marker.mp3`, then Windows Notify System Generic |

Sound files live in:

```text
C:\Users\natha\scripts\n8hotkeys\config\audio
```

Audio rules:
- Use `.wav` or `.mp3` files.
- Exact filenames matter: `normal_marker.wav`, `normal_marker.mp3`, `big_marker.wav`, `big_marker.mp3`, `marker.wav`, or `marker.mp3`.
- Set marker volume in `config\settings.json` with `markerSoundVolumePercent` from `0` to `100`.
- Current marker volume: `15`.
- Keep sounds short so the confirmation does not distract during gameplay.
- Replace the file anytime; the next marker press uses the current file.
- If the selected custom sound is missing, the script falls back to Windows Notify System Generic.
- If Windows Notify System Generic cannot be resolved, the script uses the plain Windows beep as a last resort.

See `C:\Users\natha\scripts\n8hotkeys\config\audio\README.md` for the shortest audio-only version.

The OBS watcher picks this up after your session and converts it into:
- `markers.csv` - machine-readable with session-relative timecodes
- `markers.txt` - human-readable clip list
- `markers_raw.csv` - original wall-clock data

| Marker type | Pre-roll | Post-roll |
|---|---|---|
| Normal (M) | 2 min | 30 sec |
| Big (,) | 10 min | 60 sec |

## Audio Devices

Configured in `n8hotkeys.ps1` at the top of the file:

```powershell
$AudioOutputDevices = @(
    "Speakers (Realtek(R) Audio)",
    "Headset Earphone (HyperX Virtual Surround Sound)"
)
$AudioInputDevices = @(
    "Desktop Microphone",
    "Headset Microphone (HyperX Virtual Surround Sound)"
)
```

To find your exact device names, run:

```powershell
Get-AudioDevice -List
```

## How to Run

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1"
```

Worker-only run command:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1" -NoTray
```

## Requirements

- `AudioDeviceCmdlets` PowerShell module - auto-installed on first run
- Windows 10/11
