# ======================================================
# N8 Hotkeys
# Version: 1.5.3
# Last Updated: 2026-05-26 00:18:00 -07:00
#
# PURPOSE
#   Background Windows hotkey utility for stream/game workflow.
#   Runs as a hidden WinForms listener. Use -NoTray when an external tray/control plane manages it.
# ======================================================
#
# HOTKEYS
#   Ctrl+Alt+R  = Open / bring forward OBS                 [blocked if BF6 is foreground]
#   Ctrl+Alt+A  = Bring BF6 forward if running             [allowed while BF6 is background/minimized]
#   Ctrl+Alt+X  = Open / cycle Chrome windows              [blocked if BF6 is foreground]
#   Ctrl+Alt+Z  = Show terminals forward, then hide them backward [blocked if BF6 is foreground]
#                 Example: show 1, show 2, show 3, hide 3, hide 2, hide 1.
#   Ctrl+Alt+D  = Open / bring forward Discord             [blocked if BF6 is foreground]
#                 Close focused Discord window to tray when possible.
#   Ctrl+Alt+Q  = Open ChatGPT                             [blocked if BF6 is foreground]
#   Ctrl+Alt+O  = Toggle audio output device               [blocked if BF6 is foreground]
#   Ctrl+Alt+P  = Toggle mic input device                  [blocked if BF6 is foreground]
#   Ctrl+Alt+M  = Drop normal marker                       [BF6 foreground only]
#   Ctrl+Alt+,  = Drop big marker                          [BF6 foreground only]
#
# IMPORTANT PATHS
#   Scripts folder:      C:\Users\natha\scripts
#   Hotkeys folder:      C:\Users\natha\scripts\n8hotkeys
#   Config folder:       C:\Users\natha\scripts\n8hotkeys\config
#   Icons folder:        C:\Users\natha\scripts\n8hotkeys\config\icons
#   Audio folder:        C:\Users\natha\scripts\n8hotkeys\config\audio
#   Streaming folder:    C:\Users\natha\Videos\streaming\_Incoming
#   OBS executable:      C:\Program Files\obs-studio\bin\64bit\obs64.exe
#
# SETTINGS LOCATION
#   C:\Users\natha\scripts\n8hotkeys\config\settings.json
#
# LOG LOCATION
#   C:\Users\natha\scripts\n8hotkeys\logs\n8hotkeys.log
#
# MARKER FILE LOCATION
#   C:\Users\natha\Videos\streaming\_Incoming\markers_current.csv
#
# MARKER SOUND LOCATION
#   C:\Users\natha\scripts\n8hotkeys\config\audio\normal_marker.wav/mp3  (Ctrl+Alt+M)
#   C:\Users\natha\scripts\n8hotkeys\config\audio\big_marker.wav/mp3     (Ctrl+Alt+,)
#   C:\Users\natha\scripts\n8hotkeys\config\audio\marker.wav/mp3         (shared fallback)
#   If no marker sound exists, the script falls back to Windows Notify System Generic.
#
# MARKER SOUND VOLUME
#   Set markerSoundVolumePercent in config\settings.json. Valid range is 0-100.
#
# TRAY ICON LOCATION
#   C:\Users\natha\scripts\n8hotkeys\config\n8hotkeys.ico
#   If n8hotkeys.ico is missing, the script falls back to a default app icon.
#
# MANUAL RUN COMMAND
#   powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Users\natha\scripts\n8hotkeys\n8hotkeys.ps1"
#
# VERSION NOTES
#   v1.5.3 - 2026-05-26 00:18:00 -07:00
#            Added Git hygiene for Hotkeys as an independent module repo.
#   v1.5.2 - 2026-05-25 23:16:00 -07:00
#            Clarified Hotkeys as an independent worker module and moved tray-hub
#            architecture details out of the Hotkeys docs.
#   v1.5.1 - 2026-05-25 19:18:00 -07:00
#            Documented external tray ownership and clarified -NoTray worker mode.
#   v1.5.0 - 2026-05-25 19:05:00 -07:00
#            Added -NoTray worker mode so a tray/control plane can own the tray icon separately.
#   v1.4.8 - 2026-05-25 18:52:00 -07:00
#            Restored images and custom paint after confirming offscreen menu reuse fixed flicker.
#   v1.4.7 - 2026-05-25 18:45:00 -07:00
#            Made all themed panels honor ui.useCustomPaint and kept the tray menu alive offscreen instead of hiding/showing.
#   v1.4.6 - 2026-05-25 18:36:00 -07:00
#            Added ui.useCustomPaint diagnostic toggle and disabled opacity reveal for flicker testing.
#   v1.4.5 - 2026-05-25 18:29:00 -07:00
#            Added ui.showImages diagnostic toggle for testing menu flicker without PNG icons.
#   v1.4.4 - 2026-05-25 18:22:00 -07:00
#            Added Status icon and reused the custom tray menu to reduce flicker.
#   v1.4.3 - 2026-05-25 18:15:00 -07:00
#            Added dedicated Reset UI Defaults icon.
#   v1.4.2 - 2026-05-25 18:10:00 -07:00
#            Added themed Settings panel and shortened the main tray menu.
#   v1.4.1 - 2026-05-25 17:58:00 -07:00
#            Added speaker icon, tightened the Status window layout,
#            added corner close, and reduced custom menu flicker.
#   v1.4.0 - 2026-05-25 14:23:34 -07:00
#            Added configurable menu sizing, status/about, config folder access,
#            marker sound test, and restart handoff verification.
#   v1.3.15 - 2026-05-25 14:13:53 -07:00
#             Refreshed document/log and README/book icon assets.
#   v1.3.14 - 2026-05-25 14:01:59 -07:00
#             Refreshed the app folder icon asset.
#   v1.3.13 - 2026-05-25 14:00:03 -07:00
#             Narrowed and shortened the custom tray menu, then optically centered row text with smaller icons.
#   v1.3.12 - 2026-05-25 13:55:54 -07:00
#             Replaced Settings cog and reduced all button row icon sizes.
#   v1.3.11 - 2026-05-25 13:51:35 -07:00
#             Added cog icon to the Settings row in the custom tray menu.
#   v1.3.10 - 2026-05-25 13:48:48 -07:00
#             Reduced button row icon size and enlarged bold row labels.
#   v1.3.9 - 2026-05-25 13:47:11 -07:00
#            Reduced the N8 brand icon size in the menu header and tray icon.
#   v1.3.8 - 2026-05-25 13:45:59 -07:00
#            Made custom tray menu row and status text bolder for better readability.
#   v1.3.7 - 2026-05-25 13:43:30 -07:00
#            Replaced N8 asset, reduced the menu header icon, and enlarged header text.
#   v1.3.6 - 2026-05-25 13:40:10 -07:00
#            Reduced row icon size and enlarged the N8 mark in the tray icon and menu header.
#   v1.3.5 - 2026-05-25 13:38:05 -07:00
#            Added folder and power icons to the custom tray menu.
#   v1.3.4 - 2026-05-25 13:34:41 -07:00
#            Narrowed the custom tray menu and switched rows to cropped, larger menu icons.
#   v1.3.3 - 2026-05-25 13:31:55 -07:00
#            Refreshed N8 asset for both the Windows tray icon and custom menu header.
#   v1.3.2 - 2026-05-25 13:28:02 -07:00
#            Tightened custom tray menu layout, enlarged row icons, and added orange restarting status.
#   v1.3.1 - 2026-05-25 13:23:54 -07:00
#            Added rounded gradient custom tray menu styling and wired in first PNG menu assets.
#   v1.3.0 - 2026-05-25 13:09:41 -07:00
#            Moved settings/assets into config, made Settings open in VS Code, and added a custom left-click tray popup.
#   v1.2.1 - 2026-05-25 12:29:49 -07:00
#            Added Open Settings, Restart N8 Hotkeys, BAT duplicate guard, and log rotation.
#   v1.2.0 - 2026-05-25 09:58:53 -07:00
#            Added settings.json for marker/audio settings and Ctrl+Alt+A to focus BF6.
#   v1.1.6 - 2026-05-25 09:46:10 -07:00
#            Lowered marker volume to 15% and switched BF6 gating to foreground-window detection.
#   v1.1.5 - 2026-05-25 09:39:08 -07:00
#            Added marker sound volume control and BF6-only marker hotkeys.
#   v1.1.4 - 2026-05-25 09:32:35 -07:00
#            Added MP3 marker sound support.
#   v1.1.3 - 2026-05-25 09:29:36 -07:00
#            Changed missing-marker-sound fallback to Windows Notify System Generic.
#   v1.1.2 - 2026-05-25 09:22:15 -07:00
#            Added custom tray icon asset, audio folder docs, top-level SETUP.md,
#            and tray icon double-click to open the N8Hotkeys folder.
#   v1.1.1 - 2026-05-25 09:15:27 -07:00
#            Added dated docs, setup README, and per-marker custom sound support.
#   v1.1 - Added logging, tray icon/menu, optional custom tray icon, marker confirmation sound,
#          top-level window cycling, and BF6 blocking only while BF6 is not minimized.
#   v1.0 - Initial global hotkey listener and marker writer.
#
# ======================================================

param(
    [switch]$NoTray
)

# ---- AUDIO DEVICES ----
# Run: Get-AudioDevice -List  to see your exact device names.
# Partial matches are fine (e.g. "HyperX" matches "HyperX Cloud II Wireless").
$AudioOutputDevices = @(
    "Speakers (Realtek(R) Audio)",
    "Headset Earphone (HyperX Virtual Surround Sound)"
)
$AudioInputDevices = @(
    "Desktop Microphone",
    "Headset Microphone (HyperX Virtual Surround Sound)"
)

