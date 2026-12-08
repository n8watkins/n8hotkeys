# n8hotkeys.ps1 runs its message loop when executed, so its own code is
# tested from its source: the C# HotkeyForm compiles, every [HotkeyForm]::
# member the script calls exists, single functions are loaded from its syntax
# tree. The logic that needs no window (bindings, status file, audio toggle)
# lives in lib\N8Hotkeys.Core.ps1 and is dot-sourced with the audio API
# mocked.
BeforeAll {
    $RepoRoot = Split-Path -Parent $PSScriptRoot
    $HotkeysRoot = $RepoRoot
    $HotkeysScript = Join-Path $HotkeysRoot "n8hotkeys.ps1"
    $Source = [System.IO.File]::ReadAllText($HotkeysScript, [System.Text.Encoding]::UTF8)
    $tokens = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($HotkeysScript, [ref]$tokens, [ref]$null)
    # The script without its comments: the version notes still name what
    # was removed.
    $Code = $Source
    foreach ($token in @($tokens | Where-Object { $_.Kind -eq "Comment" } | Sort-Object { $_.Extent.StartOffset } -Descending)) {
        $Code = $Code.Remove($token.Extent.StartOffset, $token.Extent.EndOffset - $token.Extent.StartOffset)
    }
    $csharp = @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.StringConstantExpressionAst] -and $node.Value -match 'public class HotkeyForm' }, $true))[0].Value
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    if (-not ("HotkeyForm" -as [type])) {
        Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Windows.Forms, System.Drawing, System.Core
    }

    # Stand-ins for AudioDeviceCmdlets, which CI does not install; each test
    # mocks them.
    function Get-AudioDevice { param([switch]$Playback, [switch]$List) }
    function Set-AudioDevice { param([Parameter(ValueFromPipeline = $true)]$InputObject, [switch]$DefaultOnly, [switch]$CommunicationOnly) process { } }
    # So a test can assert it is never called, where PowerShellGet is absent.
    if (-not (Get-Command Install-Module -ErrorAction SilentlyContinue)) { function Install-Module { param([string]$Name) } }

    $LogFile = Join-Path $TestDrive "n8hotkeys.log"
    $StatusFile = Join-Path $TestDrive "status.json"
    $N8HotkeysVersion = "9.9.9"
    . (Join-Path $HotkeysRoot "lib\N8Hotkeys.Core.ps1")

    function Reset-N8TestStatus {
        $script:N8HotkeysStatus = [ordered]@{ state = "starting"; stopReason = $null; bindings = [ordered]@{}; audio = [ordered]@{ state = "unknown"; detail = "" } }
        $script:audioModuleReady = $false
        foreach ($path in @($LogFile, $StatusFile)) { if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path } }
    }
    function Read-N8TestStatus { Get-Content -Raw -LiteralPath $StatusFile | ConvertFrom-Json }
}

Describe "n8hotkeys HotkeyForm" {
    It "compiles" {
        "HotkeyForm" -as [type] | Should -Not -BeNullOrEmpty
    }
    It "has every static member the script calls" {
        $type = [type]"HotkeyForm"
        $called = @([regex]::Matches($Source, '\[HotkeyForm\]::(\w+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
        $called.Count | Should -BeGreaterThan 5
        foreach ($name in $called) {
            @($type.GetMember($name, [System.Reflection.BindingFlags]"Public, Static")).Count | Should -BeGreaterThan 0 -Because "the script calls [HotkeyForm]::$name"
        }
    }
    It "raises HotkeyQueued, which the script handles instead of polling" {
        ([type]"HotkeyForm").GetEvent("HotkeyQueued") | Should -Not -BeNullOrEmpty
        $Source | Should -Match 'Add_HotkeyQueued'
    }
    It "closes itself, marked as a requested stop, when the named stop event is set" {
        $eventName = "Local\N8HotkeysTest_Stop_" + [guid]::NewGuid().ToString("N")
        $form = New-Object HotkeyForm
        $script:closing = 0
        $form.Add_FormClosing({ $script:closing++ })
        try {
            [void]$form.Handle
            $form.ListenForStop($eventName)
            $form.StopRequested | Should -BeFalse
            $signal = [System.Threading.EventWaitHandle]::OpenExisting($eventName)
            try { [void]$signal.Set() } finally { $signal.Dispose() }
            $deadline = (Get-Date).AddSeconds(5)
            while ($script:closing -eq 0 -and (Get-Date) -lt $deadline) {
                [System.Windows.Forms.Application]::DoEvents()
                Start-Sleep -Milliseconds 20
            }
            $script:closing | Should -Be 1
            $form.StopRequested | Should -BeTrue
        } finally {
            $form.Dispose()
        }
    }
}

Describe "n8hotkeys bindings" {
    It "registers R, X, Z, D, Q and O with Ctrl+Alt, and no longer Ctrl+Alt+A" {
        @($N8HotkeyBindings | ForEach-Object { $_.Key }) | Should -Be @("Ctrl+Alt+R", "Ctrl+Alt+X", "Ctrl+Alt+Z", "Ctrl+Alt+D", "Ctrl+Alt+Q", "Ctrl+Alt+O")
        @($N8HotkeyBindings | ForEach-Object { [int]$_.Vk }) | Should -Be @(0x52, 0x58, 0x5A, 0x44, 0x51, 0x4F)
        @($N8HotkeyBindings | ForEach-Object { $_.Id } | Sort-Object -Unique).Count | Should -Be $N8HotkeyBindings.Count
        $Code | Should -Not -Match 'Ctrl\+Alt\+A|Focus-Battlefield|0x41'
    }
    It "handles every binding it registers" {
        foreach ($binding in $N8HotkeyBindings) {
            $Source | Should -Match ('"' + [regex]::Escape($binding.Key) + '"\s*\{') -Because "Handle-Hotkey needs a case for $($binding.Key)"
        }
    }
}

Describe "n8hotkeys Ctrl+Alt+R" {
    BeforeAll {
        $definition = @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq "Invoke-N8ObsHotkey" }, $true))[0]
        . ([scriptblock]::Create($definition.Extent.Text))
    }
    It "does nothing when OBS is not running, and never launches it" {
        Reset-N8TestStatus
        Mock Get-Process { $null }
        Mock Start-Process { }
        Invoke-N8ObsHotkey
        Should -Invoke Start-Process -Times 0
        Get-Content -Raw -LiteralPath $LogFile | Should -Match 'OBS is not running; nothing to do'
    }
    It "has no OBS path to launch" {
        $Code | Should -Not -Match 'obs64\.exe'
    }
}

