# N8 Hotkeys

Version: 1.7.0
Last updated: 2026-05-26 12:33:32 -07:00

Global hotkey listener for N8's setup. Runs silently in the background - no AutoHotkey required.

## Version Notes

| Version | Updated | Notes |
|---|---:|---|
| 1.7.0 | 2026-11-06 | Commentary now owns F8 independently; stopping Hotkeys no longer disables Commentary. |
| 1.6.0 | 2026-11-02 | Memory: no WPF assembly, AudioDeviceCmdlets loaded on the first Ctrl+Alt+O, hotkeys handled on arrival instead of a 50 ms poll, and the working set trimmed when idle (private bytes about 95 to 87 MB, working set about 115 to 9-19 MB). Fixed Ctrl+Alt+R restoring OBS from the tray. |
| 1.5.4 | 2026-05-26 12:33:32 -07:00 | Moved recording marker hotkey ownership to N8 Clips. |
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
| Ctrl+Alt+M | Drop normal recording marker | Owned by N8 Clips |
| Ctrl+Alt+, | Drop big recording marker | Owned by N8 Clips |

## Battlefield Blocking

When `bf6.exe` is the foreground window, app/system hotkeys are blocked.
If BF6 is minimized, closed, or visible in the background but not focused, app/system hotkeys are allowed.

Recording marker hotkeys moved to N8 Clips. They only work when BF6 is the foreground window.

## Terminal Cycle

`Ctrl+Alt+Z` walks through terminal windows like this:

```text
show 1 -> show 2 -> show 3 -> hide 3 -> hide 2 -> hide 1 -> repeat
```

## Run Modes

Run Hotkeys as a standalone utility with its own tray icon:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1"
```

Run Hotkeys as a worker without its own tray icon:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1" -NoTray
```

`-NoTray` is intended for an external tray/control-plane process that starts, stops, and monitors Hotkeys as a background worker.

Hotkeys exposes this module contract:

```text
C:\Users\natha\scripts\n8tray\n8hotkeys\modular.json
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
- Reset UI Defaults
- Current config health and UI sizing summary

Custom menu assets live in:

```text
C:\Users\natha\scripts\n8tray\n8hotkeys\config\icons\menu
```

Current wired assets:
- `n8_icon_tight.png` for the menu header
- `file_menu.png` for the log row
- `folder_menu.png` for the app folder row
- `reading_menu.png` for the README row
- `settings_menu.png` for settings
- `check_menu.png` for config health
- `status_menu.png` for status
- `ui_reload_menu.png` for reset UI defaults
- `reload_menu.png` for reload config
- `restart_menu.png` for restart app
- `power_menu.png` for exit

Raw/source icon assets are kept in:

```text
C:\Users\natha\scripts\n8tray\n8hotkeys\config\icons\raw
```

The older flat copies under `config\icons` are preserved for compatibility, but new menu wiring reads from `config\icons\menu`.

## Settings

Editable settings live at:

```text
C:\Users\natha\scripts\n8tray\n8hotkeys\config\settings.json
```

The running listener watches `config\settings.json`. Saving the file automatically reloads settings in memory. It does not restart the app. In standalone mode, you can also use the tray menu and choose `Reload Settings` / `Reload Config`.

Settings currently cover:
- Standalone UI diagnostics/defaults only

Asset reload behavior:
- Changing `config\settings.json` reloads automatically within about one second.
- Replacing `config\n8hotkeys.ico` needs `Restart N8 Hotkeys` from the tray menu.

## Custom Tray Icon

The tray icon uses:

```text
C:\Users\natha\scripts\n8tray\n8hotkeys\config\n8hotkeys.ico
```

This icon is generated from the current N8 PNG asset and refreshed when `config\n8hotkeys.ico` is replaced.

If that file is missing or invalid, the script falls back to the default Windows app icon.

## Logging

The script writes meaningful events to:

```text
C:\Users\natha\scripts\n8tray\n8hotkeys\logs\n8hotkeys.log
```

The log rotates at about 1 MB and keeps up to 5 backups.

## Git Notes

This folder is part of the [n8tray](https://github.com/n8watkins/n8tray) repo (it was the separate `n8watkins/n8hotkeys` repo until 2026-11-02).
Commit scripts, docs, icons, `modular.json`, and `config\settings.example.json`.

Do not commit local machine state:
- `config\settings.json`
- `logs\`

## Recording Markers

Recording marker hotkeys now belong to N8 Clips:

```text
C:\Users\natha\scripts\n8tray\n8clips
```

N8 Clips writes marker entries to:

```text
C:\Users\natha\Videos\Battlefield 6 Recordings\streaming\_Incoming\markers_current.csv
```

N8 Hotkeys no longer registers `Ctrl+Alt+M` or `Ctrl+Alt+,`.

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
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1"
```

Worker-only run command:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8tray\n8hotkeys\n8hotkeys.ps1" -NoTray
```

## Memory

The worker is a `powershell.exe` with WinForms loaded, which alone is about 69 MB of private bytes; the script adds the rest.
To stay small while idle it:

- loads only WinForms and System.Drawing (no WPF);
- imports `AudioDeviceCmdlets` on the first Ctrl+Alt+O instead of at startup;
- handles a hotkey when it arrives (a `HotkeyQueued` event) instead of polling a queue 20 times a second, and checks `settings.json` once a second with plain .NET file calls;
- collects garbage and trims its working set 5 s after startup and 30 s after the last hotkey or settings reload.

Measured on 2026-11-02 (isolated copies, same settings): private bytes about 95 MB before and 87 MB after; working set about 115 MB before and 9-19 MB after.
The larger options (running the hotkeys inside the N8 Tray process, or a small compiled worker) are compared in `docs\N8HOTKEYS_MEMORY_2026-11.md`.

## Requirements

- `AudioDeviceCmdlets` PowerShell module - auto-installed on the first Ctrl+Alt+O if missing
- Windows 10/11