# ---- PATHS ----
$ScriptRoot  = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$N8HotkeysVersion = "1.5.0"
$ScriptsRoot = Split-Path -Parent $ScriptRoot
$ConfigRoot  = Join-Path $ScriptRoot "config"
$AudioRoot   = Join-Path $ConfigRoot "audio"
$IconRoot    = Join-Path $ConfigRoot "icons"
$RawIconRoot = Join-Path $IconRoot "raw"
$MenuIconRoot = Join-Path $IconRoot "menu"
$IncomingPath = "C:\Users\natha\Videos\streaming\_Incoming"
$MarkerFile   = Join-Path $IncomingPath "markers_current.csv"
$LogDir       = Join-Path $ScriptRoot "logs"
$LogFile      = Join-Path $LogDir "n8hotkeys.log"
$LogMaxBytes  = 1048576
$LogBackupCount = 5
$TrayIconFile = Join-Path $ConfigRoot "n8hotkeys.ico"
$MenuLogoFile = Join-Path $MenuIconRoot "n8_icon_tight.png"
$MenuFileIcon = Join-Path $MenuIconRoot "file_menu.png"
$MenuFolderIcon = Join-Path $MenuIconRoot "folder_menu.png"
$MenuReadmeIcon = Join-Path $MenuIconRoot "reading_menu.png"
$MenuSettingsIcon = Join-Path $MenuIconRoot "settings_menu.png"
$MenuSpeakerIcon = Join-Path $MenuIconRoot "speaker_menu.png"
$MenuCheckIcon = Join-Path $MenuIconRoot "check_menu.png"
$MenuStatusIcon = Join-Path $MenuIconRoot "status_menu.png"
$MenuUiReloadIcon = Join-Path $MenuIconRoot "ui_reload_menu.png"
$MenuReloadIcon = Join-Path $MenuIconRoot "reload_menu.png"
$MenuRestartIcon = Join-Path $MenuIconRoot "restart_menu.png"
$MenuPowerIcon = Join-Path $MenuIconRoot "power_menu.png"
$ReadmeFile   = Join-Path $ScriptRoot "README.md"
$SettingsFile = Join-Path $ConfigRoot "settings.json"
$WindowsNotifyGenericSoundKey = "HKCU:\AppEvents\Schemes\Apps\.Default\Notification.Default\.Current"

if (!(Test-Path $ConfigRoot)) { New-Item -ItemType Directory -Force -Path $ConfigRoot | Out-Null }
if (!(Test-Path $LogDir)) { New-Item -ItemType Directory -Force -Path $LogDir | Out-Null }
if (!(Test-Path $AudioRoot)) { New-Item -ItemType Directory -Force -Path $AudioRoot | Out-Null }
if (!(Test-Path $IconRoot)) { New-Item -ItemType Directory -Force -Path $IconRoot | Out-Null }
if (!(Test-Path $RawIconRoot)) { New-Item -ItemType Directory -Force -Path $RawIconRoot | Out-Null }
if (!(Test-Path $MenuIconRoot)) { New-Item -ItemType Directory -Force -Path $MenuIconRoot | Out-Null }

function Rotate-Log {
    try {
        if (!(Test-Path $LogFile)) { return }
        $logItem = Get-Item -LiteralPath $LogFile
        if ($logItem.Length -lt $LogMaxBytes) { return }

        for ($i = $LogBackupCount - 1; $i -ge 1; $i--) {
            $source = "$LogFile.$i"
            $target = "$LogFile.$($i + 1)"
            if (Test-Path $source) { Move-Item -LiteralPath $source -Destination $target -Force }
        }

        Move-Item -LiteralPath $LogFile -Destination "$LogFile.1" -Force
    } catch {
        Write-Warning "Failed to rotate n8hotkeys log: $($_.Exception.Message)"
    }
}

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO", "WARN", "ERROR")]
        [string]$Level = "INFO"
    )

    try {
        Rotate-Log
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
        Add-Content -Path $LogFile -Value "[$timestamp] [$Level] $Message" -Encoding UTF8
    } catch {
        Write-Warning "Failed to write n8hotkeys log: $($_.Exception.Message)"
    }
}

Write-Log "Hotkeys started"

$DefaultSettings = [ordered]@{
    markerSoundVolumePercent = 15
    audio = [ordered]@{
        folder = "audio"
        normalMarkerFiles = @("normal_marker.wav", "normal_marker.mp3")
        bigMarkerFiles = @("big_marker.wav", "big_marker.mp3")
        sharedMarkerFiles = @("marker.wav", "marker.mp3")
    }
    markers = [ordered]@{
        incomingFolder = "C:\Users\natha\Videos\streaming\_Incoming"
        fileName = "markers_current.csv"
        normal = [ordered]@{
            label = "normal"
            preRollSeconds = 120
            postRollSeconds = 30
        }
        big = [ordered]@{
            label = "big"
            preRollSeconds = 600
            postRollSeconds = 60
        }
    }
}

function ConvertTo-Hashtable {
    param($InputObject)

    if ($null -eq $InputObject) { return $null }

    if ($InputObject -is [System.Collections.IDictionary]) {
        $result = @{}
        foreach ($key in $InputObject.Keys) {
            $result[$key] = ConvertTo-Hashtable $InputObject[$key]
        }
        return $result
    }

    if ($InputObject -is [System.Management.Automation.PSCustomObject]) {
        $result = @{}
        foreach ($property in $InputObject.PSObject.Properties) {
            $result[$property.Name] = ConvertTo-Hashtable $property.Value
        }
        return $result
    }

    if ($InputObject -is [System.Collections.IEnumerable] -and $InputObject -isnot [string]) {
        return @($InputObject | ForEach-Object { ConvertTo-Hashtable $_ })
    }

    return $InputObject
}

function Get-SettingValue {
    param(
        [hashtable]$Settings,
        [string[]]$Path,
        $Default
    )

    $current = $Settings
    foreach ($part in $Path) {
        if ($current -is [hashtable] -and $current.ContainsKey($part)) {
            $current = $current[$part]
        } else {
            return $Default
        }
    }

    if ($null -eq $current) { return $Default }
    return $current
}

function Get-SettingInt {
    param(
        [hashtable]$Settings,
        [string[]]$Path,
        [int]$Default,
        [int]$Minimum,
        [int]$Maximum,
        [string]$Name = ($Path -join ".")
    )

    $rawValue = Get-SettingValue $Settings $Path $Default
    try {
        $value = [int]$rawValue
    } catch {
        $script:settingsValidationMessages += "$Name was '$rawValue'; using $Default"
        return $Default
    }

    if ($value -lt $Minimum) {
        $script:settingsValidationMessages += "$Name was $value; clamped to $Minimum"
        return $Minimum
    }
    if ($value -gt $Maximum) {
        $script:settingsValidationMessages += "$Name was $value; clamped to $Maximum"
        return $Maximum
    }
    return $value
}

function Get-SettingBool {
    param(
        [hashtable]$Settings,
        [string[]]$Path,
        [bool]$Default,
        [string]$Name = ($Path -join ".")
    )

    $rawValue = Get-SettingValue $Settings $Path $Default
    if ($rawValue -is [bool]) { return $rawValue }

    $textValue = [string]$rawValue
    if ($textValue -match '^(?i:true|1|yes|on)$') { return $true }
    if ($textValue -match '^(?i:false|0|no|off)$') { return $false }

    $script:settingsValidationMessages += "$Name was '$rawValue'; using $Default"
    return $Default
}

function Resolve-N8Path {
    param([string]$Path)

    if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
    return Join-Path $ScriptRoot $Path
}

function Resolve-N8ConfigPath {
    param([string]$Path)

    if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
    return Join-Path $ConfigRoot $Path
}

function Save-DefaultSettings {
    if (!(Test-Path $SettingsFile)) {
        $DefaultSettings | ConvertTo-Json -Depth 10 | Set-Content -Path $SettingsFile -Encoding UTF8
        Write-Log "Created default settings file: $SettingsFile"
    }
}

function Load-N8Settings {
    try {
        Save-DefaultSettings
        $script:settingsValidationMessages = @()
        $settings = ConvertTo-Hashtable (Get-Content -LiteralPath $SettingsFile -Raw | ConvertFrom-Json)

        $script:N8MenuWidth = $DefaultUiSettings.menuWidth
        $script:N8MenuIconSize = $DefaultUiSettings.menuIconSize
        $script:N8MenuTextSize = $DefaultUiSettings.menuTextSize
        $script:N8ShowImages = $DefaultUiSettings.showImages
        $script:N8UseCustomPaint = $DefaultUiSettings.useCustomPaint

        $script:AudioRoot = Resolve-N8ConfigPath (Get-SettingValue $settings @("audio", "folder") $DefaultSettings.audio.folder)
        $script:IncomingPath = Get-SettingValue $settings @("markers", "incomingFolder") $DefaultSettings.markers.incomingFolder
        $script:MarkerFile = Join-Path $script:IncomingPath (Get-SettingValue $settings @("markers", "fileName") $DefaultSettings.markers.fileName)

        $script:MarkerSoundFiles = @(
            Get-SettingValue $settings @("audio", "sharedMarkerFiles") $DefaultSettings.audio.sharedMarkerFiles |
                ForEach-Object { Join-Path $script:AudioRoot $_ }
        )
        $script:NormalMarkerSoundFiles = @(
            Get-SettingValue $settings @("audio", "normalMarkerFiles") $DefaultSettings.audio.normalMarkerFiles |
                ForEach-Object { Join-Path $script:AudioRoot $_ }
        )
        $script:BigMarkerSoundFiles = @(
            Get-SettingValue $settings @("audio", "bigMarkerFiles") $DefaultSettings.audio.bigMarkerFiles |
                ForEach-Object { Join-Path $script:AudioRoot $_ }
        )

        $script:MarkerSoundVolumePercent = Get-SettingInt $settings @("markerSoundVolumePercent") $DefaultSettings.markerSoundVolumePercent 0 100 "markerSoundVolumePercent"

        $script:NormalMarkerLabel = [string](Get-SettingValue $settings @("markers", "normal", "label") $DefaultSettings.markers.normal.label)
        $script:NormalMarkerPreRoll = [int](Get-SettingValue $settings @("markers", "normal", "preRollSeconds") $DefaultSettings.markers.normal.preRollSeconds)
        $script:NormalMarkerPostRoll = [int](Get-SettingValue $settings @("markers", "normal", "postRollSeconds") $DefaultSettings.markers.normal.postRollSeconds)
        $script:BigMarkerLabel = [string](Get-SettingValue $settings @("markers", "big", "label") $DefaultSettings.markers.big.label)
        $script:BigMarkerPreRoll = [int](Get-SettingValue $settings @("markers", "big", "preRollSeconds") $DefaultSettings.markers.big.preRollSeconds)
        $script:BigMarkerPostRoll = [int](Get-SettingValue $settings @("markers", "big", "postRollSeconds") $DefaultSettings.markers.big.postRollSeconds)

        if (!(Test-Path $script:AudioRoot)) { New-Item -ItemType Directory -Force -Path $script:AudioRoot | Out-Null }
        $script:lastSettingsReload = Get-Date
        $script:lastSettingsLoadOk = $true
        if ($script:settingsValidationMessages.Count -gt 0) {
            $script:lastSettingsLoadMessage = "OK with validation: $($script:settingsValidationMessages -join '; ')"
            foreach ($validationMessage in $script:settingsValidationMessages) {
                Write-Log "Settings validation: $validationMessage" "WARN"
            }
        } else {
            $script:lastSettingsLoadMessage = "OK"
        }
        Write-Log "Settings loaded: volume=$script:MarkerSoundVolumePercent audio=$script:AudioRoot markers=$script:MarkerFile"
    } catch {
        $script:lastSettingsLoadOk = $false
        $script:lastSettingsLoadMessage = $_.Exception.Message
        Write-Log "Failed to load settings: $($_.Exception.Message)" "ERROR"
        throw
    }
}

