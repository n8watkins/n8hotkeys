# ======================================================
# N8 Hotkeys
# Version: 1.9.0
# Last Updated: 2026-12-07
#
# PURPOSE
#   Background Windows hotkey worker. Runs as a hidden WinForms listener that
#   you start by hand (start-n8hotkeys.bat); Traybay runs the native helper instead.
#   It has no tray icon or menu of its own.
# ======================================================
#
# HOTKEYS (all do nothing while BF6 is the foreground window)
#   Ctrl+Alt+R  = OBS: bring forward if not focused, minimize if focused,
#                 restore from the tray if hidden; does nothing if OBS is not
#                 running (OBS is started by you or N8 Commentary, never here)
#   Ctrl+Alt+X  = Open / cycle Chrome windows
#   Ctrl+Alt+Z  = Show terminals forward, then hide them backward
#                 Example: show 1, show 2, show 3, hide 3, hide 2, hide 1.
#   Ctrl+Alt+D  = Open / bring forward Discord; close the focused window to tray
#   Ctrl+Alt+Q  = Open ChatGPT
#   Ctrl+Alt+O  = Switch audio output (AudioDeviceCmdlets, never auto-installed)
#
# FILES
#   lib\N8Hotkeys.Core.ps1  bindings, audio devices, log and status file
#   logs\n8hotkeys.log      one line per event, rotated at 1 MB, 5 backups
#   logs\status.json        each hotkey as registered or failed, the audio
#                           module's state, as a Traybay contract 3 status document
#
# STOP
#   Traybay (or the helper's --stop) signals the named event Local\N8Hotkeys_StopRequest; the worker
#   unregisters its hotkeys, logs "Hotkeys exited (stop requested)" and exits.
#
# MANUAL RUN COMMAND
#   powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File "<this folder>\n8hotkeys.ps1" -NoTray
#
# VERSION NOTES
#   v1.9.0 - 2026-12-07
#            Moves to the Traybay contract 3: logs\status.json is now a
#            contract 3 status document (contract states, no extra fields,
#            a resources snapshot), and N8 Hotkeys no longer assumes it
#            at a fixed install folder. The worker is not hosted by
#            Traybay; the native helper is.
#   v1.8.0 - 2026-11-09
#            Ctrl+Alt+O reads the current output device on every press, so a
#            device changed elsewhere no longer makes a press do nothing.
#            AudioDeviceCmdlets is never installed at runtime: a missing
#            module is logged and shown in the status file. Writes
#            logs\status.json with each hotkey registered or failed. Stops
#            gracefully on the named stop event. Ctrl+Alt+R no longer
#            launches OBS, as documented. Removed Ctrl+Alt+A (focus BF6), the
#            unused settings.json and its one-second poll, and the legacy
#            standalone tray UI with its icons; -NoTray is still accepted.
#   v1.7.1 - 2026-11-09
#            The status window no longer says recording markers belong to N8
#            Clips (retired; it is no longer in the repository).
#   v1.7.0 - 2026-11-06
#            Version bump only, with N8 Commentary 0.5.0: no code changed.
#            N8 Hotkeys never registered F8; N8 Commentary owns F7 and F8.
#   v1.6.0 - 2026-11-02
#            Memory: no longer loads PresentationCore (WPF, unused) or scans
#            every module folder for AudioDeviceCmdlets at startup; the module
#            is imported on the first Ctrl+Alt+O, which also reads the current
#            output device then (the first press still switches to the other
#            one). Collects garbage and trims the working set once startup is
#            done and 30 s after a burst of hotkeys or a settings reload.
#            Fixed Ctrl+Alt+R restoring OBS from the tray: the hidden-window
#            lookup it calls (GetWindowsForProcessIncludingHidden) did not exist.
#   v1.5.7 - 2026-06-03
#            Changed Ctrl+Alt+Z terminal cycling to refocus an existing terminal
#            immediately when another app is foreground, instead of continuing a
#            stale hide step first.
#   v1.5.6 - 2026-05-30
#            Removed Ctrl+Alt+P mic input toggle hotkey.
#   v1.5.5 - 2026-05-30
#            Changed Ctrl+Alt+R (OBS) to cycle mode: bring forward if not focused,
#            minimize if focused. Do nothing if OBS is not running (prevents launching
#            a second instance). Restores from tray using GetWindowsForProcessIncludingHidden.
#   v1.5.4 - 2026-05-26 12:33:32 -07:00
#            Moved recording marker hotkey ownership to N8 Clips.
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
#
# ======================================================

