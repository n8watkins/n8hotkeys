# Contract conformance and behavior checks for the N8 Hotkeys native helper:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\probe-hotkeys-helper.ps1 -Exe <built n8hotkeys.exe> [-Contract <traybay-contract.exe>] [-Instance <name>]
#
# Installs the helper and its manifest into a scratch copy of n8hotkeys\
# (install-helper.ps1 -Exe, with TRAYBAY_MODULES_DIR in the scratch folder),
# checks the manifest with `traybay-contract check`, runs the helper against
# the conformance kit's test tray in a scratch runtime folder (TRAYBAY_RUN_DIR)
# and runs `traybay-contract probe`. Then it checks the lease hid the icon,
# reports the helper's memory, and stops it with --stop.
#
# Without -Instance the helper registers the real hotkeys (CI). With
# -Instance (a computer where N8 Hotkeys already runs) it uses its own mutex
# and stop event, and every hotkey must report "Another app already uses ...".
param([Parameter(Mandatory)][string]$Exe, [string]$Contract = 'traybay-contract', [string]$Instance = '')
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot

function Wait-Until([scriptblock]$Condition, [int]$Seconds, [string]$What) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    while (-not (& $Condition)) {
        if ((Get-Date) -gt $deadline) { throw "Timed out after $Seconds s waiting for $What" }
        Start-Sleep -Milliseconds 200
    }
}