function Reload-N8Settings {
    param([string]$Reason = "manual")

    try {
        Load-N8Settings
        if (Test-Path $SettingsFile) {
            $script:lastSettingsWriteTime = (Get-Item -LiteralPath $SettingsFile).LastWriteTimeUtc
        }
        $script:lastSettingsReload = Get-Date
        Reset-N8CustomTrayMenu
        Write-Log "Settings reloaded: reason=$Reason"
    } catch {
        Write-Log "Settings reload failed: reason=$Reason error=$($_.Exception.Message)" "ERROR"
    }
}

Load-N8Settings

# ---- SETTINGS ----
$BattlefieldProcess   = "bf6"
$OBSExe               = "C:\Program Files\obs-studio\bin\64bit\obs64.exe"
$OBSWorkingDir        = "C:\Program Files\obs-studio\bin\64bit"

# ---- ENSURE AudioDeviceCmdlets ----
if (-not (Get-Module -ListAvailable -Name AudioDeviceCmdlets)) {
    Write-Host "Installing AudioDeviceCmdlets module..."
    Write-Log "Installing AudioDeviceCmdlets module"
    Install-Module -Name AudioDeviceCmdlets -Force -Scope CurrentUser
}
try {
    Import-Module AudioDeviceCmdlets -ErrorAction Stop
} catch {
    Write-Log "Failed to import AudioDeviceCmdlets: $($_.Exception.Message)" "ERROR"
}

# ---- ASSEMBLIES ----
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName PresentationCore

# ---- HOTKEY IDs ----
$HK_OBS           = 1
$HK_CHROME        = 2
$HK_UBUNTU        = 3
$HK_DISCORD       = 4
$HK_CHATGPT       = 5
$HK_AUDIO_OUT     = 6
$HK_AUDIO_IN      = 7
$HK_MARKER_NORMAL = 8
$HK_MARKER_BIG    = 9
$HK_BF6           = 10

# ---- MODIFIER / VIRTUAL KEY CONSTANTS ----
$MOD_CTRL_ALT = [uint32]0x0003
$MOD_NOREPEAT = [uint32]0x4000
$VK_R         = [uint32]0x52
$VK_A         = [uint32]0x41
$VK_X         = [uint32]0x58
$VK_Z         = [uint32]0x5A
$VK_D         = [uint32]0x44
$VK_Q         = [uint32]0x51
$VK_O         = [uint32]0x4F
$VK_P         = [uint32]0x50
$VK_M         = [uint32]0x4D
$VK_COMMA     = [uint32]0xBC

# ---- WIN API + HIDDEN FORM ----
Add-Type @"
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class HotkeyForm : Form {
    [DllImport("user32.dll", SetLastError=true)] public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
    [DllImport("user32.dll", SetLastError=true)] public static extern bool UnregisterHotKey(IntPtr hWnd, int id);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
    [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr hWnd);
    [DllImport("user32.dll", EntryPoint="GetWindowLong")] public static extern int GetWindowLong32(IntPtr hWnd, int nIndex);
    [DllImport("user32.dll", EntryPoint="SetWindowLong")] public static extern int SetWindowLong32(IntPtr hWnd, int nIndex, int dwNewLong);

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    private const int WM_HOTKEY = 0x0312;
    private const int GWL_EXSTYLE = -20;
    private const int WS_EX_TOOLWINDOW = 0x00000080;
    private const int WS_EX_APPWINDOW = 0x00040000;
    public ConcurrentQueue<int> HotkeyQueue = new ConcurrentQueue<int>();

    public HotkeyForm() {
        this.Text            = "N8HotkeyListener";
        this.ShowInTaskbar   = false;
        this.FormBorderStyle = FormBorderStyle.None;
        this.Opacity         = 0;
        this.Location        = new Point(-32000, -32000);
        this.Size            = new Size(1, 1);
    }

    protected override void WndProc(ref Message m) {
        if (m.Msg == WM_HOTKEY) {
            HotkeyQueue.Enqueue(m.WParam.ToInt32());
        }
        base.WndProc(ref m);
    }

    public static IntPtr[] GetTopLevelWindowsForProcess(string processName) {
        HashSet<uint> processIds = new HashSet<uint>(
            Process.GetProcessesByName(processName).Select(p => (uint)p.Id)
        );

        List<IntPtr> windows = new List<IntPtr>();
        EnumWindows(delegate(IntPtr hWnd, IntPtr lParam) {
            if (!IsWindowVisible(hWnd) || GetWindowTextLength(hWnd) == 0) {
                return true;
            }

            uint processId;
            GetWindowThreadProcessId(hWnd, out processId);
            if (processIds.Contains(processId)) {
                windows.Add(hWnd);
            }

            return true;
        }, IntPtr.Zero);

        return windows.OrderBy(h => h.ToInt64()).ToArray();
    }

    public static void HideFromAltTab(IntPtr hWnd) {
        int style = GetWindowLong32(hWnd, GWL_EXSTYLE);
        style = (style | WS_EX_TOOLWINDOW) & ~WS_EX_APPWINDOW;
        SetWindowLong32(hWnd, GWL_EXSTYLE, style);
    }
}
"@ -ReferencedAssemblies System.Windows.Forms, System.Drawing, System.Core

# ---- STATE ----
$script:audioOutputIndex = 0
$script:audioInputIndex  = 0
$script:windowCycles = @{}
$script:terminalCycleDirection = "show"
$script:terminalCycleIndex = 0
$script:markerMediaPlayers = @()
$script:lastSettingsReload = if ($script:lastSettingsReload) { $script:lastSettingsReload } else { [datetime]::MinValue }
$script:lastSettingsLoadOk = if ($null -ne $script:lastSettingsLoadOk) { $script:lastSettingsLoadOk } else { $false }
$script:lastSettingsLoadMessage = if ($script:lastSettingsLoadMessage) { $script:lastSettingsLoadMessage } else { "Not loaded yet" }
$script:lastSettingsWriteTime = if (Test-Path $SettingsFile) { (Get-Item -LiteralPath $SettingsFile).LastWriteTimeUtc } else { [datetime]::MinValue }
$script:customTrayMenu = $null
$script:customTrayStatusDot = $null
$script:customTrayStatusLabel = $null

Write-Log "Marker sound volume configured: $MarkerSoundVolumePercent%"

# ---- INITIALIZE AUDIO STATE FROM CURRENT DEFAULT DEVICES ----
# This ensures the first button press always switches to the OTHER device.
function Initialize-AudioState {
    try {
        $currentOut = Get-AudioDevice -Playback
        for ($i = 0; $i -lt $AudioOutputDevices.Count; $i++) {
            if ($currentOut.Name -eq $AudioOutputDevices[$i] -or $currentOut.Name -like "*$($AudioOutputDevices[$i])*") {
                $script:audioOutputIndex = $i
                break
            }
        }
    } catch {
        Write-Log "Failed to initialize playback audio state: $($_.Exception.Message)" "ERROR"
    }
    try {
        $currentIn = Get-AudioDevice -Recording
        for ($i = 0; $i -lt $AudioInputDevices.Count; $i++) {
            if ($currentIn.Name -eq $AudioInputDevices[$i] -or $currentIn.Name -like "*$($AudioInputDevices[$i])*") {
                $script:audioInputIndex = $i
                break
            }
        }
    } catch {
        Write-Log "Failed to initialize recording audio state: $($_.Exception.Message)" "ERROR"
    }
}

# ---- HELPERS ----

function Open-N8Path {
    param([string]$Path)

    try {
        if (!(Test-Path $Path)) {
            New-Item -ItemType Directory -Force -Path $Path | Out-Null
        }
        Start-Process $Path
        Write-Log "Opened path: $Path"
    } catch {
        Write-Log "Failed to open path '$Path': $($_.Exception.Message)" "ERROR"
    }
}

function Open-N8File {
    param([string]$Path)

    try {
        if (!(Test-Path $Path)) {
            New-Item -ItemType File -Force -Path $Path | Out-Null
        }
        Start-Process $Path
        Write-Log "Opened file: $Path"
    } catch {
        Write-Log "Failed to open file '$Path': $($_.Exception.Message)" "ERROR"
    }
}