Describe "n8hotkeys settings" {
    It "reads no settings file and polls nothing" {
        $Code | Should -Not -Match 'settings\.json|SettingsFile|settingsPollTimer'
        $core = Get-Content -Raw -LiteralPath (Join-Path $HotkeysRoot "lib\N8Hotkeys.Core.ps1")
        $core | Should -Not -Match 'settings\.json|ConvertFrom-Json'
        # The only WinForms timer is the one-shot memory trim.
        @([regex]::Matches($Source, 'New-Object System\.Windows\.Forms\.Timer')).Count | Should -Be 1
    }
    It "starts the same with a malformed settings.json left in its config folder" {
        # There is no settings loader left to throw: the worker's start-up
        # path never opens config\settings.json, so a typo in a leftover
        # file cannot stop it.
        $commands = @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.Extent.Text })
        @($commands | Where-Object { $_ -match 'ConvertFrom-Json|Get-Content' }).Count | Should -Be 0
    }
}

Describe "n8hotkeys status file" {
    It "lists each hotkey as registered or failed with the reason" {
        Reset-N8TestStatus
        foreach ($binding in $N8HotkeyBindings) {
            if ($binding.Key -eq "Ctrl+Alt+O") {
                Set-N8BindingResult -Binding $binding -Registered $false -ErrorCode 1409 -ErrorMessage "Hot key is already registered"
            } else {
                Set-N8BindingResult -Binding $binding -Registered $true
            }
        }
        Set-N8AudioState "available" "Installed"
        $script:N8HotkeysStatus.state = "ready"
        Write-N8HotkeysStatus

        $status = Read-N8TestStatus
        $status.contract | Should -Be 3
        $status.id | Should -Be "n8hotkeys"
        $status.version | Should -Be "9.9.9"
        $status.pid | Should -Be $PID
        $status.state | Should -Be "degraded"
        $status.summary | Should -Be "Ctrl+Alt+O not registered"
        $hotkeys = @($status.components | Where-Object { $_.id -like "ctrl-alt-*" })
        @($hotkeys | ForEach-Object { $_.name }) | Should -Be @("Ctrl+Alt+R", "Ctrl+Alt+X", "Ctrl+Alt+Z", "Ctrl+Alt+D", "Ctrl+Alt+Q", "Ctrl+Alt+O")
        @($hotkeys | Where-Object { $_.state -eq "ready" }).Count | Should -Be 5
        $failed = @($hotkeys | Where-Object { $_.state -eq "failed" })
        $failed.Count | Should -Be 1
        $failed[0].id | Should -Be "ctrl-alt-o"
        $failed[0].detail | Should -Be "Another app already uses Ctrl+Alt+O"
        Test-Path -LiteralPath "$StatusFile.tmp" | Should -BeFalse
    }
    It "is ready when every hotkey registered and the audio module is there" {
        Reset-N8TestStatus
        foreach ($binding in $N8HotkeyBindings) { Set-N8BindingResult -Binding $binding -Registered $true }
        Set-N8AudioState "available" "Installed"
        $script:N8HotkeysStatus.state = "ready"
        Write-N8HotkeysStatus
        $status = Read-N8TestStatus
        $status.state | Should -Be "ready"
        $status.summary | Should -Be "6 of 6 hotkeys registered"
        # A second write replaces the file in place.
        $script:N8HotkeysStatus.state = "stopped"
        $script:N8HotkeysStatus.stopReason = "stop-requested"
        Write-N8HotkeysStatus
        $status = Read-N8TestStatus
        # Contract 3 apps never report "stopped" (a host concludes it): the last write says busy.
        $status.state | Should -Be "busy"
        $status.summary | Should -Be "Stopping"
        $status.detail | Should -Be "Stopped: stop-requested"
    }
    It "is a valid contract 3 status document: contract states, only the schema's fields, one resources process" {
        Reset-N8TestStatus
        foreach ($binding in $N8HotkeyBindings) { Set-N8BindingResult -Binding $binding -Registered $true }
        Set-N8AudioState "missing" "AudioDeviceCmdlets is not installed"
        $script:N8HotkeysStatus.state = "ready"
        Write-N8HotkeysStatus
        $status = Read-N8TestStatus
        @($status.PSObject.Properties.Name | Sort-Object) | Should -Be @("components", "contract", "id", "pid", "pidStartedAt", "resources", "state", "summary", "updatedAt", "version")
        $status.state | Should -BeIn @("ready", "idle", "starting", "degraded", "busy", "failed")
        $allowed = @("ready", "idle", "starting", "degraded", "busy", "stopped", "failed", "not-installed", "needs-setup", "unsupported")
        foreach ($component in $status.components) {
            @($component.PSObject.Properties.Name | Where-Object { $_ -notin @("id", "name", "state", "detail") }).Count | Should -Be 0
            $component.state | Should -BeIn $allowed
            $component.name.Length | Should -BeLessOrEqual 40
        }
        $status.pidStartedAt | Should -Match '^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$'
        $status.resources.intervalSeconds | Should -BeIn (1..60)
        @($status.resources.processes).Count | Should -Be 1
        $status.resources.processes[0].pid | Should -Be $PID
        $status.resources.processes[0].role | Should -Be "main"
        $status.resources.processes[0].rssMb | Should -BeGreaterThan 0
    }
    It "is written as UTF-8 without a BOM" {
        Reset-N8TestStatus
        Write-N8HotkeysStatus
        $bytes = [System.IO.File]::ReadAllBytes($StatusFile)
        ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB) | Should -BeFalse
    }
}

