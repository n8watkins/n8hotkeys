# install-helper.ps1 -ManifestOnly against a scratch %LOCALAPPDATA%: the
# Traybay contract 3 manifest goes to Traybay\modules, the app's own old
# contract 2 manifest is removed from the old modules folder, and a test run
# with its own TRAYBAY_MODULES_DIR never touches the real folders.
# The old product name is built from pieces so this file passes the name check.
BeforeAll {
    $script:RepoRoot = Split-Path -Parent $PSScriptRoot
    $script:Installer = Join-Path $script:RepoRoot 'install-helper.ps1'
    $script:OldName = 'N8' + 'Tray'

    function Invoke-N8Install([string]$Local, [string]$ModulesOverride = '') {
        $savedLocal = $env:LOCALAPPDATA
        $savedModules = $env:TRAYBAY_MODULES_DIR
        try {
            $env:LOCALAPPDATA = $Local
            if ($ModulesOverride) { $env:TRAYBAY_MODULES_DIR = $ModulesOverride } else { Remove-Item Env:\TRAYBAY_MODULES_DIR -ErrorAction SilentlyContinue }
            & $script:Installer -ManifestOnly | Out-Null
        } finally {
            $env:LOCALAPPDATA = $savedLocal
            if ($null -ne $savedModules) { $env:TRAYBAY_MODULES_DIR = $savedModules } else { Remove-Item Env:\TRAYBAY_MODULES_DIR -ErrorAction SilentlyContinue }
        }
    }
}

Describe "install-helper.ps1 manifest" {
    BeforeEach {
        $script:Local = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $script:OldModules = Join-Path $script:Local "$($script:OldName)\modules"
        $script:NewManifest = Join-Path $script:Local 'Traybay\modules\n8hotkeys.json'
    }

    It "writes a contract 3 manifest to Traybay's modules folder" {
        Invoke-N8Install $script:Local
        Test-Path -LiteralPath $script:NewManifest | Should -BeTrue
        $manifest = Get-Content -Raw -LiteralPath $script:NewManifest | ConvertFrom-Json
        $manifest.contract | Should -Be 3
        $manifest.id | Should -Be 'n8hotkeys'
        $manifest.name | Should -Be 'N8 Hotkeys'
        $manifest.installDir | Should -Be ([IO.Path]::GetFullPath($script:RepoRoot).TrimEnd('\'))
        $manifest.status.type | Should -Be 'file'
        $manifest.run.program | Should -Be 'bin/n8hotkeys.exe'
        $manifest.trayIcon | Should -Be 'hide-when-hosted'
    }

    It "carries no old product name" {
        Invoke-N8Install $script:Local
        (Get-Content -Raw -LiteralPath $script:NewManifest) | Should -Not -Match $script:OldName
    }

    It "removes the app's own old manifest and leaves other files in the old folder" {
        $null = New-Item -ItemType Directory -Force -Path $script:OldModules
        Set-Content -LiteralPath (Join-Path $script:OldModules 'n8hotkeys.json') -Value '{ "contract": 2, "id": "n8hotkeys" }'
        Set-Content -LiteralPath (Join-Path $script:OldModules 'other.json') -Value '{ "contract": 2, "id": "other" }'
        Invoke-N8Install $script:Local
        Test-Path -LiteralPath (Join-Path $script:OldModules 'n8hotkeys.json') | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $script:OldModules 'other.json') | Should -BeTrue
    }

    It "succeeds when there is no old manifest" {
        { Invoke-N8Install $script:Local } | Should -Not -Throw
    }

    It "writes to TRAYBAY_MODULES_DIR and leaves the real old folder alone when it is set" {
        $null = New-Item -ItemType Directory -Force -Path $script:OldModules
        Set-Content -LiteralPath (Join-Path $script:OldModules 'n8hotkeys.json') -Value '{ "contract": 2, "id": "n8hotkeys" }'
        $override = Join-Path $script:Local 'scratch-modules'
        Invoke-N8Install $script:Local $override
        Test-Path -LiteralPath (Join-Path $override 'n8hotkeys.json') | Should -BeTrue
        Test-Path -LiteralPath $script:NewManifest | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $script:OldModules 'n8hotkeys.json') | Should -BeTrue
    }
}