function Open-N8Editor {
    param([string]$Path)

    $codeCommand = Get-Command code -ErrorAction SilentlyContinue
    if ($codeCommand) {
        Start-Process $codeCommand.Source -ArgumentList "`"$Path`""
        Write-Log "Opened file in VS Code: $Path"
        return
    }

    Start-Process notepad.exe -ArgumentList "`"$Path`""
    Write-Log "Opened file in Notepad fallback: $Path"
}

function Open-N8Readme {
    try {
        Start-Process notepad.exe -ArgumentList "`"$ReadmeFile`""
        Write-Log "Opened README in Notepad: $ReadmeFile"
    } catch {
        Write-Log "Failed to open README in Notepad '$ReadmeFile': $($_.Exception.Message)" "ERROR"
    }
}

function Open-N8Settings {
    try {
        Save-DefaultSettings
        Open-N8Editor $SettingsFile
    } catch {
        Write-Log "Failed to open settings in Notepad '$SettingsFile': $($_.Exception.Message)" "ERROR"
    }
}

$DefaultUiSettings = [ordered]@{
    menuWidth = 210
    menuIconSize = 16
    menuTextSize = 10
    showImages = $true
    useCustomPaint = $true
}

function Reset-N8UiDefaults {
    try {
        $script:N8MenuWidth = $DefaultUiSettings.menuWidth
        $script:N8MenuIconSize = $DefaultUiSettings.menuIconSize
        $script:N8MenuTextSize = $DefaultUiSettings.menuTextSize
        $script:N8ShowImages = $DefaultUiSettings.showImages
        $script:N8UseCustomPaint = $DefaultUiSettings.useCustomPaint
        Reset-N8CustomTrayMenu
        Write-Log "Standalone UI defaults reset in memory"
    } catch {
        Write-Log "Failed to reset UI settings: $($_.Exception.Message)" "ERROR"
    }
}

function Show-N8Status {
    $lastLoaded = if ($script:lastSettingsReload -and $script:lastSettingsReload -ne [datetime]::MinValue) {
        $script:lastSettingsReload.ToString("yyyy-MM-dd HH:mm:ss")
    } else {
        "Never"
    }
    $settingsState = if ($script:lastSettingsLoadOk) { "OK" } else { "ERROR" }
    $statusColor = if ($script:lastSettingsLoadOk) { [System.Drawing.Color]::FromArgb(85, 220, 156) } else { [System.Drawing.Color]::FromArgb(255, 86, 101) }

    Write-Log "Status/About opened"

    $statusForm = New-Object System.Windows.Forms.Form
    $statusForm.Text = "N8 Hotkeys Status"
    $statusForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $statusForm.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $statusForm.ShowInTaskbar = $false
    $statusForm.TopMost = $true
    $statusForm.Width = 520
    $statusForm.Height = 520
    $statusForm.BackColor = [System.Drawing.Color]::FromArgb(11, 17, 31)
    Enable-N8DoubleBuffer $statusForm
    Set-N8RoundedRegion $statusForm 18

    if ($script:N8UseCustomPaint) {
        $statusForm.Add_Paint({
            param($sender, $eventArgs)
            $graphics = $eventArgs.Graphics
            $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $bounds = New-Object System.Drawing.Rectangle 0, 0, ($sender.Width - 1), ($sender.Height - 1)
            $path = New-N8RoundedRectanglePath $bounds 18
            $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
                $bounds,
                [System.Drawing.Color]::FromArgb(16, 26, 48),
                [System.Drawing.Color]::FromArgb(5, 10, 22),
                [System.Drawing.Drawing2D.LinearGradientMode]::ForwardDiagonal
            )
            $graphics.FillPath($brush, $path)
            $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(150, 52, 139, 255)), 1.6
            $graphics.DrawPath($pen, $path)
            $pen.Dispose()
            $brush.Dispose()
            $path.Dispose()
        })
    }

    $logo = New-N8PictureBox $MenuLogoFile 18 18 36
    if ($logo) {
        Set-N8RoundedRegion $logo 10
        $statusForm.Controls.Add($logo)
    }

    $title = New-Object System.Windows.Forms.Label
    $title.Text = "N8 Status"
    $title.Left = if ($logo) { 66 } else { 18 }
    $title.Top = 16
    $title.Width = 260
    $title.Height = 28
    $title.ForeColor = [System.Drawing.Color]::White
    $title.BackColor = [System.Drawing.Color]::Transparent
    $title.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
    $statusForm.Controls.Add($title)

    $stateDot = New-Object System.Windows.Forms.Panel
    $stateDot.Left = $title.Left + 1
    $stateDot.Top = 50
    $stateDot.Width = 8
    $stateDot.Height = 8
    $stateDot.BackColor = $statusColor
    Set-N8RoundedRegion $stateDot 4
    $statusForm.Controls.Add($stateDot)

    $stateLabel = New-Object System.Windows.Forms.Label
    $stateLabel.Text = "Settings $settingsState"
    $stateLabel.Left = $stateDot.Left + 14
    $stateLabel.Top = 44
    $stateLabel.Width = 190
    $stateLabel.Height = 20
    $stateLabel.ForeColor = $statusColor
    $stateLabel.BackColor = [System.Drawing.Color]::Transparent
    $stateLabel.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 10, [System.Drawing.FontStyle]::Bold)
    $statusForm.Controls.Add($stateLabel)

    $cornerClose = New-Object System.Windows.Forms.Label
    $cornerClose.Text = "X"
    $cornerClose.Left = $statusForm.Width - 42
    $cornerClose.Top = 14
    $cornerClose.Width = 24
    $cornerClose.Height = 24
    $cornerClose.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $cornerClose.ForeColor = [System.Drawing.Color]::FromArgb(190, 202, 220)
    $cornerClose.BackColor = [System.Drawing.Color]::Transparent
    $cornerClose.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 10, [System.Drawing.FontStyle]::Bold)
    $cornerClose.Cursor = [System.Windows.Forms.Cursors]::Hand
    $cornerClose.Add_MouseEnter({ $cornerClose.ForeColor = [System.Drawing.Color]::FromArgb(255, 86, 101) })
    $cornerClose.Add_MouseLeave({ $cornerClose.ForeColor = [System.Drawing.Color]::FromArgb(190, 202, 220) })
    $cornerClose.Add_Click({ $statusForm.Close() })
    $statusForm.Controls.Add($cornerClose)

    $statusText = @"
Version: $N8HotkeysVersion
Log: $LogFile
Settings: $SettingsFile
Config: $ConfigRoot

BF6 detection mode:
Mode: foreground-window detection
App/system hotkeys: blocked while BF6 is foreground
Marker hotkeys: BF6 foreground only

Settings load:
Last loaded: $lastLoaded
Result: $settingsState
Message: $($script:lastSettingsLoadMessage)

Current UI:
Menu width: $script:N8MenuWidth
Icon size: $script:N8MenuIconSize
Text size: $script:N8MenuTextSize
Show images: $script:N8ShowImages
Custom paint: $script:N8UseCustomPaint

Current settings:
Marker volume: $script:MarkerSoundVolumePercent%
Audio folder: $script:AudioRoot
Marker file: $script:MarkerFile
"@

    $body = New-Object System.Windows.Forms.Label
    $body.Left = 18
    $body.Top = 78
    $body.Width = $statusForm.Width - 36
    $body.Height = 360
    $body.Text = $statusText
    $body.ForeColor = [System.Drawing.Color]::FromArgb(228, 234, 244)
    $body.BackColor = [System.Drawing.Color]::Transparent
    $body.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Regular)
    $statusForm.Controls.Add($body)

    $closeButton = New-Object System.Windows.Forms.Button
    $closeButton.Text = "Close"
    $closeButton.Left = $statusForm.Width - 102
    $closeButton.Top = 472
    $closeButton.Width = 78
    $closeButton.Height = 28
    $closeButton.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $closeButton.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(72, 166, 255)
    $closeButton.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(42, 62, 96)
    $closeButton.BackColor = [System.Drawing.Color]::FromArgb(22, 34, 58)
    $closeButton.ForeColor = [System.Drawing.Color]::White
    $closeButton.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9, [System.Drawing.FontStyle]::Bold)
    $closeButton.Add_Click({ $statusForm.Close() })
    $statusForm.Controls.Add($closeButton)

    $statusForm.Add_FormClosed({
        param($sender, $eventArgs)
        foreach ($control in $sender.Controls) {
            if ($control -is [System.Windows.Forms.PictureBox] -and $control.Image) {
                $control.Image.Dispose()
                $control.Image = $null
            }
        }
    })

    $statusForm.ShowDialog() | Out-Null
}

function Test-MarkerSound {
    Write-Log "Marker sound test requested"
    Play-MarkerConfirmation "normal"
}

function Show-N8SettingsPanel {
    $lastLoaded = if ($script:lastSettingsReload -and $script:lastSettingsReload -ne [datetime]::MinValue) {
        $script:lastSettingsReload.ToString("yyyy-MM-dd HH:mm:ss")
    } else {
        "Never"
    }
    $settingsState = if ($script:lastSettingsLoadOk) { "Config healthy" } else { "Config error" }
    $statusColor = if ($script:lastSettingsLoadOk) { [System.Drawing.Color]::FromArgb(85, 220, 156) } else { [System.Drawing.Color]::FromArgb(255, 86, 101) }

    Write-Log "Settings panel opened"

    $settingsForm = New-Object System.Windows.Forms.Form
    $settingsForm.Text = "N8 Hotkeys Settings"
    $settingsForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $settingsForm.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $settingsForm.ShowInTaskbar = $false
    $settingsForm.TopMost = $true
    $settingsForm.Width = 430
    $settingsForm.Height = 456
    $settingsForm.BackColor = [System.Drawing.Color]::FromArgb(11, 17, 31)
    Enable-N8DoubleBuffer $settingsForm
    Set-N8RoundedRegion $settingsForm 18
    $settingsForm.SuspendLayout()

    if ($script:N8UseCustomPaint) {
        $settingsForm.Add_Paint({
            param($sender, $eventArgs)
            $graphics = $eventArgs.Graphics
            $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $bounds = New-Object System.Drawing.Rectangle 0, 0, ($sender.Width - 1), ($sender.Height - 1)
            $path = New-N8RoundedRectanglePath $bounds 18
            $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
                $bounds,
                [System.Drawing.Color]::FromArgb(16, 26, 48),
                [System.Drawing.Color]::FromArgb(5, 10, 22),
                [System.Drawing.Drawing2D.LinearGradientMode]::ForwardDiagonal
            )
            $graphics.FillPath($brush, $path)
            $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(150, 52, 139, 255)), 1.6
            $graphics.DrawPath($pen, $path)
            $pen.Dispose()
            $brush.Dispose()
            $path.Dispose()
        })
    }

    $logo = New-N8PictureBox $MenuLogoFile 18 18 36
    if ($logo) {
        Set-N8RoundedRegion $logo 10
        $settingsForm.Controls.Add($logo)
    }

    $title = New-Object System.Windows.Forms.Label
    $title.Text = "Settings"
    $title.Left = if ($logo) { 66 } else { 18 }
    $title.Top = 16
    $title.Width = 220
    $title.Height = 28
    $title.ForeColor = [System.Drawing.Color]::White
    $title.BackColor = [System.Drawing.Color]::Transparent
    $title.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
    $settingsForm.Controls.Add($title)

    $cornerClose = New-Object System.Windows.Forms.Label
    $cornerClose.Text = "X"
    $cornerClose.Left = $settingsForm.Width - 42
    $cornerClose.Top = 14
    $cornerClose.Width = 24
    $cornerClose.Height = 24
    $cornerClose.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $cornerClose.ForeColor = [System.Drawing.Color]::FromArgb(190, 202, 220)
    $cornerClose.BackColor = [System.Drawing.Color]::Transparent
    $cornerClose.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 10, [System.Drawing.FontStyle]::Bold)
    $cornerClose.Cursor = [System.Windows.Forms.Cursors]::Hand
    $cornerClose.Add_MouseEnter({ $cornerClose.ForeColor = [System.Drawing.Color]::FromArgb(255, 86, 101) })
    $cornerClose.Add_MouseLeave({ $cornerClose.ForeColor = [System.Drawing.Color]::FromArgb(190, 202, 220) })
    $cornerClose.Add_Click({ $settingsForm.Close() })
    $settingsForm.Controls.Add($cornerClose)

    $healthIcon = New-N8PictureBox $MenuStatusIcon ($title.Left + 1) 49 12
    if ($healthIcon) { $settingsForm.Controls.Add($healthIcon) }

    $health = New-Object System.Windows.Forms.Label
    $health.Text = "$settingsState - loaded $lastLoaded"
    $health.Left = $title.Left + 18
    $health.Top = 44
    $health.Width = $settingsForm.Width - $health.Left - 24
    $health.Height = 20
    $health.ForeColor = $statusColor
    $health.BackColor = [System.Drawing.Color]::Transparent
    $health.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9, [System.Drawing.FontStyle]::Bold)
    $settingsForm.Controls.Add($health)

    Add-N8Separator -MenuForm $settingsForm -Top 76 -WidthOverride ($settingsForm.Width - 36) -LeftOverride 18

    $actionWidth = $settingsForm.Width - 36
    New-N8MenuRow -MenuForm $settingsForm -Text "Open settings.json" -Top 90 -Action { Open-N8Settings } -IconPath $MenuSettingsIcon -KeepOpen $true -RowWidth $actionWidth -RowLeft 18
    New-N8MenuRow -MenuForm $settingsForm -Text "Open Config Folder" -Top 124 -Action { Open-N8Path $ConfigRoot } -IconPath $MenuFolderIcon -KeepOpen $true -RowWidth $actionWidth -RowLeft 18
    New-N8MenuRow -MenuForm $settingsForm -Text "Open README" -Top 158 -Action { Open-N8Readme } -IconPath $MenuReadmeIcon -KeepOpen $true -RowWidth $actionWidth -RowLeft 18
    New-N8MenuRow -MenuForm $settingsForm -Text "Open Hotkey Log" -Top 192 -Action { Open-N8File $LogFile } -IconPath $MenuFileIcon -KeepOpen $true -RowWidth $actionWidth -RowLeft 18
    New-N8MenuRow -MenuForm $settingsForm -Text "Open Audio Folder" -Top 226 -Action { Open-N8Path $script:AudioRoot } -IconPath $MenuFolderIcon -KeepOpen $true -RowWidth $actionWidth -RowLeft 18

    Add-N8Separator -MenuForm $settingsForm -Top 270 -WidthOverride ($settingsForm.Width - 36) -LeftOverride 18

    New-N8MenuRow -MenuForm $settingsForm -Text "Test Marker Sound" -Top 284 -Action { Test-MarkerSound } -IconPath $MenuSpeakerIcon -KeepOpen $true -RowWidth $actionWidth -RowLeft 18
    New-N8MenuRow -MenuForm $settingsForm -Text "Reset UI Defaults" -Top 318 -Action { Reset-N8UiDefaults } -IconPath $MenuUiReloadIcon -KeepOpen $true -RowWidth $actionWidth -RowLeft 18

    $summary = New-Object System.Windows.Forms.Label
    $summary.Text = "Volume $script:MarkerSoundVolumePercent%  |  Menu $script:N8MenuWidth / $script:N8MenuIconSize / $script:N8MenuTextSize  |  Images $script:N8ShowImages  |  Paint $script:N8UseCustomPaint"
    $summary.Left = 22
    $summary.Top = 366
    $summary.Width = $settingsForm.Width - 44
    $summary.Height = 22
    $summary.ForeColor = [System.Drawing.Color]::FromArgb(155, 172, 198)
    $summary.BackColor = [System.Drawing.Color]::Transparent
    $summary.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Regular)
    $settingsForm.Controls.Add($summary)

    $closeButton = New-Object System.Windows.Forms.Button
    $closeButton.Text = "Close"
    $closeButton.Left = $settingsForm.Width - 102
    $closeButton.Top = 410
    $closeButton.Width = 78
    $closeButton.Height = 28
    $closeButton.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $closeButton.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(72, 166, 255)
    $closeButton.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(42, 62, 96)
    $closeButton.BackColor = [System.Drawing.Color]::FromArgb(22, 34, 58)
    $closeButton.ForeColor = [System.Drawing.Color]::White
    $closeButton.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9, [System.Drawing.FontStyle]::Bold)
    $closeButton.Add_Click({ $settingsForm.Close() })
    $settingsForm.Controls.Add($closeButton)

    $settingsForm.Add_FormClosed({
        param($sender, $eventArgs)
        $stack = New-Object System.Collections.Stack
        foreach ($control in $sender.Controls) { $stack.Push($control) }
        while ($stack.Count -gt 0) {
            $control = $stack.Pop()
            if ($control -is [System.Windows.Forms.PictureBox] -and $control.Image) {
                $control.Image.Dispose()
                $control.Image = $null
            }
            foreach ($child in $control.Controls) {
                $stack.Push($child)
            }
        }
    })

    $settingsForm.ResumeLayout($false)
    $settingsForm.ShowDialog() | Out-Null
}

function Restart-N8Hotkeys {
    try {
        $scriptPath = Join-Path $ScriptRoot "n8hotkeys.ps1"
        $escapedScriptPath = $scriptPath.Replace("'", "''")
        $escapedLogPath = $LogFile.Replace("'", "''")
        $restartCommand = @"
Start-Sleep -Milliseconds 800
`$scriptPath = '$escapedScriptPath'
`$logPath = '$escapedLogPath'
`$started = Start-Process powershell -WindowStyle Hidden -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',`$scriptPath) -PassThru
Start-Sleep -Seconds 2
`$escaped = [regex]::Escape(`$scriptPath)
`$running = Get-CimInstance Win32_Process | Where-Object { `$_.Name -like 'powershell*' -and `$_.ProcessId -eq `$started.Id -and `$_.CommandLine -match `$escaped }
`$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
if (`$running) {
    Add-Content -LiteralPath `$logPath -Value "[`$stamp] [INFO] Restart handoff verified: pid=`$(`$started.Id)" -Encoding UTF8
} else {
    Add-Content -LiteralPath `$logPath -Value "[`$stamp] [ERROR] Restart handoff could not verify new listener: pid=`$(`$started.Id)" -Encoding UTF8
}
"@
        Write-Log "Restart requested from tray menu"
        Start-Process powershell -WindowStyle Hidden -ArgumentList @(
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-Command",
            $restartCommand
        )
        $form.Close()
    } catch {
        Write-Log "Failed to restart N8 Hotkeys: $($_.Exception.Message)" "ERROR"
    }
}

