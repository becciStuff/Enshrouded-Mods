BeforeAll {
    $TestsRoot = Split-Path -Parent $PSScriptRoot
    $UpdaterRoot = Split-Path -Parent $TestsRoot

    $UpdaterPath = Join-Path $UpdaterRoot 'Update-Kiln.ps1'
    $ModulePath = Join-Path $TestsRoot 'Helpers\TestFixtures.psm1'

    Import-Module $ModulePath -Force -ErrorAction Stop
}

Describe 'Updater configuration validation' {

    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration `
            -TestDrive $TestDrive

        $Config = Get-Content -LiteralPath $Environment.ConfigPath `
            -Raw -Encoding UTF8 | ConvertFrom-Json
    }

    It 'Rejects a missing configuration file' {
        $MissingConfig = Join-Path $Environment.Root 'missing.json'

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $MissingConfig
        } | Should -Throw -ExpectedMessage '*Configuration not found:*'
    }

    It 'Rejects an unsupported configuration schema' {
        $Config.schemaVersion = 999

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage '*Unsupported configuration schema version*'
    }

    It 'Rejects a missing mod root directory' {
        $Config.paths.modRoot = 'MissingMods'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage '*Mod root directory not found:*'
    }

    It 'Rejects a CLI directory that points to a file' {
        $FilePath = Join-Path $Environment.Root 'cli.txt'
        Set-Content -LiteralPath $FilePath -Value 'Test file'

        $Config.paths.cliDirectory = 'cli.txt'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage '*CLI directory points to a file:*'
    }

    It 'Rejects a backup directory that points to a file' {
        $FilePath = Join-Path $Environment.Root 'backup.txt'
        Set-Content -LiteralPath $FilePath -Value 'Test file'

        $Config.paths.backupDirectory = 'backup.txt'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage '*Backup directory points to a file:*'
    }

    It 'Rejects non-boolean component settings' {
        $Config.components.cli = 'invalid'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage '*components.cli must be a boolean*'
    }

    It 'Rejects non-boolean automatic discovery settings' {
        $Config.projects.autoDiscover = 'invalid'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage '*projects.autoDiscover must be a boolean*'
    }
}