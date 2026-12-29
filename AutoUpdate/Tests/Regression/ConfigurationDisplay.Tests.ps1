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