function New-N8RoundedRectanglePath {
    param(
        [System.Drawing.Rectangle]$Bounds,
        [int]$Radius
    )

    $diameter = $Radius * 2
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc($Bounds.Left, $Bounds.Top, $diameter, $diameter, 180, 90)
    $path.AddArc($Bounds.Right - $diameter, $Bounds.Top, $diameter, $diameter, 270, 90)
    $path.AddArc($Bounds.Right - $diameter, $Bounds.Bottom - $diameter, $diameter, $diameter, 0, 90)
    $path.AddArc($Bounds.Left, $Bounds.Bottom - $diameter, $diameter, $diameter, 90, 90)
    $path.CloseFigure()
    return $path
}

function Set-N8RoundedRegion {
    param(
        [System.Windows.Forms.Control]$Control,
        [int]$Radius
    )

    $bounds = New-Object System.Drawing.Rectangle 0, 0, $Control.Width, $Control.Height
    $path = New-N8RoundedRectanglePath $bounds $Radius
    $Control.Region = New-Object System.Drawing.Region $path
    $path.Dispose()
}

function Enable-N8DoubleBuffer {
    param([System.Windows.Forms.Control]$Control)

    try {
        $property = [System.Windows.Forms.Control].GetProperty(
            "DoubleBuffered",
            [System.Reflection.BindingFlags] "NonPublic, Instance"
        )
        $property.SetValue($Control, $true, $null)
    } catch {
        Write-Log "Failed to enable double buffering: $($_.Exception.Message)" "WARN"
    }
}

function Get-N8MenuImage {
    param([string]$Path)

    if (!(Test-Path $Path)) { return $null }

    try {
        $source = [System.Drawing.Image]::FromFile($Path)
        $copy = New-Object System.Drawing.Bitmap $source
        $source.Dispose()
        return $copy
    } catch {
        Write-Log "Failed to load menu image '$Path': $($_.Exception.Message)" "ERROR"
        return $null
    }
}

function New-N8PictureBox {
    param(
        [string]$Path,
        [int]$Left,
        [int]$Top,
        [int]$Size
    )

    if ($script:N8ShowImages -eq $false) { return $null }

    $image = Get-N8MenuImage $Path
    if (!$image) { return $null }

    $box = New-Object System.Windows.Forms.PictureBox
    $box.Left = $Left
    $box.Top = $Top
    $box.Width = $Size
    $box.Height = $Size
    $box.BackColor = [System.Drawing.Color]::Transparent
    $box.SizeMode = [System.Windows.Forms.PictureBoxSizeMode]::Zoom
    $box.Image = $image
    return $box
}

function Set-N8CustomTrayStatus {
    param(
        [string]$Text,
        [System.Drawing.Color]$Color
    )

    if ($script:customTrayStatusDot -and -not $script:customTrayStatusDot.IsDisposed) {
        $script:customTrayStatusDot.BackColor = $Color
        $script:customTrayStatusDot.Invalidate()
    }
    if ($script:customTrayStatusLabel -and -not $script:customTrayStatusLabel.IsDisposed) {
        $script:customTrayStatusLabel.Text = $Text
        $script:customTrayStatusLabel.ForeColor = $Color
        $script:customTrayStatusLabel.Invalidate()
    }
    if ($script:customTrayMenu -and -not $script:customTrayMenu.IsDisposed) {
        $script:customTrayMenu.Refresh()
    }
}

function New-N8MenuRow {
    param(
        [System.Windows.Forms.Form]$MenuForm,
        [string]$Text,
        [int]$Top,
        [scriptblock]$Action,
        [System.Drawing.Color]$TextColor = [System.Drawing.Color]::FromArgb(242, 244, 248),
        [string]$IconPath = $null,
        [bool]$KeepOpen = $false,
        [int]$RowWidth = 0,
        [int]$RowLeft = 12
    )

    $effectiveWidth = if ($RowWidth -gt 0) { $RowWidth } else { $script:N8MenuWidth - 24 }

    $panel = New-Object System.Windows.Forms.Panel
    $panel.Left = $RowLeft
    $panel.Top = $Top
    $panel.Width = $effectiveWidth
    $panel.Height = 32
    $panel.BackColor = [System.Drawing.Color]::Transparent
    $panel.Cursor = [System.Windows.Forms.Cursors]::Hand
    Enable-N8DoubleBuffer $panel
    Set-N8RoundedRegion $panel 9

    $icon = $null
    if ($IconPath) {
        $iconTop = [int](($panel.Height - $script:N8MenuIconSize) / 2)
        $icon = New-N8PictureBox $IconPath 10 $iconTop $script:N8MenuIconSize
        if ($icon) {
            $icon.Cursor = [System.Windows.Forms.Cursors]::Hand
            $panel.Controls.Add($icon)
        }
    }

    $label = New-Object System.Windows.Forms.Label
    $label.Text = $Text
    $label.Left = if ($icon) { 28 + $script:N8MenuIconSize } else { 10 }
    $label.Top = 6
    $label.Width = $panel.Width - $label.Left - 10
    $label.Height = 22
    $label.ForeColor = $TextColor
    $label.BackColor = [System.Drawing.Color]::Transparent
    $label.Font = New-Object System.Drawing.Font("Segoe UI Semibold", $script:N8MenuTextSize, [System.Drawing.FontStyle]::Bold)
    $label.Cursor = [System.Windows.Forms.Cursors]::Hand

    $enter = {
        param($sender, $eventArgs)
        $row = if ($sender -is [System.Windows.Forms.Label] -or $sender -is [System.Windows.Forms.PictureBox]) { $sender.Parent } else { $sender }
        $row.BackColor = [System.Drawing.Color]::FromArgb(48, 68, 102)
    }
    $leave = {
        param($sender, $eventArgs)
        $row = if ($sender -is [System.Windows.Forms.Label] -or $sender -is [System.Windows.Forms.PictureBox]) { $sender.Parent } else { $sender }
        if (!$row.ClientRectangle.Contains($row.PointToClient([System.Windows.Forms.Cursor]::Position))) {
            $row.BackColor = [System.Drawing.Color]::Transparent
        }
    }
    $owner = $MenuForm
    $rowAction = $Action.GetNewClosure()
    $click = {
        param($sender, $eventArgs)
        if (!$KeepOpen) {
            if ($owner -eq $script:customTrayMenu) {
                Hide-N8CustomTrayMenu
            } else {
                $owner.Hide()
            }
        }
        & $rowAction
    }.GetNewClosure()

    $panel.Add_MouseEnter($enter)
    $panel.Add_MouseLeave($leave)
    $panel.Add_Click($click)
    $label.Add_MouseEnter($enter)
    $label.Add_MouseLeave($leave)
    $label.Add_Click($click)
    if ($icon) {
        $icon.Add_MouseEnter($enter)
        $icon.Add_MouseLeave($leave)
        $icon.Add_Click($click)
    }

    $panel.Controls.Add($label)
    $MenuForm.Controls.Add($panel)
}

