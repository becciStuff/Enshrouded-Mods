BeforeAll {
    $UpdaterPath = Join-Path $PSScriptRoot '../../Update-Kiln.ps1'

    Import-Module (
        Join-Path $PSScriptRoot '../Helpers/TestFixtures.psm1'
    ) -Force
}

Describe 'Updater configuration directory overrides' {

    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration -TestDrive $TestDrive

        $OverrideModRoot = Join-Path $Environment.Root 'OverrideMods'
        $OverrideCliDirectory = Join-Path $Environment.Root 'OverrideCLI'

        New-Item -ItemType Directory -Path $OverrideModRoot |
        Out-Null

        New-Item -ItemType Directory -Path $OverrideCliDirectory |
        Out-Null

        Mock Get-Command {
            Microsoft.PowerShell.Core\Get-Command -Name $Name -ErrorAction Stop
        }

        Mock Get-Command {
            return
        } -ParameterFilter {
            $Name -in @('dotnet', 'gh', 'code')
        }

        Mock Clear-Host {}
    }

    It 'Uses the explicitly supplied mod root' {
        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -ModRoot $OverrideModRoot 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("Mod root: $OverrideModRoot")
        )
    }

    It 'Uses the explicitly supplied CLI directory' {
        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -CliDirectory $OverrideCliDirectory 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("CLI directory: $OverrideCliDirectory")
        )
    }

    It 'Accepts both directory overrides together' {
        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -ModRoot $OverrideModRoot `
            -CliDirectory $OverrideCliDirectory 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("Mod root: $OverrideModRoot")
        )

        $Output | Should -Match (
            [regex]::Escape("CLI directory: $OverrideCliDirectory")
        )
    }

    It 'Preserves the configured CLI directory when only ModRoot is overridden' {
        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -ModRoot $OverrideModRoot 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("CLI directory: $($Environment.CliDirectory)")
        )
    }

    It 'Preserves the configured mod root when only CliDirectory is overridden' {
        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -CliDirectory $OverrideCliDirectory 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("Mod root: $($Environment.ModRoot)")
        )
    }

    It 'Rejects a missing explicit mod root' {
        $MissingPath = Join-Path $Environment.Root 'MissingMods'

        {
            & $UpdaterPath `
                -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath `
                -ModRoot $MissingPath
        } | Should -Throw -ExpectedMessage 'Mod root directory not found:*'
    }

    It 'Rejects an explicit mod root that points to a file' {
        $FilePath = Join-Path $Environment.Root 'NotAModDirectory.txt'
        Set-Content -LiteralPath $FilePath -Value 'Test file'

        {
            & $UpdaterPath `
                -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath `
                -ModRoot $FilePath
        } | Should -Throw -ExpectedMessage 'Mod root directory not found:*'
    }

    It 'Rejects an explicit CLI directory that points to a file' {
        $FilePath = Join-Path $Environment.Root 'NotACliDirectory.txt'
        Set-Content -LiteralPath $FilePath -Value 'Test file'

        {
            & $UpdaterPath `
                -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath `
                -CliDirectory $FilePath
        } | Should -Throw -ExpectedMessage 'CLI directory points to a file:*'
    }

    It 'Accepts a non-existent explicit CLI directory without creating it' {
        $MissingPath = Join-Path $Environment.Root 'MissingCLI'

        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -CliDirectory $MissingPath 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("CLI directory: $MissingPath")
        )

        Test-Path -LiteralPath $MissingPath | Should -BeFalse
    }

    It 'Uses the overridden mod root instead of configured search directories' {
        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -ModRoot $OverrideModRoot 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("$OverrideModRoot [Exists]")
        )

        $Output | Should -Not -Match (
            [regex]::Escape("$($Environment.ModRoot) [Exists]")
        )
    }

    It 'Preserves the configured backup directory when both directories are overridden' {
        $Output = & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -ModRoot $OverrideModRoot `
            -CliDirectory $OverrideCliDirectory 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("Backup directory: $($Environment.BackupDirectory)")
        )
    }

    It 'Does not modify the configuration file when directories are overridden' {
        $OriginalHash = (
            Get-FileHash -LiteralPath $Environment.ConfigPath -Algorithm SHA256
        ).Hash

        & $UpdaterPath `
            -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath `
            -ModRoot $OverrideModRoot `
            -CliDirectory $OverrideCliDirectory 6>&1 | Out-Null

        $CurrentHash = (
            Get-FileHash -LiteralPath $Environment.ConfigPath -Algorithm SHA256
        ).Hash

        $CurrentHash | Should -BeExactly $OriginalHash
    }
}