$work = Join-Path ([IO.Path]::GetTempPath()) ('n8hotkeys-probe-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$app = Join-Path $work 'n8hotkeys'
$runDir = Join-Path $work 'run'
$modules = Join-Path $work 'modules'
$null = New-Item -ItemType Directory -Force -Path (Join-Path $app 'config'), (Join-Path $app 'helper')
foreach ($file in @('install-helper.ps1', 'README.md', 'config\n8hotkeys.ico', 'helper\Cargo.toml')) {
    Copy-Item -LiteralPath (Join-Path $repo $file) -Destination (Join-Path $app $file)
}
$env:TRAYBAY_RUN_DIR = $runDir
$env:TRAYBAY_MODULES_DIR = $modules
$env:N8HOTKEYS_INSTANCE = $Instance
$statusPath = Join-Path $runDir 'n8hotkeys.status.json'
$logPath = Join-Path $app 'logs\n8hotkeys.log'
$helper = Join-Path $app 'bin\n8hotkeys.exe'
$failures = New-Object System.Collections.Generic.List[string]
$hostTray = $null; $process = $null

try {
    Write-Output '== install-helper.ps1 -Exe installs the helper and the manifest; traybay-contract check'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $app 'install-helper.ps1') -Exe ([IO.Path]::GetFullPath($Exe))
    if ($LASTEXITCODE -ne 0) { throw 'install-helper.ps1 failed' }
    $manifest = Join-Path $modules 'n8hotkeys.json'
    & $Contract check $manifest
    if ($LASTEXITCODE -ne 0) { $failures.Add('check: the manifest is not valid') }

    Write-Output '== the test tray hosts N8 Hotkeys; the helper starts'
    $hostTray = Start-Process -FilePath $Contract -ArgumentList 'host', '--hosting', 'n8hotkeys' -WindowStyle Hidden -PassThru
    Wait-Until { Test-Path -LiteralPath (Join-Path $runDir 'host.json') } 15 'the test tray lease'
    $process = Start-Process -FilePath $helper -PassThru
    Wait-Until { try { (Get-Content -Raw -LiteralPath $statusPath | ConvertFrom-Json).state -ne 'starting' } catch { $false } } 20 'the hotkeys to be registered'
    Start-Sleep -Seconds 6
    $text = Get-Content -Raw -LiteralPath $statusPath
    $text
    $status = $text | ConvertFrom-Json
    $hotkeys = @($status.components | Where-Object { $_.id -like 'ctrl-alt-*' })
    if ($hotkeys.Count -ne 6) { $failures.Add("components: $($hotkeys.Count) hotkeys, not 6") }
    if (@($hotkeys | Where-Object { $_.id -eq 'ctrl-alt-a' }).Count -ne 0) { $failures.Add('components: Ctrl+Alt+A is back') }
    if ($Instance) {
        if (@($hotkeys | Where-Object { $_.state -eq 'failed' -and $_.detail -like 'Another app already uses*' }).Count -ne 6) { $failures.Add('components: taken hotkeys are not reported as taken') }
        if ($status.state -ne 'degraded') { $failures.Add("state: $($status.state) with taken hotkeys, not degraded") }
    } else {
        if (@($hotkeys | Where-Object { $_.state -ne 'ready' }).Count -ne 0) { $failures.Add('components: every hotkey should be registered') }
        # A computer without a playback device (CI runners) has no audio to switch:
        # then, and only then, the helper is degraded.
        $audio = @($status.components | Where-Object { $_.id -eq 'audio-output' })[0]
        $expected = if ($audio.state -eq 'ready') { 'ready' } else { 'degraded' }
        if ($status.state -ne $expected) { $failures.Add("state: $($status.state), expected $expected (audio output $($audio.state))") }
    }

    Write-Output '== traybay-contract probe'
    & $Contract probe $manifest --run-dir $runDir
    if ($LASTEXITCODE -ne 0) { $failures.Add('probe: a check failed') }
    $log = Get-Content -Raw -LiteralPath $logPath
    if ($log -notmatch 'Host lease: hosted') { $failures.Add('lease: the helper did not see the test tray host it') }

    $samples = foreach ($i in 1..3) { $p = Get-Process -Id $process.Id; [pscustomobject]@{ private = $p.PrivateMemorySize64 / 1MB; workingSet = $p.WorkingSet64 / 1MB }; Start-Sleep -Seconds 1 }
    Write-Output ('Memory: private {0:N1} MB, working set {1:N1} MB' -f ($samples | Measure-Object private -Average).Average, ($samples | Measure-Object workingSet -Average).Average)

    Write-Output '== --stop stops it gracefully'
    $stop = Start-Process -FilePath $helper -ArgumentList '--stop' -Wait -PassThru
    if ($stop.ExitCode -ne 0) { $failures.Add("stop: --stop exited with $($stop.ExitCode)") }
    if (-not $process.WaitForExit(3000)) { $failures.Add('stop: the helper still runs after --stop') }
    $log = Get-Content -Raw -LiteralPath $logPath
    if ($log -notmatch 'Hotkeys exited \(stop requested\)') { $failures.Add('stop: the log does not say it stopped on request') }
    # Its last status says it exits on purpose, so Traybay does not restart it
    # (Traybay contract 3, section 5.5).
    $last = Get-Content -Raw -LiteralPath $statusPath | ConvertFrom-Json
    if ($last.exiting -ne $true) { $failures.Add('stop: the last status does not say exiting: true') }
    if ($last.pid -ne $process.Id) { $failures.Add("stop: the last status names pid $($last.pid), not $($process.Id)") }
    if ($last.state -ne 'busy') { $failures.Add("stop: the last status is $($last.state), not busy") }
    $again = Start-Process -FilePath $helper -ArgumentList '--stop' -Wait -PassThru
    if ($again.ExitCode -ne 0) { $failures.Add('stop: --stop on a stopped helper is not a success') }
} finally {
    foreach ($p in @($process, $hostTray)) {
        if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
    }
    Get-Content -LiteralPath $logPath -ErrorAction SilentlyContinue | Select-Object -Last 20
}

if ($failures.Count -gt 0) {
    Write-Output "FAILED ($($failures.Count)):"
    $failures | ForEach-Object { Write-Output "  $_" }
    exit 1
}
Write-Output 'The N8 Hotkeys helper passes the contract checks.'