Describe "n8hotkeys audio toggle" {
    BeforeEach {
        Reset-N8TestStatus
        $script:playback = "Speakers (Realtek(R) Audio)"
        $script:setTo = @()
        $script:playbackReads = 0
        Mock Import-N8AudioModule { $true }
        Mock Get-AudioDevice -ParameterFilter { $Playback } { $script:playbackReads++; [pscustomobject]@{ Name = $script:playback; Type = "Playback" } }
        Mock Get-AudioDevice -ParameterFilter { $List } {
            @(
                [pscustomobject]@{ Name = "Speakers (Realtek(R) Audio)"; Type = "Playback" }
                [pscustomobject]@{ Name = "Headset Earphone (HyperX Virtual Surround Sound)"; Type = "Playback" }
                [pscustomobject]@{ Name = "Headset Microphone (HyperX Virtual Surround Sound)"; Type = "Recording" }
            )
        }
        Mock Set-AudioDevice { if ($DefaultOnly) { $script:setTo += $InputObject.Name; $script:playback = $InputObject.Name } }
    }

    It "picks the other device, by exact or partial name, or the first for an unknown one" {
        Get-N8NextAudioDeviceName "Speakers (Realtek(R) Audio)" $AudioOutputDevices | Should -Be "Headset Earphone (HyperX Virtual Surround Sound)"
        Get-N8NextAudioDeviceName "Headset Earphone (HyperX Virtual Surround Sound)" $AudioOutputDevices | Should -Be "Speakers (Realtek(R) Audio)"
        Get-N8NextAudioDeviceName "Headset Earphone" @("Speakers", "Headset") | Should -Be "Speakers"
        Get-N8NextAudioDeviceName "HDMI Output (NVIDIA)" $AudioOutputDevices | Should -Be "Speakers (Realtek(R) Audio)"
        Get-N8NextAudioDeviceName "" $AudioOutputDevices | Should -Be "Speakers (Realtek(R) Audio)"
    }

    It "reads the current device on every press, so a change made elsewhere is seen" {
        Toggle-AudioOutput
        $script:setTo[-1] | Should -Be "Headset Earphone (HyperX Virtual Surround Sound)"
        # The user switches back to the speakers in the Windows sound flyout.
        $script:playback = "Speakers (Realtek(R) Audio)"
        Toggle-AudioOutput
        # A cached index would now "switch" to the speakers again: no audible change.
        $script:setTo[-1] | Should -Be "Headset Earphone (HyperX Virtual Surround Sound)"
        Toggle-AudioOutput
        $script:setTo[-1] | Should -Be "Speakers (Realtek(R) Audio)"
        $script:playbackReads | Should -Be 3
    }

    It "sets both the default and the communications device" {
        Toggle-AudioOutput
        Should -Invoke Set-AudioDevice -ParameterFilter { $DefaultOnly } -Times 1 -Exactly
        Should -Invoke Set-AudioDevice -ParameterFilter { $CommunicationOnly } -Times 1 -Exactly
    }

    It "still switches when the current device cannot be read" {
        Mock Get-AudioDevice -ParameterFilter { $Playback } { throw "COM error" }
        Toggle-AudioOutput
        $script:setTo[-1] | Should -Be "Speakers (Realtek(R) Audio)"
        Get-Content -Raw -LiteralPath $LogFile | Should -Match 'Could not read the current playback device'
    }
}

