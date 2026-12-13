# N8 Hotkeys

Version: 1.9.0 (PowerShell worker), 2.1.2 (native helper)
Last updated: 2026-12-13

Global hotkey app for N8's setup, for Windows 10 and 11.
It runs hidden in the background, started, hosted and stopped by [Traybay](https://github.com/n8watkins/traybay); no AutoHotkey required.
It lives in its own repository and can be cloned anywhere: its manifest records the folder it was installed from.

## Native helper (2.1.2, what Traybay runs)

`helper\` is N8 Hotkeys as a small native program (Rust): the same six hotkeys and behavior, about 2 MB of private memory instead of about 81 MB for the PowerShell worker.
It follows the [Traybay contract 3](https://github.com/n8watkins/traybay/blob/main/spec/contract-v3.md) as a file-status app (only contract 3: it does not read or write contract 2), so Traybay finds, shows, hosts and stops it.
The PowerShell worker is a fallback you start by hand with `start-n8hotkeys.bat`.

- **Install:** `.\install-helper.ps1` in this folder builds it with Rust (`cargo`, MSVC toolchain; build files go to `%LOCALAPPDATA%\N8Hotkeys\build`), copies it to `bin\n8hotkeys.exe` and writes Traybay's manifest (`%LOCALAPPDATA%\Traybay\modules\n8hotkeys.json`, or the folder in `TRAYBAY_MODULES_DIR`).
  `-Exe <path>` installs a helper built elsewhere; `-Uninstall` removes both.
  A running helper is never replaced: when Traybay 0.10 or later runs, the installer asks it to stop the helper (`traybay --stop-app n8hotkeys`, which returns once it has stopped and keeps Traybay from starting the old program again) and to start it after the install (`--start-app`); otherwise stop it first with `bin\n8hotkeys.exe --stop`.
  Installing also deletes this app's own old contract 2 manifest from the old modules folder, if it is there (migration code, removed in the first release after Traybay R2).
- **Status:** `n8hotkeys.status.json` in Traybay's runtime folder (`%LOCALAPPDATA%\Traybay\run`, or `TRAYBAY_RUN_DIR`) every 5 s: each hotkey `ready` or `failed` with the reason ("Another app already uses Ctrl+Alt+O"), the audio output line (the current device and the one Ctrl+Alt+O switches to), and its memory and CPU.
- **Audio:** Ctrl+Alt+O reads the current device on every press and switches through Windows' own audio policy interface (the one AudioDeviceCmdlets wraps), so it needs no PowerShell module. The devices are `DEVICES` in `helper\src\audio.rs`.
- **Apps it opens** (Chrome, Windows Terminal, Discord, ChatGPT) are started by Explorer, as from the Start menu, so they never count as N8 Hotkeys' memory.
- **Stop:** `bin\n8hotkeys.exe --stop`, or Traybay's Stop: the same named event as the worker (`Local\N8Hotkeys_StopRequest`); the log ends with `Hotkeys exited (stop requested)`. Every stop on purpose (`--stop`, Quit, the end of the session) writes a last status with `exiting: true` (Traybay contract 3, section 5.5), so Traybay records a stop and does not restart it; a crash does not, and Traybay restarts it. It shares the worker's single-instance mutex and log file, so only one of them runs.
- **Tray icon:** its own small icon (Open log, Quit) only while Traybay does not host it; while the lease in the runtime folder lists `n8hotkeys`, it shows no icon. `--no-tray` never shows it.
- **Checks:** CI (`.github\workflows\ci.yml`, a Windows runner) builds the helper, checks that its exe carries the icon and the "N8 Hotkeys" version details (`tools\check-helper-resources.ps1`), runs the Pester tests, installs the Traybay conformance kit and runs `tools\probe-hotkeys-helper.ps1`, which runs the kit's `check` and `probe`, the lease, and `--stop`.
  `tools\check-names.cjs` fails the build when the old product name comes back.

## Bindings

| Hotkey | Action |
|---|---|
| Ctrl+Alt+R | OBS: bring forward, minimize when focused, restore from its tray when hidden; does nothing when OBS is not running |
| Ctrl+Alt+X | Open / cycle Chrome windows |
| Ctrl+Alt+Z | Show terminals forward, then hide them backward |
| Ctrl+Alt+D | Open / bring forward Discord, close the focused window to tray |
| Ctrl+Alt+Q | Open ChatGPT |
| Ctrl+Alt+O | Switch audio output between the Realtek speakers and the HyperX headset |

Every hotkey is registered with `RegisterHotKey` and `MOD_NOREPEAT`: no keyboard hook and no injected input, so a modifier can never get stuck.
Ctrl+Alt+R never launches OBS, so it cannot race N8 Commentary into a second OBS; start OBS yourself or with N8 Commentary.

## Battlefield Blocking

While `bf6.exe` is the foreground window, every hotkey does nothing (the press is logged as blocked).
If BF6 is minimized, closed, or visible in the background but not focused, the hotkeys work.

## Terminal Cycle

`Ctrl+Alt+Z` walks through terminal windows like this:

```text
show 1 -> show 2 -> show 3 -> hide 3 -> hide 2 -> hide 1 -> repeat
```

## Audio Switching

Ctrl+Alt+O reads the current playback device on every press and switches to the other one, so a change made elsewhere (the Windows sound flyout, a headset reconnecting) never makes a press do nothing.
It sets both the default and the communications device.

The devices are listed in `lib\N8Hotkeys.Core.ps1`:

```powershell
$AudioOutputDevices = @(
    "Speakers (Realtek(R) Audio)",
    "Headset Earphone (HyperX Virtual Surround Sound)"
)
```

A partial name matches too.
To see the exact names, run `Get-AudioDevice -List`.

It needs the `AudioDeviceCmdlets` PowerShell module, which N8 Hotkeys never installs by itself.
If the module is missing, Ctrl+Alt+O logs an error, the status file says so and the worker reports itself as needing setup.
Install it yourself:

```powershell
Install-Module AudioDeviceCmdlets -Scope CurrentUser
```

The module is imported on the first Ctrl+Alt+O, not at startup; a later press tries again, so installing it needs no restart.

## Status File

`logs\status.json` is written when the worker starts, when its state changes and when it stops.
It lists each hotkey as `registered` or `failed` with the reason (for example "Another app already uses Ctrl+Alt+O" for Windows error 1409), and the audio module as `available`, `ready`, `missing` or `failed`.
It is a Traybay contract 3 status document (`contract`, `id`, `version`, `updatedAt`, `pid`, `pidStartedAt`, `state`, `summary`, `components`, `resources`) with contract states (`ready`, `failed`, `needs-setup` and so on).
The worker has no timer, so the file and its `resources` snapshot are as old as the last change: it is not a live file-status app.
That is what the native helper is for, and why Traybay's manifest runs the helper.

## Start And Stop

Start the worker by hand with `start-n8hotkeys.bat`, or from any folder:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "<this folder>\n8hotkeys.ps1" -NoTray
```

`-NoTray` is kept so a host can find the worker by it; the worker has no tray icon of its own either way.
A `Local\N8Hotkeys_SingleInstance` mutex keeps a second copy from starting, and it is the same mutex the native helper uses, so only one of them runs.

To stop it, set the named event `Local\N8Hotkeys_StopRequest` (`bin\n8hotkeys.exe --stop` does).
The worker unregisters its hotkeys, writes `"state": "busy"` with the summary "Stopping" (a contract 3 app never reports `stopped`; Traybay concludes that) and logs `Hotkeys exited (stop requested)`.
So a log that ends without an "exited" line means a crash.

## Logging

```text
<this folder>\logs\n8hotkeys.log
```

One line per event: start, each registration, each press, errors and the exit with its reason.
The log rotates at about 1 MB and keeps up to 5 backups.

## Memory

The worker is a `powershell.exe` with WinForms loaded; that host alone is about 67 MB of private bytes, and the script adds the rest.
To stay small while idle it loads only WinForms and System.Drawing, imports `AudioDeviceCmdlets` on the first Ctrl+Alt+O, handles a hotkey when it arrives instead of polling, and trims its working set 5 s after startup and 30 s after the last hotkey.
Nothing runs on a timer while idle.
Going much lower means leaving PowerShell: the approved rebuild is a small Rust helper (see `docs\N8HOTKEYS_MEMORY_2026-11.md` for the earlier comparison).

## Git Notes

This is a repository of its own, with the history of the folder it was extracted from.
`logs\`, `bin\` and `helper\target\` are local machine state and are not committed.
There is no settings file: everything is in the scripts.

## Development

```powershell
cd helper
cargo fmt --check; cargo clippy --locked -- -D warnings; cargo test --locked; cargo build --release --locked
cd ..
Invoke-Pester tests
node tools/check-names.cjs
```

The probe (`tools\probe-hotkeys-helper.ps1 -Exe <built n8hotkeys.exe>`) registers the real hotkeys, so run it on a CI runner or pass `-Instance <name>` on a computer where N8 Hotkeys already runs.

## Recording Markers

N8 Hotkeys does not register `Ctrl+Alt+M` or `Ctrl+Alt+,`.
The recording markers moved to N8 Clips in 1.5.4; N8 Clips is retired, and its code is in the repository's history.

## Requirements

- Windows 10/11 with Windows PowerShell 5.1
- The `AudioDeviceCmdlets` PowerShell module for Ctrl+Alt+O (installed by you, never automatically)

## Version Notes

| Version | Updated | Notes |
|---|---:|---|
| helper 2.1.2 | 2026-12-13 | A stop on purpose (`--stop`, Quit, the end of the session) is no longer taken for a crash: the helper's last status says `exiting: true` (Traybay contract 3, section 5.5), so Traybay 0.10 and later do not start it again 5 s later, which raced the installer's copy of the new exe. `install-helper.ps1` asks a running Traybay 0.10 or later to stop the helper (`traybay --stop-app n8hotkeys`) and to start it after the install, and keeps the old behavior otherwise. CI checks the last status after `--stop`, and Pester tests cover the Traybay path. Older Traybay versions ignore the new field. |
| helper 2.1.1 | 2026-12-12 | The helper's exe now carries the keyboard icon and the version details (product "N8 Hotkeys", company n8builds.dev), so Task Manager shows "N8 Hotkeys" with its icon under Traybay instead of the file name and the generic program icon. Embedded by `helper\build.rs` from `config\n8hotkeys.ico` (about 47 KB larger); the manifest asks for no elevation. CI checks both with `tools\check-helper-resources.ps1`. Reinstall with `.\install-helper.ps1` to get it. The worker is unchanged. |
| 1.9.0 (helper 2.1.0) | 2026-12-07 | Moves to the Traybay contract 3 and its names: runtime folder `%LOCALAPPDATA%\Traybay\run` (`TRAYBAY_RUN_DIR`), manifest in `%LOCALAPPDATA%\Traybay\modules` (`TRAYBAY_MODULES_DIR`), contract 3 status and manifest. The installer removes this app's old contract 2 manifest. The helper's build output moves to `%LOCALAPPDATA%\N8Hotkeys\build`. The worker's `logs\status.json` is now a valid contract 3 status document. The app no longer assumes a fixed install folder: it can be installed anywhere. Removed `modular.json`, which Traybay does not read. |
| 1.8.0 | 2026-11-09 | Ctrl+Alt+O reads the current output device on every press, so a device changed elsewhere no longer makes a press do nothing. AudioDeviceCmdlets is never installed at runtime; a missing module is logged and shown in the tray. `logs\status.json` lists each hotkey as registered or failed, and the tray shows a failed one instead of plain "Running". Stops gracefully on a named stop event, so the log tells a stop from a crash. Ctrl+Alt+R no longer launches OBS, as documented. Removed Ctrl+Alt+A (focus BF6), the unused `settings.json` with its one-second poll, and the legacy standalone tray UI with its 10.9 MB of icons (the script went from 1,949 to about 1,050 lines, library included). |
| 1.7.1 | 2026-11-09 | The status window no longer says recording markers belong to N8 Clips, which is retired and gone from the repository. |
| 1.7.0 | 2026-11-06 | Version bump only, with N8 Commentary 0.5.0; no code changed. N8 Hotkeys never registered F8: N8 Commentary owns F7 and F8. |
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