function Add-N8Separator {
    param(
        [System.Windows.Forms.Form]$MenuForm,
        [int]$Top,
        [int]$WidthOverride = 0,
        [int]$LeftOverride = 14
    )

    $line = New-Object System.Windows.Forms.Panel
    $line.Left = $LeftOverride
    $line.Top = $Top
    $line.Width = if ($WidthOverride -gt 0) { $WidthOverride } else { $script:N8MenuWidth - 28 }
    $line.Height = 1
    $line.BackColor = [System.Drawing.Color]::FromArgb(50, 64, 88)
    $MenuForm.Controls.Add($line)
}

function Set-N8CustomTrayMenuLocation {
    param([System.Windows.Forms.Form]$MenuForm)

    $cursor = [System.Windows.Forms.Cursor]::Position
    $screen = [System.Windows.Forms.Screen]::FromPoint($cursor).WorkingArea
    $left = [Math]::Min([Math]::Max($cursor.X - $MenuForm.Width + 16, $screen.Left), $screen.Right - $MenuForm.Width)
    $top = [Math]::Min([Math]::Max($cursor.Y - $MenuForm.Height + 16, $screen.Top), $screen.Bottom - $MenuForm.Height)
    $MenuForm.Location = New-Object System.Drawing.Point($left, $top)
}

function Hide-N8FormOffscreen {
    param([System.Windows.Forms.Form]$MenuForm)

    $MenuForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $MenuForm.Location = New-Object System.Drawing.Point -32000, -32000
}

function Hide-N8CustomTrayMenu {
    if ($script:customTrayMenu -and -not $script:customTrayMenu.IsDisposed) {
        Hide-N8FormOffscreen $script:customTrayMenu
    }
}

function Show-N8FormWhenPaintReady {
    param([System.Windows.Forms.Form]$MenuForm)

    $handler = $null
    $handler = {
        param($sender, $eventArgs)
        $sender.Remove_Shown($handler)
        $sender.BeginInvoke([System.Action]{
            Set-N8CustomTrayMenuLocation $sender
            $sender.Activate()
        }) | Out-Null
    }.GetNewClosure()

    Hide-N8FormOffscreen $MenuForm
    $MenuForm.Add_Shown($handler)
    $MenuForm.Show()
}

function Reset-N8CustomTrayMenu {
    if ($script:customTrayMenu -and -not $script:customTrayMenu.IsDisposed) {
        $script:customTrayMenu.Close()
    }
    $script:customTrayMenu = $null
    $script:customTrayStatusDot = $null
    $script:customTrayStatusLabel = $null
}

function Show-N8CustomTrayMenu {
    if ($script:customTrayMenu -and -not $script:customTrayMenu.IsDisposed) {
        Set-N8CustomTrayMenuLocation $script:customTrayMenu
        if (-not $script:customTrayMenu.Visible) { $script:customTrayMenu.Show() }
        $script:customTrayMenu.Activate()
        return
    }

    $menu = New-Object System.Windows.Forms.Form
    $script:customTrayMenu = $menu
    $menu.Text = "N8 Hotkeys"
    $menu.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $menu.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $menu.ShowInTaskbar = $false
    $menu.TopMost = $true
    $menu.Width = $script:N8MenuWidth
    $menu.Height = 366
    $menu.BackColor = [System.Drawing.Color]::FromArgb(11, 17, 31)
    $menu.Padding = New-Object System.Windows.Forms.Padding(1)
    Enable-N8DoubleBuffer $menu
    Set-N8RoundedRegion $menu 18
    $menu.SuspendLayout()

    if ($script:N8UseCustomPaint) {
        $menu.Add_Paint({
            param($sender, $eventArgs)
            $graphics = $eventArgs.Graphics
            $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

            $bounds = New-Object System.Drawing.Rectangle 0, 0, ($sender.Width - 1), ($sender.Height - 1)
            $path = New-N8RoundedRectanglePath $bounds 18
            $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
                $bounds,
                [System.Drawing.Color]::FromArgb(16, 26, 48),
                [System.Drawing.Color]::FromArgb(5, 10, 22),
                [System.Drawing.Drawing2D.LinearGradientMode]::ForwardDiagonal
            )
            $graphics.FillPath($brush, $path)

            $glowPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(150, 52, 139, 255)), 1.6
            $graphics.DrawPath($glowPen, $path)

            $innerBounds = New-Object System.Drawing.Rectangle 1, 1, ($sender.Width - 3), ($sender.Height - 3)
            $innerPath = New-N8RoundedRectanglePath $innerBounds 16
            $innerPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(72, 115, 144, 190)), 1
            $graphics.DrawPath($innerPen, $innerPath)

            $innerPen.Dispose()
            $innerPath.Dispose()
            $glowPen.Dispose()
            $brush.Dispose()
            $path.Dispose()
        })
    }

    Set-N8CustomTrayMenuLocation $menu

    $logo = New-N8PictureBox $MenuLogoFile 15 18 36
    if ($logo) {
        Set-N8RoundedRegion $logo 10
        $menu.Controls.Add($logo)
    }

    $title = New-Object System.Windows.Forms.Label
    $title.Text = "N8 Hotkeys"
    $title.Left = if ($logo) { 62 } else { 16 }
    $title.Top = 15
    $title.Width = $menu.Width - $title.Left - 14
    $title.Height = 28
    $title.ForeColor = [System.Drawing.Color]::White
    $title.BackColor = [System.Drawing.Color]::Transparent
    $title.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
    $menu.Controls.Add($title)

    $statusDot = New-Object System.Windows.Forms.Panel
    $statusDot.Left = if ($logo) { 64 } else { 18 }
    $statusDot.Top = 49
    $statusDot.Width = 8
    $statusDot.Height = 8
    $statusDot.BackColor = [System.Drawing.Color]::FromArgb(85, 220, 156)
    Set-N8RoundedRegion $statusDot 4
    $menu.Controls.Add($statusDot)

    $status = New-Object System.Windows.Forms.Label
    $status.Text = "Running"
    $status.Left = if ($logo) { 78 } else { 32 }
    $status.Top = 43
    $status.Width = $menu.Width - $status.Left - 14
    $status.Height = 20
    $status.ForeColor = [System.Drawing.Color]::FromArgb(85, 220, 156)
    $status.BackColor = [System.Drawing.Color]::Transparent
    $status.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 10.5, [System.Drawing.FontStyle]::Bold)
    $menu.Controls.Add($status)
    $script:customTrayStatusDot = $statusDot
    $script:customTrayStatusLabel = $status

    Add-N8Separator $menu 70
    New-N8MenuRow -MenuForm $menu -Text "View Hotkey Log" -Top 78 -Action { Open-N8File $LogFile } -IconPath $MenuFileIcon
    New-N8MenuRow -MenuForm $menu -Text "Open App Folder" -Top 112 -Action { Open-N8Path $ScriptRoot } -IconPath $MenuFolderIcon
    New-N8MenuRow -MenuForm $menu -Text "Settings" -Top 146 -Action { Show-N8SettingsPanel } -IconPath $MenuSettingsIcon
    New-N8MenuRow -MenuForm $menu -Text "Status" -Top 180 -Action { Show-N8Status } -IconPath $MenuStatusIcon
    Add-N8Separator $menu 220
    New-N8MenuRow -MenuForm $menu -Text "Reload Config" -Top 232 -Action { Reload-N8Settings "custom tray" } -TextColor ([System.Drawing.Color]::FromArgb(72, 166, 255)) -IconPath $MenuReloadIcon
    New-N8MenuRow -MenuForm $menu -Text "Restart App" -Top 266 -Action { Set-N8CustomTrayStatus "Restarting" ([System.Drawing.Color]::FromArgb(255, 184, 62)); [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 350; Restart-N8Hotkeys } -TextColor ([System.Drawing.Color]::FromArgb(255, 184, 62)) -IconPath $MenuRestartIcon -KeepOpen $true
    Add-N8Separator $menu 306
    New-N8MenuRow -MenuForm $menu -Text "Exit N8 Hotkeys" -Top 318 -Action { Write-Log "Exit requested from custom tray menu"; $form.Close() } -TextColor ([System.Drawing.Color]::FromArgb(255, 86, 101)) -IconPath $MenuPowerIcon

    $menu.Add_Deactivate({
        param($sender, $eventArgs)
        Hide-N8CustomTrayMenu
    })
    $menu.Add_FormClosed({
        param($sender, $eventArgs)
        $stack = New-Object System.Collections.Stack
        foreach ($control in $sender.Controls) { $stack.Push($control) }
        while ($stack.Count -gt 0) {
            $control = $stack.Pop()
            if ($control -is [System.Windows.Forms.PictureBox] -and $control.Image) {
                $control.Image.Dispose()
                $control.Image = $null
            }
            foreach ($child in $control.Controls) {
                $stack.Push($child)
            }
        }
        $script:customTrayStatusDot = $null
        $script:customTrayStatusLabel = $null
    })
    $menu.ResumeLayout($false)
    Show-N8FormWhenPaintReady $menu
}

