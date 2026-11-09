# Builds and installs the N8 Hotkeys native helper (helper\, Rust) and its
# N8 Tray manifest. The PowerShell worker (n8hotkeys.ps1) stays the default:
# N8 Tray runs the helper only after "hotkeys": { "helper": "native" } is set
# in its config\settings.json (see README.md, "Native helper").
#
#   .\install-helper.ps1                 build (cargo, release) and install bin\n8hotkeys.exe and the manifest
#   .\install-helper.ps1 -Exe <path>     install a helper built elsewhere (for example by CI)
#   .\install-helper.ps1 -ManifestOnly   write the manifest only
#   .\install-helper.ps1 -Uninstall      remove bin\n8hotkeys.exe and the manifest (when it points here)
#
# The build uses Rust's stable toolchain with the MSVC target and keeps its
# files in %LOCALAPPDATA%\N8Tray\build\n8hotkeys, not in this checkout.
# The manifest goes to %LOCALAPPDATA%\N8Tray\modules\n8hotkeys.json, or the
# folder in N8TRAY_MODULES_DIR.
param([string]$Exe, [switch]$ManifestOnly, [switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\')
$bin = Join-Path $root 'bin'
$target = Join-Path $bin 'n8hotkeys.exe'
$modules = if ($env:N8TRAY_MODULES_DIR) { $env:N8TRAY_MODULES_DIR } else { Join-Path $env:LOCALAPPDATA 'N8Tray\modules' }
$manifestPath = Join-Path $modules 'n8hotkeys.json'
$version = ([regex]::Match((Get-Content -Raw -LiteralPath (Join-Path $root 'helper\Cargo.toml')), '(?m)^version = "([^"]+)"')).Groups[1].Value

function Test-HelperRunning {
    return @(Get-Process -Name n8hotkeys -ErrorAction SilentlyContinue | Where-Object { $_.Path -and [IO.Path]::GetFullPath($_.Path) -eq $target }).Count -gt 0
}

if ($Uninstall) {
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
        $build = Join-Path $env:LOCALAPPDATA 'N8Tray\build\n8hotkeys'
        & $cargo.Source build --release --locked --manifest-path (Join-Path $root 'helper\Cargo.toml') --target-dir $build
        if ($LASTEXITCODE -ne 0) { throw 'cargo build failed.' }
        $Exe = Join-Path $build 'release\n8hotkeys.exe'
    }
    if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) { throw "No helper at $Exe." }
    if (Test-HelperRunning) { throw 'The helper is running; stop it first (bin\n8hotkeys.exe --stop), then install again.' }
    $null = New-Item -ItemType Directory -Force -Path $bin
    Copy-Item -LiteralPath $Exe -Destination $target -Force
    Write-Output "Installed $target ($version)."
}

$manifest = [ordered]@{
    contract = 2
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
Write-Output "N8 Tray manifest written: $manifestPath"
