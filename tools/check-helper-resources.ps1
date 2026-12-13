# Checks that a built n8hotkeys.exe carries the resources Task Manager and Explorer read:
# the version details (FileDescription "N8 Hotkeys") and an icon of its own.
# Never runs the exe.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\check-helper-resources.ps1 -Exe helper\target\release\n8hotkeys.exe [-IconPng out.png]
param(
    [Parameter(Mandatory)][string]$Exe,
    [string]$IconPng
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$path = (Resolve-Path -LiteralPath $Exe).Path
$info = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($path)
Write-Output "FileDescription: $($info.FileDescription)"
Write-Output "ProductName:     $($info.ProductName)"
Write-Output "CompanyName:     $($info.CompanyName)"
Write-Output "FileVersion:     $($info.FileVersion)"
Write-Output "ProductVersion:  $($info.ProductVersion)"
Write-Output "LegalCopyright:  $($info.LegalCopyright)"

$failures = @()
if ($info.FileDescription -ne 'N8 Hotkeys') { $failures += "FileDescription is '$($info.FileDescription)', expected 'N8 Hotkeys'" }
if ($info.ProductName -ne 'N8 Hotkeys') { $failures += "ProductName is '$($info.ProductName)', expected 'N8 Hotkeys'" }
if (-not $info.FileVersion) { $failures += 'FileVersion is empty' }

# ExtractIconEx with a null large-icon array returns the number of icon groups in the file.
Add-Type -Namespace N8 -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern uint ExtractIconEx(string file, int index, System.IntPtr[] large, System.IntPtr[] small, uint count);
'@
$groups = [N8.Native]::ExtractIconEx($path, -1, $null, $null, 0)
Write-Output "Icon groups:     $groups"
if ($groups -lt 1) { $failures += 'no icon resource in the exe' }

$icon = [System.Drawing.Icon]::ExtractAssociatedIcon($path)
if ($IconPng) {
    $icon.ToBitmap().Save($IconPng, [System.Drawing.Imaging.ImageFormat]::Png)
    Write-Output "Icon saved:      $IconPng"
}

if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Output "FAIL: $_" }
    exit 1
}
Write-Output 'OK'