param(
    # Kept for compatibility: start-n8hotkeys.bat passes it and a host can
    # find the worker by it. The worker never shows a tray icon.
    [switch]$NoTray
)

# ---- PATHS ----
$ScriptRoot = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$N8HotkeysVersion = "1.9.0"
$LogDir = Join-Path $ScriptRoot "logs"
$LogFile = Join-Path $LogDir "n8hotkeys.log"
$StatusFile = Join-Path $LogDir "status.json"
$StopEventName = "Local\N8Hotkeys_StopRequest"
$BattlefieldProcess = "bf6"

if (![System.IO.Directory]::Exists($LogDir)) { [void][System.IO.Directory]::CreateDirectory($LogDir) }

. (Join-Path $ScriptRoot "lib\N8Hotkeys.Core.ps1")

# Single-instance guard: if another N8 Hotkeys worker is already running, exit
# now so we never collide on the global hotkey registrations (error 1409).
$script:N8HotkeysMutex = New-Object System.Threading.Mutex($false, "Local\N8Hotkeys_SingleInstance")
# WaitOne throws AbandonedMutexException if a previous instance was force-killed
# (rather than exiting cleanly). That's not a conflict - it means the lock is
# now ours - so treat it as acquired instead of crashing before we register.
try {
    $gotLock = $script:N8HotkeysMutex.WaitOne(0)
} catch [System.Threading.AbandonedMutexException] {
    $gotLock = $true
    Write-Log "The previous N8 Hotkeys did not exit cleanly (abandoned lock)" "WARN"
}
if (-not $gotLock) {
    Write-Log "Another N8 Hotkeys instance is already running; exiting this one." "WARN"
    exit 0
}

Write-Log "Hotkeys started (version $N8HotkeysVersion, pid $PID)"

# Reported at once, without importing the module (that waits for the first
# Ctrl+Alt+O): a missing module shows in the status file before any press.
if (Test-N8AudioModuleInstalled) {
    Set-N8AudioState "available" "Installed; loads on the first Ctrl+Alt+O"
} else {
    Set-N8AudioState "missing" "$AudioModuleName is not installed; install it with: Install-Module $AudioModuleName -Scope CurrentUser"
    Write-Log "Ctrl+Alt+O cannot switch audio: $AudioModuleName is not installed (install it with: Install-Module $AudioModuleName -Scope CurrentUser)" "ERROR"
}
Write-N8HotkeysStatus

# ---- ASSEMBLIES ----
# WinForms and System.Drawing only: nothing here uses WPF (PresentationCore).
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$MOD_CTRL_ALT = [uint32]0x0003
$MOD_NOREPEAT = [uint32]0x4000

