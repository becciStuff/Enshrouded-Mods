BeforeAll {
    $TestsRoot = Split-Path -Parent $PSScriptRoot
    $UpdaterRoot = Split-Path -Parent $TestsRoot

    $UpdaterPath = Join-Path $UpdaterRoot 'Update-Kiln.ps1'
    $ModulePath = Join-Path $TestsRoot 'Helpers\TestFixtures.psm1'

    Import-Module $ModulePath -Force -ErrorAction Stop
}

Describe 'Updater configuration display' {

    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration `
            -TestDrive $TestDrive

        Mock Get-Command {
            Microsoft.PowerShell.Core\Get-Command `
                -Name $Name -ErrorAction Stop
        }

        Mock Get-Command {
            return
        } -ParameterFilter {
            $Name -in @('dotnet', 'gh', 'code')
        }

        Mock Clear-Host {}
    }

    It 'Loads and displays a valid configuration' {
        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath 6>&1 |
            Out-Null
        } | Should -Not -Throw

        Should -Invoke Get-Command -Times 2 -Exactly `
            -ParameterFilter { $Name -eq 'dotnet' }

        Should -Invoke Get-Command -Times 2 -Exactly `
            -ParameterFilter { $Name -eq 'code' }

        Should -Invoke Get-Command -Times 1 -Exactly `
            -ParameterFilter { $Name -eq 'gh' }
    }

    It 'Displays the correct configuration schema' {
        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 |
        Out-String

        $Output | Should -Match 'Schema version: 1'
    }

    It 'Resolves relative configuration paths correctly' {
        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 |
        Out-String

        $Output | Should -Match (
            [regex]::Escape("Mod root: $($Environment.ModRoot)")
        )

        $Output | Should -Match (
            [regex]::Escape("CLI directory: $($Environment.CliDirectory)")
        )

        $Output | Should -Match (
            [regex]::Escape("Backup directory: $($Environment.BackupDirectory)")
        )
    }

    It 'Displays disabled update components correctly' {
        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 |
        Out-String

        $Output | Should -Match 'Standalone CLI: Disabled'
        $Output | Should -Match 'Kiln templates: Disabled'
        $Output | Should -Match 'VS Code extension: Disabled'
    }

    It 'Displays disabled automatic project discovery' {
        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 |
        Out-String

        $Output | Should -Match 'Automatic discovery: False'
        $Output | Should -Match 'No registered projects.'
    }

    It 'Does not modify the configuration file' {
        $OriginalHash = (Get-FileHash `
                -LiteralPath $Environment.ConfigPath `
                -Algorithm SHA256).Hash

        & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 |
        Out-Null

        $FinalHash = (Get-FileHash `
                -LiteralPath $Environment.ConfigPath `
                -Algorithm SHA256).Hash

        $FinalHash | Should -BeExactly $OriginalHash
    }
}

Describe 'Release channel command-line settings' {
    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration -TestDrive $TestDrive
        Mock Get-Command { return } -ParameterFilter { $Name -in @('dotnet','gh','code') }
        Mock Clear-Host {}
    }

    It 'Persists a channel selection and preserves the original in a backup' {
        $OriginalHash = (Get-FileHash -LiteralPath $Environment.ConfigPath).Hash
        & $UpdaterPath -ConfigPath $Environment.ConfigPath -SetReleaseChannel Beta 6>&1 | Out-Null
        $Saved = Get-Content -LiteralPath $Environment.ConfigPath -Raw | ConvertFrom-Json
        $Saved.releaseDiscovery.channel | Should -BeExactly 'beta'
        $Backup = @(Get-ChildItem -LiteralPath (Split-Path -Parent $Environment.ConfigPath) -Filter '*.backup')
        $Backup.Count | Should -Be 1
        (Get-FileHash -LiteralPath $Backup[0].FullName).Hash | Should -BeExactly $OriginalHash
        $Output = & $UpdaterPath -ConfigPath $Environment.ConfigPath -ViewConfiguration 6>&1 | Out-String
        $Output | Should -Match 'Release channel: beta'
    }

    It 'Does not rewrite configuration when selecting the existing default' {
        $OriginalHash = (Get-FileHash -LiteralPath $Environment.ConfigPath).Hash
        & $UpdaterPath -ConfigPath $Environment.ConfigPath -SetReleaseChannel Release 6>&1 | Out-Null
        (Get-FileHash -LiteralPath $Environment.ConfigPath).Hash | Should -BeExactly $OriginalHash
    }

    It 'Rejects conflicting persistent and temporary channel parameters' {
        { & $UpdaterPath -ConfigPath $Environment.ConfigPath -SetReleaseChannel Beta -ReleaseChannel Stable } | Should -Throw -ExpectedMessage '*standalone operating mode*'
    }

    It 'Rejects persistent selection combined with update' {
        { & $UpdaterPath -ConfigPath $Environment.ConfigPath -SetReleaseChannel Beta -Update } | Should -Throw -ExpectedMessage '*standalone operating mode*'
    }

    It 'Rejects temporary selection without a check or update mode' {
        { & $UpdaterPath -ConfigPath $Environment.ConfigPath -ReleaseChannel Beta } | Should -Throw -ExpectedMessage '*requires CheckOnly or Update*'
    }

    It 'Rejects an invalid channel value' {
        { & $UpdaterPath -ConfigPath $Environment.ConfigPath -SetReleaseChannel Invalid } | Should -Throw
    }

    It 'Does not persist a temporary override when a check cannot proceed' {
        $OriginalHash = (Get-FileHash -LiteralPath $Environment.ConfigPath).Hash
        { & $UpdaterPath -ConfigPath $Environment.ConfigPath -CheckOnly -ReleaseChannel Beta } | Should -Throw -ExpectedMessage '*Required command not found*'
        (Get-FileHash -LiteralPath $Environment.ConfigPath).Hash | Should -BeExactly $OriginalHash
    }
}
