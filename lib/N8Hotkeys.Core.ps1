# ======================================================
# N8 Hotkeys core library
#   Everything that does not need the hidden window: the log, the binding
#   table, the status file and the audio toggle. n8hotkeys.ps1 and the Pester
#   tests dot-source this file; the caller sets $LogFile, $StatusFile and
#   $N8HotkeysVersion first. Nothing here registers a hotkey or starts a
#   message loop.
# ======================================================

foreach ($required in @("LogFile", "StatusFile", "N8HotkeysVersion")) {
    if (-not (Get-Variable -Name $required -ValueOnly -ErrorAction SilentlyContinue)) {
        throw "Set `$$required before dot-sourcing N8Hotkeys.Core.ps1"
    }
}

$LogMaxBytes = 1048576
$LogBackupCount = 5

# ---- AUDIO DEVICES ----
# Ctrl+Alt+O switches between these. Run Get-AudioDevice -List to see the
# exact names; a partial name matches too ("HyperX" matches "Headset
# Earphone (HyperX Virtual Surround Sound)").
$AudioOutputDevices = @(
    "Speakers (Realtek(R) Audio)",
    "Headset Earphone (HyperX Virtual Surround Sound)"
)
$AudioModuleName = "AudioDeviceCmdlets"

# ---- BINDINGS ----
# Every hotkey is Ctrl+Alt+<key>, registered with MOD_NOREPEAT, and does
# nothing while BF6 is the foreground window.
$N8HotkeyBindings = @(
    [ordered]@{ Id = 1; Key = "Ctrl+Alt+R"; Vk = [uint32]0x52; Action = "OBS: bring forward, minimize when focused" }
    [ordered]@{ Id = 2; Key = "Ctrl+Alt+X"; Vk = [uint32]0x58; Action = "Open or cycle Chrome windows" }
    [ordered]@{ Id = 3; Key = "Ctrl+Alt+Z"; Vk = [uint32]0x5A; Action = "Show terminals, then hide them" }
    [ordered]@{ Id = 4; Key = "Ctrl+Alt+D"; Vk = [uint32]0x44; Action = "Discord: bring forward, close to tray when focused" }
    [ordered]@{ Id = 5; Key = "Ctrl+Alt+Q"; Vk = [uint32]0x51; Action = "Open ChatGPT" }
    [ordered]@{ Id = 6; Key = "Ctrl+Alt+O"; Vk = [uint32]0x4F; Action = "Switch audio output" }
)

