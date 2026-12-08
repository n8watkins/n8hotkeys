# N8 Hotkeys Setup

Version: 1.9.0 (PowerShell worker), 2.1.0 (native helper)
Last updated: 2026-12-07

In the paths below, `<folder>` is wherever you cloned this repository.
Nothing needs it in a particular place: the installer writes the folder it runs from into Traybay's manifest.

## Install and run (Traybay)

Traybay starts N8 Hotkeys by itself (autostart is on by default) once its manifest is installed:

```powershell
cd <folder>
.\install-helper.ps1
```

It builds the native helper with Rust (the default MSVC toolchain, https://rustup.rs), puts it in `<folder>\bin\n8hotkeys.exe` and writes `%LOCALAPPDATA%\Traybay\modules\n8hotkeys.json`.
Pass `-Exe <path>` to install a helper that was built elsewhere.

## Run the worker without Traybay

The PowerShell worker needs no build:

```powershell
powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "<folder>\n8hotkeys.ps1" -NoTray
```

or `start-n8hotkeys.bat`, which runs the same command from its own folder.

## Dependency

Ctrl+Alt+O needs the `AudioDeviceCmdlets` module when the PowerShell worker runs (the native helper needs nothing).
N8 Hotkeys never installs it; install it once yourself:

```powershell
Install-Module AudioDeviceCmdlets -Scope CurrentUser
```

## Main Files

- Script: `<folder>\n8hotkeys.ps1`
- Bindings, audio devices, log and status code: `<folder>\lib\N8Hotkeys.Core.ps1`
- Native helper: `<folder>\helper\` (source) and `<folder>\bin\n8hotkeys.exe` (installed)
- Full README: `<folder>\README.md`
- Log: `<folder>\logs\n8hotkeys.log`
- Worker status file: `<folder>\logs\status.json`
- Helper status file: `%LOCALAPPDATA%\Traybay\run\n8hotkeys.status.json`
- Traybay manifest: `%LOCALAPPDATA%\Traybay\modules\n8hotkeys.json`
- Module icon: `<folder>\config\n8hotkeys.ico`
- Launcher: `<folder>\start-n8hotkeys.bat`

There is no settings file; the bindings and audio device names are in `lib\N8Hotkeys.Core.ps1` (worker) and `helper\src\` (helper).
A change there takes effect when the app restarts (Traybay: N8 Hotkeys, Restart).

## Recording Markers

N8 Hotkeys does not register `Ctrl+Alt+M` or `Ctrl+Alt+,`; the recording markers belonged to the retired N8 Clips.