function Get-N8TrayIcon {
    try {
        if (Test-Path $TrayIconFile) {
            Write-Log "Using custom tray icon: $TrayIconFile"
            return New-Object System.Drawing.Icon $TrayIconFile
        }
    } catch {
        Write-Log "Failed to load custom tray icon '$TrayIconFile': $($_.Exception.Message)" "ERROR"
    }

    return [System.Drawing.SystemIcons]::Application
}

function Get-WindowsNotifyGenericSound {
    try {
        $configured = (Get-ItemProperty -LiteralPath $WindowsNotifyGenericSoundKey -ErrorAction Stop)."(default)"
        if ($configured -and (Test-Path $configured)) { return $configured }
    } catch {
        Write-Log "Failed to read Windows Notify System Generic sound setting: $($_.Exception.Message)" "ERROR"
    }

    $defaultSound = Join-Path $env:WINDIR "media\Windows Notify System Generic.wav"
    if (Test-Path $defaultSound) { return $defaultSound }

    return $null
}

function Resolve-FirstExistingFile {
    param([string[]]$Paths)

    foreach ($path in $Paths) {
        if ($path -and (Test-Path $path)) { return $path }
    }

    return $null
}

function Get-MarkerSoundVolume {
    $volume = [double]$MarkerSoundVolumePercent / 100
    if ($volume -lt 0) { return 0.0 }
    if ($volume -gt 1) { return 1.0 }
    return $volume
}

function Play-N8SoundFile {
    param([string]$Path)

    $extension = [System.IO.Path]::GetExtension($Path).ToLowerInvariant()
    if ($extension -eq ".wav" -or $extension -eq ".mp3") {
        $player = New-Object System.Windows.Media.MediaPlayer
        $player.Open([Uri]$Path)
        $player.Volume = Get-MarkerSoundVolume
        $player.Play()

        $script:markerMediaPlayers += $player
        while ($script:markerMediaPlayers.Count -gt 10) {
            try { $script:markerMediaPlayers[0].Close() } catch {}
            $script:markerMediaPlayers = @($script:markerMediaPlayers[1..($script:markerMediaPlayers.Count - 1)])
        }
        return
    }

    throw "Unsupported marker sound file type: $extension"
}

function Play-MarkerConfirmation {
    param([string]$Label)

    try {
        $soundPath = $null
        if ($Label -eq "normal") {
            $soundPath = Resolve-FirstExistingFile $NormalMarkerSoundFiles
        } elseif ($Label -eq "big") {
            $soundPath = Resolve-FirstExistingFile $BigMarkerSoundFiles
        }

        if (-not $soundPath) {
            $soundPath = Resolve-FirstExistingFile $MarkerSoundFiles
        }

        if (-not $soundPath) {
            $soundPath = Get-WindowsNotifyGenericSound
        }

        if ($soundPath) {
            Play-N8SoundFile $soundPath
            Write-Log "Marker confirmation sound played: label=$Label sound=$soundPath"
        } else {
            [System.Media.SystemSounds]::Beep.Play()
            Write-Log "Marker confirmation sound final fallback beep: label=$Label"
        }
    } catch {
        Write-Log "Failed to play marker confirmation sound: $($_.Exception.Message)" "ERROR"
        try { [System.Media.SystemSounds]::Beep.Play() } catch {}
    }
}

function Focus-WindowHandle {
    param([IntPtr]$WindowHandle)

    if ([HotkeyForm]::IsIconic($WindowHandle)) { [HotkeyForm]::ShowWindow($WindowHandle, 9) | Out-Null }
    [HotkeyForm]::SetForegroundWindow($WindowHandle) | Out-Null
}

# Bring app to front, or launch it if not running.
# If $MinimizeIfFocused = $true and the app is already the active window, minimize it instead.
function Focus-OrLaunch {
    param(
        [string]$ProcessName,
        [string]$LaunchPath,
        [string]$LaunchArgs = "",
        [string]$WorkingDir = "",
        [bool]$MinimizeIfFocused = $false,
        [bool]$CloseIfFocused = $false
    )
    $windows = @([HotkeyForm]::GetTopLevelWindowsForProcess($ProcessName))

    if ($windows.Count -gt 0) {
        $hwnd = $windows[0]
        $fg   = [HotkeyForm]::GetForegroundWindow()

        if ($fg -eq $hwnd) {
            if ($CloseIfFocused) {
                if (-not [HotkeyForm]::PostMessage($hwnd, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)) {
                    [HotkeyForm]::ShowWindow($hwnd, 6) | Out-Null
                }
            }
            elseif ($MinimizeIfFocused) { [HotkeyForm]::ShowWindow($hwnd, 6) | Out-Null }  # SW_MINIMIZE
        } else {
            Focus-WindowHandle $hwnd
        }
    } else {
        $startArgs = @{ FilePath = $LaunchPath }
        if ($LaunchArgs) { $startArgs.ArgumentList = $LaunchArgs }
        if ($WorkingDir) { $startArgs.WorkingDirectory = $WorkingDir }
        Start-Process @startArgs
    }
}

# Open app windows in a predictable cycle. Optionally minimize when the cycle reaches the end.
function Cycle-WindowsOrLaunch {
    param(
        [string]$CycleKey,
        [string]$ProcessName,
        [string]$LaunchPath,
        [string]$LaunchArgs = "",
        [bool]$MinimizeAtEnd = $false
    )

    $windows = @([HotkeyForm]::GetTopLevelWindowsForProcess($ProcessName))

    if ($windows.Count -eq 0) {
        $startArgs = @{ FilePath = $LaunchPath }
        if ($LaunchArgs) { $startArgs.ArgumentList = $LaunchArgs }
        Start-Process @startArgs
        $script:windowCycles.Remove($CycleKey)
        return
    }

    $fg = [HotkeyForm]::GetForegroundWindow()
    $currentIndex = -1
    for ($i = 0; $i -lt $windows.Count; $i++) {
        if ($windows[$i] -eq $fg) { $currentIndex = $i; break }
    }

    if ($currentIndex -ge 0) {
        if ($MinimizeAtEnd -and $currentIndex -eq ($windows.Count - 1)) {
            [HotkeyForm]::ShowWindow($windows[$currentIndex], 6) | Out-Null  # SW_MINIMIZE
            $script:windowCycles.Remove($CycleKey)
            return
        }

        $nextIndex = ($currentIndex + 1) % $windows.Count
    } else {
        $lastIndex = -1
        if ($script:windowCycles.ContainsKey($CycleKey)) {
            $lastHandle = [int64]$script:windowCycles[$CycleKey]
            for ($i = 0; $i -lt $windows.Count; $i++) {
                if ($windows[$i].ToInt64() -eq $lastHandle) { $lastIndex = $i; break }
            }
        }

        $nextIndex = if ($lastIndex -ge 0) { ($lastIndex + 1) % $windows.Count } else { 0 }
    }

    $nextHwnd = $windows[$nextIndex]
    $script:windowCycles[$CycleKey] = $nextHwnd.ToInt64()

    Focus-WindowHandle $nextHwnd
}

function Open-OrCycleTerminal {
    $windows = @([HotkeyForm]::GetTopLevelWindowsForProcess("WindowsTerminal"))

    if ($windows.Count -eq 0) {
        Start-Process "wt.exe" -ArgumentList "-p Ubuntu"
        $script:terminalCycleDirection = "show"
        $script:terminalCycleIndex = 0
        Write-Log "Terminal cycle reset: launched new terminal"
        return
    }

    if ($script:terminalCycleDirection -ne "hide") {
        $script:terminalCycleDirection = "show"
    }

    if ($script:terminalCycleDirection -eq "show") {
        if ($script:terminalCycleIndex -lt 0 -or $script:terminalCycleIndex -ge $windows.Count) {
            $script:terminalCycleIndex = 0
        }

        Focus-WindowHandle $windows[$script:terminalCycleIndex]

        if ($script:terminalCycleIndex -ge ($windows.Count - 1)) {
            $script:terminalCycleDirection = "hide"
            $script:terminalCycleIndex = $windows.Count - 1
        } else {
            $script:terminalCycleIndex++
        }

        return
    }

    if ($script:terminalCycleIndex -lt 0) {
        $script:terminalCycleDirection = "show"
        $script:terminalCycleIndex = 0
        Focus-WindowHandle $windows[0]
        if ($windows.Count -gt 1) { $script:terminalCycleIndex = 1 }
        return
    }

    if ($script:terminalCycleIndex -ge $windows.Count) {
        $script:terminalCycleIndex = $windows.Count - 1
    }

    [HotkeyForm]::ShowWindow($windows[$script:terminalCycleIndex], 6) | Out-Null  # SW_MINIMIZE

    if ($script:terminalCycleIndex -le 0) {
        $script:terminalCycleDirection = "show"
        $script:terminalCycleIndex = 0
    } else {
        $script:terminalCycleIndex--
    }
}

function Open-OrCycleChrome {
    Cycle-WindowsOrLaunch `
        -CycleKey "chrome" `
        -ProcessName "chrome" `
        -LaunchPath "chrome" `
        -MinimizeAtEnd $false
}

function Focus-Battlefield {
    $windows = @([HotkeyForm]::GetTopLevelWindowsForProcess($BattlefieldProcess))

    if ($windows.Count -eq 0) {
        Write-Log "BF6 focus requested but process/window was not found"
        return
    }

    $foreground = [HotkeyForm]::GetForegroundWindow()
    foreach ($window in $windows) {
        if ($window -eq $foreground) {
            Write-Log "BF6 focus requested but BF6 is already foreground"
            return
        }
    }

    Focus-WindowHandle $windows[0]
    Write-Log "BF6 focus requested: brought window forward"
}

function Write-Marker {
    param([string]$Label, [int]$PreRoll, [int]$PostRoll)
    try {
        $entry = [PSCustomObject]@{
            wall_clock_time   = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
            label             = $Label
            pre_roll_seconds  = $PreRoll
            post_roll_seconds = $PostRoll
            note              = ""
        }
        if (!(Test-Path $IncomingPath)) { New-Item -ItemType Directory -Force -Path $IncomingPath | Out-Null }
        if (Test-Path $MarkerFile) { $entry | Export-Csv -Path $MarkerFile -Append -NoTypeInformation }
        else                       { $entry | Export-Csv -Path $MarkerFile -NoTypeInformation }

        Write-Log "Marker saved: label=$Label pre_roll=$PreRoll post_roll=$PostRoll file=$MarkerFile"
        Play-MarkerConfirmation $Label
    } catch {
        Write-Log "Failed to save marker '$Label': $($_.Exception.Message)" "ERROR"
    }
}

function Is-BattlefieldForeground {
    $windows = @([HotkeyForm]::GetTopLevelWindowsForProcess($BattlefieldProcess))
    $foreground = [HotkeyForm]::GetForegroundWindow()
    foreach ($window in $windows) {
        if ((-not [HotkeyForm]::IsIconic($window)) -and ($window -eq $foreground)) { return $true }
    }
    return $false
}