function Rotate-Log {
    try {
        if (![System.IO.File]::Exists($LogFile)) { return }
        if ((New-Object System.IO.FileInfo $LogFile).Length -lt $LogMaxBytes) { return }

        for ($i = $LogBackupCount - 1; $i -ge 1; $i--) {
            $source = "$LogFile.$i"
            $target = "$LogFile.$($i + 1)"
            if (Test-Path -LiteralPath $source) { Move-Item -LiteralPath $source -Destination $target -Force }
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

# ======================================================
# Status file
#   logs\status.json, written atomically whenever something changes: each
#   binding as registered or failed (with the reason), and whether the audio
#   module is there, as a Traybay contract 3 status document (spec section 4):
#   contract states, components with only id, name, state and detail, and a
#   resources snapshot of the worker's process. The worker has no timer, so the
#   snapshot is as old as the last change; the native helper is the app Traybay
#   hosts and keeps fresh.
# ======================================================
$script:N8HotkeysStatus = [ordered]@{
    state = "starting"
    stopReason = $null
    bindings = [ordered]@{}
    audio = [ordered]@{ state = "unknown"; detail = "" }
}

function Set-N8BindingResult {
    param(
        [System.Collections.IDictionary]$Binding,
        [bool]$Registered,
        [int]$ErrorCode = 0,
        [string]$ErrorMessage = ""
    )
    $detail = ""
    if (-not $Registered) {
        $detail = if ($ErrorCode -eq 1409) { "Another app already uses $($Binding.Key)" } else { "Error $ErrorCode`: $ErrorMessage" }
    }
    $script:N8HotkeysStatus.bindings[$Binding.Key] = [ordered]@{
        key = $Binding.Key
        action = $Binding.Action
        state = if ($Registered) { "registered" } else { "failed" }
        errorCode = $ErrorCode
        detail = $detail
    }
}

function Set-N8AudioState {
    param(
        [ValidateSet("unknown", "available", "ready", "missing", "failed")]
        [string]$State,
        [string]$Detail = ""
    )
    $script:N8HotkeysStatus.audio = [ordered]@{ state = $State; detail = $Detail }
}

# The status document. Pure: everything comes from $script:N8HotkeysStatus
# and the arguments.
function Get-N8HotkeysStatusDocument {
    param(
        [int]$ProcessId = $PID,
        [datetime]$ProcessStartedAt = [datetime]::MinValue,
        [datetime]$Now = (Get-Date),
        [int]$ParentProcessId = 0,
        [double]$WorkingSetMb = 0,
        [double]$PrivateMb = 0
    )

    $status = $script:N8HotkeysStatus
    $components = New-Object System.Collections.ArrayList
    $failed = @()
    foreach ($binding in $N8HotkeyBindings) {
        $entry = $status.bindings[$binding.Key]
        $state = if ($entry) { $entry.state } else { "pending" }
        $detail = if ($entry) { $entry.detail } else { "" }
        if ($state -eq "failed") { $failed += $binding.Key }
        $component = [ordered]@{
            id = ($binding.Key.ToLowerInvariant() -replace '\+', '-')
            name = $binding.Key
            state = switch ($state) { "registered" { "ready" } "failed" { "failed" } default { "starting" } }
        }
        $text = if ($detail) { $detail } else { $binding.Action }
        if ($text) { $component.detail = $text }
        [void]$components.Add($component)
    }
    $audioComponent = [ordered]@{
        id = "audio-module"
        name = $AudioModuleName
        state = switch ($status.audio.state) { "ready" { "ready" } "available" { "idle" } "missing" { "needs-setup" } "failed" { "failed" } default { "starting" } }
    }
    $audioText = if ($status.audio.detail) { [string]$status.audio.detail } else { "Needed by Ctrl+Alt+O" }
    $audioComponent.detail = if ($audioText.Length -gt 300) { $audioText.Substring(0, 300) } else { $audioText }
    [void]$components.Add($audioComponent)

    $registered = @($status.bindings.Values | Where-Object { $_.state -eq "registered" }).Count
    $audioBad = $status.audio.state -in @("missing", "failed")
    $state = $status.state
    # An app reports ready, idle, starting, degraded, busy or failed (spec 6);
    # "stopped" is what a host concludes. The last write on exit says "busy".
    if ($state -eq "stopped") { $state = "busy" }
    if ($state -eq "ready" -and ($failed.Count -gt 0 -or $audioBad)) { $state = "degraded" }

    $summary = switch ($state) {
        "starting" { "Registering hotkeys" }
        "busy" { "Stopping" }
        default {
            $parts = @()
            if ($failed.Count -gt 0) {
                $parts += "$($failed -join ', ') not registered"
            } else {
                $parts += "$registered of $($N8HotkeyBindings.Count) hotkeys registered"
            }
            if ($audioBad) { $parts += "audio switching unavailable" }
            $parts -join "; "
        }
    }

    $stamp = "yyyy-MM-ddTHH:mm:ss.fffZ"
    $startedAt = if ($ProcessStartedAt -ne [datetime]::MinValue) { $ProcessStartedAt } else { $Now }
    $document = [ordered]@{
        contract = 3
        id = "n8hotkeys"
        version = $N8HotkeysVersion
        updatedAt = $Now.ToUniversalTime().ToString($stamp)
        pid = $ProcessId
        pidStartedAt = $startedAt.ToUniversalTime().ToString($stamp)
        state = $state
        summary = $summary
        components = @($components)
        resources = [ordered]@{
            sampledAt = $Now.ToUniversalTime().ToString($stamp)
            intervalSeconds = 60
            processes = @([ordered]@{
                pid = $ProcessId
                startedAt = $startedAt.ToUniversalTime().ToString($stamp)
                parentPid = $ParentProcessId
                role = "main"
                component = $null
                rssMb = [math]::Round($WorkingSetMb, 1)
                privateMb = [math]::Round($PrivateMb, 1)
                cpuPercent = $null
            })
        }
    }
    if ($status.stopReason) { $document.detail = "Stopped: $($status.stopReason)" }
    return $document
}

# Temp file, then swap, so a reader never sees half a file. A reader that has
# the file open can make the swap fail; then it is written in place.
function Write-N8HotkeysStatus {
    try {
        $startedAt = [datetime]::MinValue
        $workingSet = 0.0
        $privateMb = 0.0
        try {
            $self = [System.Diagnostics.Process]::GetCurrentProcess()
            $startedAt = $self.StartTime
            $workingSet = $self.WorkingSet64 / 1MB
            $privateMb = $self.PrivateMemorySize64 / 1MB
        } catch { $startedAt = [datetime]::MinValue }
        $json = (Get-N8HotkeysStatusDocument -ProcessStartedAt $startedAt -WorkingSetMb $workingSet -PrivateMb $privateMb) | ConvertTo-Json -Depth 8
        $encoding = New-Object System.Text.UTF8Encoding $false
        $temp = "$StatusFile.tmp"
        [System.IO.File]::WriteAllText($temp, $json + [Environment]::NewLine, $encoding)
        try {
            if ([System.IO.File]::Exists($StatusFile)) {
                [System.IO.File]::Replace($temp, $StatusFile, [NullString]::Value)
            } else {
                [System.IO.File]::Move($temp, $StatusFile)
            }
        } catch {
            [System.IO.File]::WriteAllText($StatusFile, $json + [Environment]::NewLine, $encoding)
            if ([System.IO.File]::Exists($temp)) { [System.IO.File]::Delete($temp) }
        }
    } catch {
        Write-Log "Failed to write status file: $($_.Exception.Message)" "WARN"
    }
}

# ======================================================
# Audio toggle (Ctrl+Alt+O)
#   AudioDeviceCmdlets is never installed from here: the plan's rule is that
#   dependencies are detected, never installed automatically. If it is
#   missing, the press logs a clear error and the status file says so.
# ======================================================

# Whether the module is on PSModulePath, without importing it or scanning
# every module folder for it: one folder test per path.
function Test-N8AudioModuleInstalled {
    foreach ($root in @($env:PSModulePath -split ';' | Where-Object { $_ })) {
        if (Test-Path -LiteralPath (Join-Path $root $AudioModuleName)) { return $true }
    }
    return $false
}

$script:audioModuleReady = $false
function Import-N8AudioModule {
    if ($script:audioModuleReady) { return $true }
    try {
        Import-Module $AudioModuleName -ErrorAction Stop
    } catch {
        $installed = Test-N8AudioModuleInstalled
        $state = if ($installed) { "failed" } else { "missing" }
        $detail = if ($installed) {
            "$AudioModuleName did not load: $($_.Exception.Message)"
        } else {
            "$AudioModuleName is not installed; install it with: Install-Module $AudioModuleName -Scope CurrentUser"
        }
        Write-Log "Ctrl+Alt+O cannot switch audio: $detail" "ERROR"
        if ($script:N8HotkeysStatus.audio.state -ne $state -or $script:N8HotkeysStatus.audio.detail -ne $detail) {
            Set-N8AudioState $state $detail
            Write-N8HotkeysStatus
        }
        return $false
    }
    $script:audioModuleReady = $true
    if ($script:N8HotkeysStatus.audio.state -ne "ready") {
        Set-N8AudioState "ready" "Loaded"
        Write-N8HotkeysStatus
    }
    return $true
}

function Test-N8AudioDeviceMatch {
    param([string]$DeviceName, [string]$Configured)
    if (-not $DeviceName -or -not $Configured) { return $false }
    return ($DeviceName -eq $Configured -or $DeviceName -like "*$Configured*")
}

# The device to switch to: the one after the current playback device in
# $Devices, or the first one when the current device is not in the list.
# Pure, so the choice is tested without any audio API.
function Get-N8NextAudioDeviceName {
    param([string]$CurrentName, [string[]]$Devices)
    for ($i = 0; $i -lt $Devices.Count; $i++) {
        if (Test-N8AudioDeviceMatch $CurrentName $Devices[$i]) { return $Devices[($i + 1) % $Devices.Count] }
    }
    return $Devices[0]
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

    throw "No $Type audio device matched '$Name'. Run Get-AudioDevice -List and update `$AudioOutputDevices in n8hotkeys\lib\N8Hotkeys.Core.ps1."
}

function Set-DefaultAudioDevice {
    param($Device)

    $Device | Set-AudioDevice -DefaultOnly | Out-Null
    $Device | Set-AudioDevice -CommunicationOnly | Out-Null
}

# Reads the current playback device on every press, so a change made
# anywhere else (the Windows sound flyout, a headset reconnecting, another
# app) is seen and the press always switches to the other device.
function Toggle-AudioOutput {
    if ($AudioOutputDevices.Count -eq 0) { return }
    if (-not (Import-N8AudioModule)) { return }

    $currentName = ""
    try {
        $current = Get-AudioDevice -Playback
        if ($current) { $currentName = [string]$current.Name }
    } catch {
        Write-Log "Could not read the current playback device: $($_.Exception.Message)" "WARN"
    }
    $name = Get-N8NextAudioDeviceName -CurrentName $currentName -Devices $AudioOutputDevices
    $from = if ($currentName) { $currentName } else { "unknown" }
    Write-Log "Audio toggle: $from -> $name"
    try {
        Set-DefaultAudioDevice (Resolve-AudioDevice -Type "Playback" -Name $name)
    } catch {
        Write-Log "Audio output toggle failed for '$name': $($_.Exception.Message)" "ERROR"
    }
}
