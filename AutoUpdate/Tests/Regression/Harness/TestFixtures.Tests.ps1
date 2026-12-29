BeforeAll {
    $RegressionRoot = Split-Path -Parent $PSScriptRoot
    $TestsRoot = Split-Path -Parent $RegressionRoot

    $ModulePath = Join-Path $TestsRoot 'Helpers\TestFixtures.psm1'
    $FixturePath = Join-Path $TestsRoot 'Fixtures\Configurations\Valid.json'

    Import-Module $ModulePath -Force -ErrorAction Stop
}

Describe 'Configuration test fixtures' {

    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration `
            -TestDrive $TestDrive

        $Config = Get-Content -LiteralPath $Environment.ConfigPath `
            -Raw -Encoding UTF8 | ConvertFrom-Json
    }

    It 'Creates a configuration file' {
        Test-Path -LiteralPath $Environment.ConfigPath -PathType Leaf |
        Should -BeTrue
    }

    It 'Copies the original fixture exactly' {
        $OriginalHash = (Get-FileHash -LiteralPath $FixturePath `
                -Algorithm SHA256).Hash

        $CopiedHash = (Get-FileHash -LiteralPath $Environment.ConfigPath `
                -Algorithm SHA256).Hash

        $CopiedHash | Should -BeExactly $OriginalHash
    }

    It 'Uses configuration schema version 1' {
        $Config.schemaVersion | Should -Be 1
    }

    It 'Resolves configuration paths to isolated directories' {
        foreach ($Entry in @(
                @{ Value = $Config.paths.modRoot; Expected = $Environment.ModRoot }
                @{ Value = $Config.paths.cliDirectory; Expected = $Environment.CliDirectory }
                @{ Value = $Config.paths.backupDirectory; Expected = $Environment.BackupDirectory }
            )) {
            [IO.Path]::IsPathRooted($Entry.Value) | Should -BeFalse

            $ResolvedPath = [IO.Path]::GetFullPath(
                (Join-Path $Environment.Root $Entry.Value)
            )

            $ResolvedPath | Should -BeExactly $Entry.Expected
        }
    }

    It 'Disables all update components' {
        foreach ($Component in @('cli', 'templates', 'vscodeExtension')) {
            $Config.components.$Component | Should -BeOfType ([bool])
            $Config.components.$Component | Should -BeFalse
        }
    }

    It 'Disables automatic project discovery' {
        $Config.projects.autoDiscover | Should -BeOfType ([bool])
        $Config.projects.autoDiscover | Should -BeFalse
    }

    It 'Contains no registered projects' {
        @($Config.projects.registered).Count | Should -Be 0
    }

    It 'Restricts project search to the isolated Mods directory' {
        @($Config.projects.searchDirectories).Count | Should -Be 1
        $Config.projects.searchDirectories[0] | Should -BeExactly 'Mods'
    }

    It 'Keeps configuration changes isolated between environments' {
        $OriginalHash = (Get-FileHash -LiteralPath $FixturePath `
                -Algorithm SHA256).Hash

        $Config.schemaVersion = 999

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $SecondEnvironment = Initialize-UpdaterTestConfiguration `
            -TestDrive $TestDrive

        $SecondConfig = Get-Content `
            -LiteralPath $SecondEnvironment.ConfigPath -Raw |
        ConvertFrom-Json

        $SecondConfig.schemaVersion | Should -Be 1

        (Get-FileHash -LiteralPath $FixturePath -Algorithm SHA256).Hash |
        Should -BeExactly $OriginalHash
    }
}