function Resolve-AudioDevice {
    param(
        [ValidateSet("Playback", "Recording")]
        [string]$Type,
        [string]$Name
    )

    $devices = @(Get-AudioDevice -List | Where-Object { $_.Type -eq $Type })
    $exact = $devices | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
    if ($exact) { return $exact }

    $partial = $devices | Where-Object { $_.Name -like "*$Name*" } | Select-Object -First 1
    if ($partial) { return $partial }

    throw "No $Type audio device matched '$Name'. Run Get-AudioDevice -List to update n8hotkeys.ps1."
}

function Set-DefaultAudioDevice {
    param($Device)

    $Device | Set-AudioDevice -DefaultOnly | Out-Null
    $Device | Set-AudioDevice -CommunicationOnly | Out-Null
}

function Toggle-AudioOutput {
    if ($AudioOutputDevices.Count -eq 0) { return }
    $script:audioOutputIndex = ($script:audioOutputIndex + 1) % $AudioOutputDevices.Count
    $name = $AudioOutputDevices[$script:audioOutputIndex]
    Write-Log "Audio toggle attempted: output -> $name"
    try {
        Set-DefaultAudioDevice (Resolve-AudioDevice -Type "Playback" -Name $name)
    } catch {
        Write-Log "Audio output toggle failed for '$name': $($_.Exception.Message)" "ERROR"
        Write-Warning $_.Exception.Message
    }
}

function Toggle-AudioInput {
    if ($AudioInputDevices.Count -eq 0) { return }
    $script:audioInputIndex = ($script:audioInputIndex + 1) % $AudioInputDevices.Count
    $name = $AudioInputDevices[$script:audioInputIndex]
    Write-Log "Audio toggle attempted: input -> $name"
    try {
        Set-DefaultAudioDevice (Resolve-AudioDevice -Type "Recording" -Name $name)
    } catch {
        Write-Log "Audio input toggle failed for '$name': $($_.Exception.Message)" "ERROR"
        Write-Warning $_.Exception.Message
    }
}

# ---- HOTKEY HANDLER ----
$blockedInBF = @($HK_OBS, $HK_CHROME, $HK_UBUNTU, $HK_DISCORD, $HK_CHATGPT, $HK_AUDIO_OUT, $HK_AUDIO_IN)
$markerHotkeys = @($HK_MARKER_NORMAL, $HK_MARKER_BIG)
$hotkeyNames = @{
    $HK_OBS           = "Ctrl+Alt+R"
    $HK_BF6           = "Ctrl+Alt+A"
    $HK_CHROME        = "Ctrl+Alt+X"
    $HK_UBUNTU        = "Ctrl+Alt+Z"
    $HK_DISCORD       = "Ctrl+Alt+D"
    $HK_CHATGPT       = "Ctrl+Alt+Q"
    $HK_AUDIO_OUT     = "Ctrl+Alt+O"
    $HK_AUDIO_IN      = "Ctrl+Alt+P"
    $HK_MARKER_NORMAL = "Ctrl+Alt+M"
    $HK_MARKER_BIG    = "Ctrl+Alt+,"
}

function Handle-Hotkey {
    param([int]$id)
    $name = if ($hotkeyNames.ContainsKey($id)) { $hotkeyNames[$id] } else { "Unknown hotkey $id" }
    Write-Log "Hotkey pressed: $name"

    $battlefieldForeground = Is-BattlefieldForeground

    if (($id -in $markerHotkeys) -and (-not $battlefieldForeground)) {
        Write-Log "Marker hotkey ignored because BF6 is not foreground: $name"
        return
    }

    if ($battlefieldForeground -and ($id -in $blockedInBF)) {
        Write-Log "Hotkey blocked because BF6 is foreground: $name"
        return
    }

    try {
        switch ($id) {
            $HK_OBS    { Focus-OrLaunch "obs64"   $OBSExe -WorkingDir $OBSWorkingDir }
            $HK_BF6    { Focus-Battlefield }
            $HK_CHROME { Open-OrCycleChrome }
            $HK_UBUNTU { Open-OrCycleTerminal }
            $HK_DISCORD {
                Focus-OrLaunch "Discord" "$env:LOCALAPPDATA\Discord\Update.exe" `
                    -LaunchArgs "--processStart Discord.exe" `
                    -CloseIfFocused $true
            }
            $HK_CHATGPT       { Start-Process "https://chatgpt.com" }
            $HK_AUDIO_OUT     { Toggle-AudioOutput }
            $HK_AUDIO_IN      { Toggle-AudioInput }
            $HK_MARKER_NORMAL { Write-Marker "normal" $NormalMarkerPreRoll  $NormalMarkerPostRoll }
            $HK_MARKER_BIG    { Write-Marker "big"    $BigMarkerPreRoll     $BigMarkerPostRoll }
        }
    } catch {
        Write-Log "Error handling hotkey '$name': $($_.Exception.Message)" "ERROR"
    }
}

# ---- BUILD FORM ----
$form = New-Object HotkeyForm
$form.Text = if ($NoTray) { "N8 Hotkeys Worker" } else { "N8 Hotkeys" }

$trayMenu = $null
$trayIcon = $null

if ($NoTray) {
    Write-Log "Hotkeys worker running without tray icon"
} else {
    $trayMenu = New-Object System.Windows.Forms.ContextMenuStrip

    $openLogItem = $trayMenu.Items.Add("Open Hotkey Log")
    $openLogItem.Add_Click({ Open-N8File $LogFile })

    $openSettingsItem = $trayMenu.Items.Add("Settings")
    $openSettingsItem.Add_Click({ Show-N8SettingsPanel })

    $statusItem = $trayMenu.Items.Add("Status / About")
    $statusItem.Add_Click({ Show-N8Status })

    $reloadSettingsItem = $trayMenu.Items.Add("Reload Settings")
    $reloadSettingsItem.Add_Click({ Reload-N8Settings "tray" })

    [void]$trayMenu.Items.Add("-")

    $restartItem = $trayMenu.Items.Add("Restart N8 Hotkeys")
    $restartItem.Add_Click({ Restart-N8Hotkeys })

    $exitItem = $trayMenu.Items.Add("Exit N8 Hotkeys")
    $exitItem.Add_Click({
        Write-Log "Exit requested from tray menu"
        $form.Close()
    })

    $trayIcon = New-Object System.Windows.Forms.NotifyIcon
    $trayIcon.Text = "N8 Hotkeys"
    $trayIcon.Icon = Get-N8TrayIcon
    $trayIcon.ContextMenuStrip = $trayMenu
    $trayIcon.Add_DoubleClick({ Open-N8Path $ScriptRoot })
    $trayIcon.Add_MouseUp({
        param($sender, $eventArgs)
        if ($eventArgs.Button -eq [System.Windows.Forms.MouseButtons]::Left) {
            Show-N8CustomTrayMenu
        }
    })
    $trayIcon.Visible = $true
}

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 50
$timer.Add_Tick({
    $id = 0
    while ($form.HotkeyQueue.TryDequeue([ref]$id)) {
        Handle-Hotkey $id
    }
})

$settingsPollTimer = New-Object System.Windows.Forms.Timer
$settingsPollTimer.Interval = 1000
$settingsPollTimer.Add_Tick({
    if (!(Test-Path $SettingsFile)) { return }
    $currentWriteTime = (Get-Item -LiteralPath $SettingsFile).LastWriteTimeUtc
    if ($currentWriteTime -ne $script:lastSettingsWriteTime) {
        $script:lastSettingsWriteTime = $currentWriteTime
        Reload-N8Settings "settings.json changed"
    }
})

$mods = $MOD_CTRL_ALT -bor $MOD_NOREPEAT
$hotkeyRegistrations = @(
    @{ Id = $HK_OBS;           Name = "Ctrl+Alt+R"; Vk = $VK_R     },
    @{ Id = $HK_BF6;           Name = "Ctrl+Alt+A"; Vk = $VK_A     },
    @{ Id = $HK_CHROME;        Name = "Ctrl+Alt+X"; Vk = $VK_X     },
    @{ Id = $HK_UBUNTU;        Name = "Ctrl+Alt+Z"; Vk = $VK_Z     },
    @{ Id = $HK_DISCORD;       Name = "Ctrl+Alt+D"; Vk = $VK_D     },
    @{ Id = $HK_CHATGPT;       Name = "Ctrl+Alt+Q"; Vk = $VK_Q     },
    @{ Id = $HK_AUDIO_OUT;     Name = "Ctrl+Alt+O"; Vk = $VK_O     },
    @{ Id = $HK_AUDIO_IN;      Name = "Ctrl+Alt+P"; Vk = $VK_P     },
    @{ Id = $HK_MARKER_NORMAL; Name = "Ctrl+Alt+M"; Vk = $VK_M     },
    @{ Id = $HK_MARKER_BIG;    Name = "Ctrl+Alt+,"; Vk = $VK_COMMA }
)

function Register-N8Hotkey {
    param(
        [IntPtr]$WindowHandle,
        [hashtable]$Registration
    )

    $ok = [HotkeyForm]::RegisterHotKey($WindowHandle, $Registration.Id, $mods, $Registration.Vk)
    if ($ok) {
        Write-Log "Hotkey registered: $($Registration.Name)"
    } else {
        $errorCode = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        $message = (New-Object ComponentModel.Win32Exception $errorCode).Message
        Write-Log "Hotkey registration failed: $($Registration.Name) ($($errorCode): $message)" "ERROR"
    }
}

$form.Add_Shown({
    Initialize-AudioState
    $hwnd = $form.Handle
    [HotkeyForm]::HideFromAltTab($hwnd)
    $form.Hide()
    foreach ($registration in $hotkeyRegistrations) {
        Register-N8Hotkey -WindowHandle $hwnd -Registration $registration
    }
    $timer.Start()
    $settingsPollTimer.Start()
})

$form.Add_FormClosing({
    $timer.Stop()
    $settingsPollTimer.Stop()
    $settingsPollTimer.Dispose()
    if (-not $NoTray) { Reset-N8CustomTrayMenu }
    $hwnd = $form.Handle
    foreach ($id in @($HK_OBS, $HK_CHROME, $HK_UBUNTU, $HK_DISCORD, $HK_CHATGPT,
                      $HK_AUDIO_OUT, $HK_AUDIO_IN, $HK_MARKER_NORMAL, $HK_MARKER_BIG, $HK_BF6)) {
        [HotkeyForm]::UnregisterHotKey($hwnd, $id) | Out-Null
    }
    if ($trayIcon) {
        $trayIcon.Visible = $false
        $trayIcon.Dispose()
    }
    if ($trayMenu) { $trayMenu.Dispose() }
    Write-Log "Hotkeys exited"
})

[System.Windows.Forms.Application]::Run($form)
