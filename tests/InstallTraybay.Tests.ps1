# install-helper.ps1's use of Traybay (Traybay D68): a running helper hosted
# by Traybay 0.10 or later is stopped through `traybay --stop-app` and started
# again with `--start-app`; anything else keeps the behavior from before (the
# install stops and says to run --stop). The functions are read from the
# script itself, so these tests run without Traybay, a registry entry or a
# running helper.
BeforeAll {
    $installer = Join-Path (Split-Path -Parent $PSScriptRoot) 'install-helper.ps1'
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($installer, [ref]$null, [ref]$errors)
    if ($errors) { throw "install-helper.ps1 does not parse: $errors" }
    $names = @('Find-Traybay', 'Invoke-Traybay', 'Stop-HelperThroughTraybay')
    $functions = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $node.Name }, $false)
    $minimum = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.AssignmentStatementAst] -and $node.Left.Extent.Text -eq '$TraybayStopAppVersion' }, $false)
    if (@($functions).Count -ne 3 -or @($minimum).Count -ne 1) { throw 'install-helper.ps1 no longer has the Traybay functions these tests read' }
    . ([scriptblock]::Create((@($minimum) + @($functions) | ForEach-Object { $_.Extent.Text }) -join "`n"))
}

Describe 'Stop-HelperThroughTraybay' {
    It 'does nothing without a Traybay that can stop apps' {
        Mock Invoke-Traybay { throw 'not called' }
        Stop-HelperThroughTraybay $null | Should -BeFalse
        Should -Invoke Invoke-Traybay -Times 0
    }

    It 'asks Traybay to stop n8hotkeys and reports that it did' {
        Mock Invoke-Traybay { [pscustomobject]@{ Code = 0; Message = '' } }
        Stop-HelperThroughTraybay 'C:\Traybay\traybay.exe' | Should -BeTrue
        Should -Invoke Invoke-Traybay -Times 1 -ParameterFilter { $Traybay -eq 'C:\Traybay\traybay.exe' -and $Switch -eq '--stop-app' }
    }

    It 'leaves the helper to the old check when Traybay is not running' {
        Mock Invoke-Traybay { [pscustomobject]@{ Code = 4; Message = 'Traybay is not running; nothing changed' } }
        Stop-HelperThroughTraybay 'C:\Traybay\traybay.exe' | Should -BeFalse
    }

    It "stops the install with Traybay's reason when the stop failed" {
        Mock Invoke-Traybay { [pscustomobject]@{ Code = 1; Message = 'Traybay: n8hotkeys did not stop: It did not stop, even by force' } }
        { Stop-HelperThroughTraybay 'C:\Traybay\traybay.exe' } | Should -Throw '*did not stop, even by force*--stop*'
    }
}

Describe 'Find-Traybay' {
    BeforeEach {
        $script:Folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $null = New-Item -ItemType Directory -Force -Path $script:Folder
        $script:Exe = Join-Path $script:Folder 'traybay.exe'
        Set-Content -LiteralPath $script:Exe -Value 'not a program'
        Mock Get-ItemProperty { [pscustomobject]@{ InstallLocation = '"' + $script:Folder + '"' } }
    }

    It 'finds Traybay 0.10 or later in its uninstall entry' {
        Mock Get-Item { [pscustomobject]@{ VersionInfo = [pscustomobject]@{ ProductVersion = '0.10.0' } } } -ParameterFilter { $LiteralPath -like '*traybay.exe' }
        Find-Traybay | Should -Be $script:Exe
    }

    It 'ignores a Traybay from before --stop-app, which would open its window instead' {
        Mock Get-Item { [pscustomobject]@{ VersionInfo = [pscustomobject]@{ ProductVersion = '0.9.0' } } } -ParameterFilter { $LiteralPath -like '*traybay.exe' }
        Find-Traybay | Should -BeNullOrEmpty
    }

    It 'ignores an exe without a version' {
        Find-Traybay | Should -BeNullOrEmpty
    }

    It 'finds nothing without an uninstall entry' {
        Mock Get-ItemProperty { $null }
        Find-Traybay | Should -BeNullOrEmpty
    }
}