# ---- WIN API + HIDDEN FORM ----
Add-Type @"
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;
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
    [DllImport("kernel32.dll")] public static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] public static extern bool SetProcessWorkingSetSize(IntPtr hProcess, IntPtr dwMinimumWorkingSetSize, IntPtr dwMaximumWorkingSetSize);

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    private const int WM_HOTKEY = 0x0312;
    private const int GWL_EXSTYLE = -20;
    private const int WS_EX_TOOLWINDOW = 0x00000080;
    private const int WS_EX_APPWINDOW = 0x00040000;
    public ConcurrentQueue<int> HotkeyQueue = new ConcurrentQueue<int>();
    // Raised on the UI thread after a hotkey is queued, so the script drains
    // the queue right away instead of polling it.
    public event EventHandler HotkeyQueued;

    // Set when a host asked for a graceful stop through the named event.
    public volatile bool StopRequested;
    private EventWaitHandle stopEvent;
    private RegisteredWaitHandle stopWait;

    public HotkeyForm() {
        this.Text            = "N8HotkeyListener";
        this.ShowInTaskbar   = false;
        this.FormBorderStyle = FormBorderStyle.None;
        this.Opacity         = 0;
        this.Location        = new Point(-32000, -32000);
        this.Size            = new Size(1, 1);
    }

    // Waits on a thread-pool thread for the named event, then closes the form
    // on the UI thread, so FormClosing unregisters the hotkeys and logs why.
    public void ListenForStop(string eventName) {
        stopEvent = new EventWaitHandle(false, EventResetMode.ManualReset, eventName);
        stopEvent.Reset();
        stopWait = ThreadPool.RegisterWaitForSingleObject(stopEvent, delegate(object state, bool timedOut) {
            StopRequested = true;
            try { this.BeginInvoke(new MethodInvoker(this.Close)); } catch (InvalidOperationException) { }
        }, null, -1, true);
    }

    protected override void Dispose(bool disposing) {
        if (disposing) {
            if (stopWait != null) { stopWait.Unregister(null); stopWait = null; }
            if (stopEvent != null) { stopEvent.Dispose(); stopEvent = null; }
        }
        base.Dispose(disposing);
    }

    protected override void WndProc(ref Message m) {
        if (m.Msg == WM_HOTKEY) {
            HotkeyQueue.Enqueue(m.WParam.ToInt32());
        }
        base.WndProc(ref m);
        if (m.Msg == WM_HOTKEY && HotkeyQueued != null) {
            HotkeyQueued(this, EventArgs.Empty);
        }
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

    // Like GetTopLevelWindowsForProcess, but hidden windows too (an app
    // minimized to the tray, such as OBS, hides its main window).
    public static IntPtr[] GetWindowsForProcessIncludingHidden(string processName) {
        HashSet<uint> processIds = new HashSet<uint>(
            Process.GetProcessesByName(processName).Select(p => (uint)p.Id)
        );

        List<IntPtr> windows = new List<IntPtr>();
        EnumWindows(delegate(IntPtr hWnd, IntPtr lParam) {
            if (GetWindowTextLength(hWnd) == 0) {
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

    // Lets Windows page out what an idle process does not touch (the same
    // as EmptyWorkingSet). Pages come back on demand; nothing is lost.
    public static void TrimWorkingSet() {
        SetProcessWorkingSetSize(GetCurrentProcess(), new IntPtr(-1), new IntPtr(-1));
    }

    public static void HideFromAltTab(IntPtr hWnd) {
        int style = GetWindowLong32(hWnd, GWL_EXSTYLE);
        style = (style | WS_EX_TOOLWINDOW) & ~WS_EX_APPWINDOW;
        SetWindowLong32(hWnd, GWL_EXSTYLE, style);
    }
}
"@ -ReferencedAssemblies System.Windows.Forms, System.Drawing, System.Core

# ---- STATE ----
$script:windowCycles = @{}
$script:terminalCycleDirection = "show"
$script:terminalCycleIndex = 0
$script:terminalLastHandle = [int64]0

# ---- WINDOW HELPERS ----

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
        $script:terminalLastHandle = [int64]0
        Write-Log "Terminal cycle reset: launched new terminal"
        return
    }

    if ($script:terminalCycleDirection -ne "hide") {
        $script:terminalCycleDirection = "show"
    }

    $fg = [HotkeyForm]::GetForegroundWindow()
    $focusedTerminalIndex = -1
    for ($i = 0; $i -lt $windows.Count; $i++) {
        if ($windows[$i] -eq $fg) {
            $focusedTerminalIndex = $i
            break
        }
    }

    if ($focusedTerminalIndex -lt 0 -and $script:terminalCycleDirection -eq "hide") {
        if ($script:terminalCycleIndex -lt 0 -or $script:terminalCycleIndex -ge $windows.Count) {
            $script:terminalCycleIndex = $windows.Count - 1
        }

        Focus-WindowHandle $windows[$script:terminalCycleIndex]
        $script:terminalLastHandle = $windows[$script:terminalCycleIndex].ToInt64()
        Write-Log "Terminal cycle focused hide target because foreground was not Terminal"
        return
    }

    if ($script:terminalCycleDirection -eq "show") {
        if ($script:terminalCycleIndex -lt 0 -or $script:terminalCycleIndex -ge $windows.Count) {
            $script:terminalCycleIndex = 0
        }

        Focus-WindowHandle $windows[$script:terminalCycleIndex]
        $script:terminalLastHandle = $windows[$script:terminalCycleIndex].ToInt64()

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
        $script:terminalLastHandle = $windows[0].ToInt64()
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
function Is-BattlefieldForeground {
    $windows = @([HotkeyForm]::GetTopLevelWindowsForProcess($BattlefieldProcess))
    $foreground = [HotkeyForm]::GetForegroundWindow()
    foreach ($window in $windows) {
        if ((-not [HotkeyForm]::IsIconic($window)) -and ($window -eq $foreground)) { return $true }
    }
    return $false
}

# Ctrl+Alt+R. Window management only: OBS is never launched from here, so a
# press cannot race N8 Commentary into a second OBS ("already running").
function Invoke-N8ObsHotkey {
    if (-not (Get-Process "obs64" -ErrorAction SilentlyContinue)) {
        Write-Log "Ctrl+Alt+R: OBS is not running; nothing to do"
        return
    }
    $windows = @([HotkeyForm]::GetTopLevelWindowsForProcess("obs64"))
    if ($windows.Count -gt 0) {
        $hwnd = $windows[0]
        if ([HotkeyForm]::GetForegroundWindow() -eq $hwnd) {
            [HotkeyForm]::ShowWindow($hwnd, 6) | Out-Null  # SW_MINIMIZE: OBS goes to its tray
        } else {
            Focus-WindowHandle $hwnd
        }
        return
    }
    # No visible window: OBS is in its tray; restore it directly.
    $hiddenWindows = @([HotkeyForm]::GetWindowsForProcessIncludingHidden("obs64"))
    if ($hiddenWindows.Count -gt 0) {
        $hwnd = $hiddenWindows[0]
        [HotkeyForm]::ShowWindow($hwnd, 9) | Out-Null  # SW_RESTORE
        [HotkeyForm]::SetForegroundWindow($hwnd) | Out-Null
    }
}

# ---- HOTKEY HANDLER ----
$hotkeyNames = @{}
foreach ($binding in $N8HotkeyBindings) { $hotkeyNames[[int]$binding.Id] = $binding.Key }

function Handle-Hotkey {
    param([int]$id)
    $name = if ($hotkeyNames.ContainsKey($id)) { $hotkeyNames[$id] } else { "Unknown hotkey $id" }
    Write-Log "Hotkey pressed: $name"

    if (Is-BattlefieldForeground) {
        Write-Log "Hotkey blocked because BF6 is foreground: $name"
        return
    }

    try {
        switch ($name) {
            "Ctrl+Alt+R" { Invoke-N8ObsHotkey }
            "Ctrl+Alt+X" { Open-OrCycleChrome }
            "Ctrl+Alt+Z" { Open-OrCycleTerminal }
            "Ctrl+Alt+D" {
                Focus-OrLaunch "Discord" "$env:LOCALAPPDATA\Discord\Update.exe" `
                    -LaunchArgs "--processStart Discord.exe" `
                    -CloseIfFocused $true
            }
            "Ctrl+Alt+Q" { Start-Process "https://chatgpt.com" }
            "Ctrl+Alt+O" { Toggle-AudioOutput }
        }
    } catch {
        Write-Log "Error handling hotkey '$name': $($_.Exception.Message)" "ERROR"
    }
}

# ---- MEMORY ----
# A full garbage collection, then the working set trimmed, once startup is
# done and again 30 s after the last hotkey (one trim per burst). The process
# is idle almost all the time, so this keeps what it holds in RAM small
# without changing anything it does.
function Invoke-N8MemoryTrim {
    param([string]$Reason)
    try {
        [System.GC]::Collect()
        [System.GC]::WaitForPendingFinalizers()
        [System.GC]::Collect()
        [HotkeyForm]::TrimWorkingSet()
    } catch {
        Write-Log "Memory trim failed ($Reason): $($_.Exception.Message)" "WARN"
    }
}

function Request-N8MemoryTrim {
    param([int]$DelayMs = 30000)
    if (-not $script:trimTimer) { return }
    $script:trimTimer.Stop()
    $script:trimTimer.Interval = $DelayMs
    $script:trimTimer.Start()
}

# ---- BUILD FORM ----
$form = New-Object HotkeyForm
$form.Text = "N8 Hotkeys Worker"

# Hotkeys are handled when they arrive (HotkeyQueued, on the UI thread), not
# by a polling timer. A hotkey pressed while one is being handled waits in
# the queue for that loop.
$script:drainingHotkeys = $false
function Invoke-N8HotkeyQueue {
    if ($script:drainingHotkeys) { return }
    $script:drainingHotkeys = $true
    try {
        $id = 0
        $handled = $false
        while ($form.HotkeyQueue.TryDequeue([ref]$id)) {
            Handle-Hotkey $id
            $handled = $true
        }
        if ($handled) { Request-N8MemoryTrim }
    } finally {
        $script:drainingHotkeys = $false
    }
}
$script:hotkeysListening = $false
$form.Add_HotkeyQueued({ if ($script:hotkeysListening) { Invoke-N8HotkeyQueue } })

$script:trimTimer = New-Object System.Windows.Forms.Timer
$script:trimTimer.Add_Tick({
    $script:trimTimer.Stop()
    Invoke-N8MemoryTrim "idle"
})

$mods = $MOD_CTRL_ALT -bor $MOD_NOREPEAT

function Register-N8Hotkey {
    param(
        [IntPtr]$WindowHandle,
        [System.Collections.IDictionary]$Binding
    )

    $ok = [HotkeyForm]::RegisterHotKey($WindowHandle, $Binding.Id, $mods, $Binding.Vk)
    if ($ok) {
        Set-N8BindingResult -Binding $Binding -Registered $true
        Write-Log "Hotkey registered: $($Binding.Key)"
    } else {
        $errorCode = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        $message = (New-Object ComponentModel.Win32Exception $errorCode).Message
        Set-N8BindingResult -Binding $Binding -Registered $false -ErrorCode $errorCode -ErrorMessage $message
        Write-Log "Hotkey registration failed: $($Binding.Key) ($($errorCode): $message)" "ERROR"
    }
}

$form.Add_Shown({
    $hwnd = $form.Handle
    [HotkeyForm]::HideFromAltTab($hwnd)
    $form.Hide()
    foreach ($binding in $N8HotkeyBindings) {
        Register-N8Hotkey -WindowHandle $hwnd -Binding $binding
    }
    try {
        $form.ListenForStop($StopEventName)
    } catch {
        Write-Log "Stop event unavailable ($($_.Exception.Message)); Traybay will have to force-stop this worker" "WARN"
    }
    $script:N8HotkeysStatus.state = "ready"
    Write-N8HotkeysStatus
    $script:hotkeysListening = $true
    Invoke-N8HotkeyQueue
    # Startup is done once the message loop runs; trim shortly after.
    Request-N8MemoryTrim -DelayMs 5000
})

$form.Add_FormClosing({
    param($formSender, $closingArgs)
    $script:hotkeysListening = $false
    $script:trimTimer.Stop()
    $script:trimTimer.Dispose()
    $hwnd = $form.Handle
    foreach ($binding in $N8HotkeyBindings) {
        [HotkeyForm]::UnregisterHotKey($hwnd, $binding.Id) | Out-Null
    }
    $reason = if ($form.StopRequested) { "stop requested" } else { "closed: $($closingArgs.CloseReason)" }
    $script:N8HotkeysStatus.state = "stopped" # the document reports it as busy, "Stopping" (spec 6)
    $script:N8HotkeysStatus.stopReason = if ($form.StopRequested) { "stop-requested" } else { "closed" }
    Write-N8HotkeysStatus
    Write-Log "Hotkeys exited ($reason)"
})

[System.Windows.Forms.Application]::Run($form)
