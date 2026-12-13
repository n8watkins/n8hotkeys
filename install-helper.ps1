# Builds and installs the N8 Hotkeys native helper (helper\, Rust) and its
# Traybay manifest (contract 3). The helper is what Traybay starts, hosts and
# stops; the PowerShell worker (n8hotkeys.ps1) is only a fallback you run by
# hand (see README.md, "Native helper").
#
#   .\install-helper.ps1                 build (cargo, release) and install bin\n8hotkeys.exe and the manifest
#   .\install-helper.ps1 -Exe <path>     install a helper built elsewhere (for example by CI)
#   .\install-helper.ps1 -ManifestOnly   write the manifest only
#   .\install-helper.ps1 -Uninstall      remove bin\n8hotkeys.exe and the manifest (when it points here)
#
# A running helper is not replaced. When Traybay 0.10 or later is installed
# and running, it is asked to stop the helper (traybay --stop-app n8hotkeys,
# which returns once it has stopped and keeps Traybay from starting the old
# program again) and to start it after the install (--start-app). Otherwise,
# as before, stop it first with bin\n8hotkeys.exe --stop.
#
# The build uses Rust's stable toolchain with the MSVC target and keeps its
# files in %LOCALAPPDATA%\N8Hotkeys\build, not in this checkout.
# The manifest goes to %LOCALAPPDATA%\Traybay\modules\n8hotkeys.json, or the
# folder in TRAYBAY_MODULES_DIR. This folder can live anywhere: the manifest's
# installDir is whichever folder this script is run from.
param([string]$Exe, [switch]$ManifestOnly, [switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\')
$bin = Join-Path $root 'bin'
$target = Join-Path $bin 'n8hotkeys.exe'
$modules = if ($env:TRAYBAY_MODULES_DIR) { $env:TRAYBAY_MODULES_DIR } else { Join-Path $env:LOCALAPPDATA 'Traybay\modules' }
$manifestPath = Join-Path $modules 'n8hotkeys.json'
$version = ([regex]::Match((Get-Content -Raw -LiteralPath (Join-Path $root 'helper\Cargo.toml')), '(?m)^version = "([^"]+)"')).Groups[1].Value

function Test-HelperRunning {
    return @(Get-Process -Name n8hotkeys -ErrorAction SilentlyContinue | Where-Object { $_.Path -and [IO.Path]::GetFullPath($_.Path) -eq $target }).Count -gt 0
}

# The first Traybay with `--stop-app` and `--start-app` (Traybay D63). An older
# one would take the switch for a plain start and open its window.
$TraybayStopAppVersion = [version]'0.10.0'

# The installed traybay.exe when it is new enough to stop and start an app on
# request, else $null. Read from its uninstall entry, as Traybay itself does.
function Find-Traybay {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Traybay'
    $location = (Get-ItemProperty -LiteralPath $key -Name InstallLocation -ErrorAction SilentlyContinue).InstallLocation
    if (-not $location) { return $null }
    $exe = Join-Path ([string]$location).Trim().Trim('"') 'traybay.exe'
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $null }
    $version = $null
    if (-not [version]::TryParse((Get-Item -LiteralPath $exe).VersionInfo.ProductVersion, [ref]$version)) { return $null }
    if ($version -lt $TraybayStopAppVersion) { return $null }
    return $exe
}

# Runs traybay.exe with a request for N8 Hotkeys and waits for its answer.
# Exit codes (Traybay D63): 0 done, 1 failed, 4 Traybay not running (nothing
# changed), others no answer.
function Invoke-Traybay([string]$Traybay, [string]$Switch) {
    $errors = [IO.Path]::GetTempFileName()
    try {
        $process = Start-Process -FilePath $Traybay -ArgumentList $Switch, 'n8hotkeys' -Wait -PassThru -WindowStyle Hidden -RedirectStandardError $errors
        return [pscustomobject]@{ Code = $process.ExitCode; Message = ([string](Get-Content -Raw -LiteralPath $errors)).Trim() }
    } finally {
        Remove-Item -LiteralPath $errors -ErrorAction SilentlyContinue
    }
}

# Asks a running Traybay that hosts the helper to stop it, so Traybay does
# not start the old program again while its file is replaced, and keeps it
# stopped until it is started again. $true when Traybay stopped it; $false
# when there is no such Traybay or it is not running, and the helper is left
# to the check that follows.
function Stop-HelperThroughTraybay([string]$Traybay) {
    if (-not $Traybay) { return $false }
    $result = Invoke-Traybay $Traybay '--stop-app'
    switch ($result.Code) {
        0 { return $true }
        4 { return $false }
        default { throw "Traybay could not stop N8 Hotkeys ($($result.Message)); stop it first (bin\n8hotkeys.exe --stop), then install again." }
    }
}

# Migration, the only place the old product name may stay (checked by tools\check-names.cjs):
# the contract 2 manifest lives in the old modules folder; it goes when this app
# first installs here, and this block is removed in the first N8 Hotkeys release after Traybay R2.
function Remove-OldManifest {
    # A test run with its own modules folder must never touch the real one.
    if (-not $env:LOCALAPPDATA -or $env:TRAYBAY_MODULES_DIR) { return }
    $old = Join-Path $env:LOCALAPPDATA 'N8Tray\modules\n8hotkeys.json' # legacy-contract-2
    if (Test-Path -LiteralPath $old) {
        Remove-Item -LiteralPath $old
        Write-Output "Removed the old contract 2 manifest $old."
    }
}

if ($Uninstall) {
    if ((Test-HelperRunning) -and (Stop-HelperThroughTraybay (Find-Traybay))) { Write-Output 'Traybay stopped N8 Hotkeys.' }
    if (Test-HelperRunning) { throw 'The helper is running; stop it first (bin\n8hotkeys.exe --stop).' }
    if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target; Write-Output "Removed $target." }
    if (Test-Path -LiteralPath $manifestPath) {
        $installed = [string](Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json).installDir
        if ([IO.Path]::GetFullPath($installed).TrimEnd('\') -eq $root) { Remove-Item -LiteralPath $manifestPath; Write-Output "Removed $manifestPath." }
        else { Write-Output "The manifest points at another folder ($installed); left alone." }
    }
    return
}

if (-not $ManifestOnly) {
    if (-not $Exe) {
        $cargo = Get-Command cargo.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $cargo) { throw 'Building needs Rust (https://rustup.rs, the default MSVC toolchain). Or pass -Exe with a built n8hotkeys.exe.' }
        $build = Join-Path $env:LOCALAPPDATA 'N8Hotkeys\build'
        & $cargo.Source build --release --locked --manifest-path (Join-Path $root 'helper\Cargo.toml') --target-dir $build
        if ($LASTEXITCODE -ne 0) { throw 'cargo build failed.' }
        $Exe = Join-Path $build 'release\n8hotkeys.exe'
    }
    if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) { throw "No helper at $Exe." }
    $traybay = $null
    $stoppedByTraybay = $false
    if (Test-HelperRunning) {
        $traybay = Find-Traybay
        $stoppedByTraybay = Stop-HelperThroughTraybay $traybay
        if ($stoppedByTraybay) { Write-Output 'Traybay stopped N8 Hotkeys for the install.' }
    }
    if (Test-HelperRunning) { throw 'The helper is running; stop it first (bin\n8hotkeys.exe --stop), then install again.' }
    $null = New-Item -ItemType Directory -Force -Path $bin
    Copy-Item -LiteralPath $Exe -Destination $target -Force
    Write-Output "Installed $target ($version)."
}