Describe "n8hotkeys audio module" {
    BeforeEach { Reset-N8TestStatus }

    It "never installs AudioDeviceCmdlets: a missing module is logged and shown in the status file" {
        Mock Import-Module { throw "The specified module 'AudioDeviceCmdlets' was not loaded" }
        Mock Test-N8AudioModuleInstalled { $false }
        Mock Install-Module { }
        Mock Get-AudioDevice { }
        Import-N8AudioModule | Should -BeFalse
        Toggle-AudioOutput
        Should -Invoke Install-Module -Times 0
        Should -Invoke Get-AudioDevice -Times 0
        Get-Content -Raw -LiteralPath $LogFile | Should -Match '\[ERROR\] Ctrl\+Alt\+O cannot switch audio: AudioDeviceCmdlets is not installed'
        $audio = @((Read-N8TestStatus).components | Where-Object { $_.id -eq "audio-module" })[0]
        $audio.state | Should -Be "needs-setup"
        $audio.detail | Should -Match 'Install-Module AudioDeviceCmdlets -Scope CurrentUser'
    }

    It "reports a module that is installed but fails to load as failed" {
        Mock Import-Module { throw "File is not digitally signed" }
        Mock Test-N8AudioModuleInstalled { $true }
        Import-N8AudioModule | Should -BeFalse
        $audio = @((Read-N8TestStatus).components | Where-Object { $_.id -eq "audio-module" })[0]
        $audio.state | Should -Be "failed"
        $audio.detail | Should -Match 'did not load: File is not digitally signed'
    }

    It "tries again on the next press after the module is installed" {
        Mock Import-Module { throw "not found" }
        Mock Test-N8AudioModuleInstalled { $false }
        Import-N8AudioModule | Should -BeFalse
        Mock Import-Module { }
        Import-N8AudioModule | Should -BeTrue
        @((Read-N8TestStatus).components | Where-Object { $_.id -eq "audio-module" })[0].state | Should -Be "ready"
    }

    It "has no Install-Module call anywhere" {
        $core = Get-Content -Raw -LiteralPath (Join-Path $HotkeysRoot "lib\N8Hotkeys.Core.ps1")
        foreach ($text in @($Source, $core)) {
            $tokens = $null
            [void][System.Management.Automation.Language.Parser]::ParseInput($text, [ref]$tokens, [ref]$null)
            @($tokens | Where-Object { $_.Kind -eq "Generic" -and $_.Text -eq "Install-Module" }).Count | Should -Be 0
        }
    }
}

Describe "n8hotkeys memory" {
    BeforeAll {
        $commands = @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.Extent.Text })
    }
    It "does not load WPF (PresentationCore)" {
        @($commands | Where-Object { $_ -match '^Add-Type\b.*PresentationCore' }).Count | Should -Be 0
    }
    It "does not scan module folders (Get-Module -ListAvailable)" {
        $core = Get-Content -Raw -LiteralPath (Join-Path $HotkeysRoot "lib\N8Hotkeys.Core.ps1")
        foreach ($text in @($Source, $core)) { $text | Should -Not -Match 'Get-Module\s+[^\r\n]*-ListAvailable' }
    }
}

Describe "Commentary shortcut ownership" {
    It "does not register or forward Commentary F8 in N8 Hotkeys" {
        $Source | Should -Not -Match 'HK_COMMENTARY|QueueCommentaryToggle|Update-CommentaryHotkey'
    }
}