$manifest = [ordered]@{
    '$schema' = 'https://raw.githubusercontent.com/n8watkins/traybay/main/spec/schema/manifest.schema.json'
    contract = 3
    id = 'n8hotkeys'
    name = 'N8 Hotkeys'
    version = $version
    group = 'Hotkeys'
    description = 'Global hotkeys for app focus, audio output switching and BF6-aware blocking.'
    icon = 'config/n8hotkeys.ico'
    installDir = $root
    platforms = @('windows')
    status = [ordered]@{ type = 'file'; intervalSeconds = 3 }
    run = [ordered]@{
        program = 'bin/n8hotkeys.exe'
        args = @()
        stop = [ordered]@{ type = 'exec'; args = @('--stop'); graceSeconds = 5 }
    }
    resources = [ordered]@{ budget = [ordered]@{ warnMb = 50; maxMb = 150; cpuWarnPercent = 10; sustainSeconds = 60 } }
    open = [ordered]@{ logs = 'logs/'; readme = 'README.md'; folder = '.' }
    trayIcon = 'hide-when-hosted'
    autoStartDefault = $true
}
$null = New-Item -ItemType Directory -Force -Path $modules
$temporary = $manifestPath + '.tmp'
[IO.File]::WriteAllText($temporary, ($manifest | ConvertTo-Json -Depth 8), (New-Object Text.UTF8Encoding $false))
Move-Item -LiteralPath $temporary -Destination $manifestPath -Force
Write-Output "Traybay manifest written: $manifestPath"
Remove-OldManifest

# Traybay stopped it for the install: start it again. (A new version also
# starts by itself when Traybay reads the new manifest; then this finds it
# already running.)
if ($stoppedByTraybay) {
    $result = Invoke-Traybay $traybay '--start-app'
    if ($result.Code -eq 0) { Write-Output 'Traybay started N8 Hotkeys again.' }
    else { Write-Warning "Traybay did not start N8 Hotkeys again ($($result.Message)); start it from Traybay." }
}
