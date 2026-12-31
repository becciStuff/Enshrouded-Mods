BeforeAll {
    $RegressionRoot = Split-Path -Parent $PSScriptRoot
    $TestsRoot = Split-Path -Parent $RegressionRoot

    Import-Module (
        Join-Path $TestsRoot 'Helpers\TestFixtures.psm1'
    ) -Force -ErrorAction Stop

    Import-Module (
        Join-Path $TestsRoot 'Helpers\TestConfiguration.psm1'
    ) -Force -ErrorAction Stop
}

Describe 'Test configuration helper' {

    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration `
            -TestDrive $TestDrive
    }

    It 'Reads an existing configuration' {
        $Config = Read-UpdaterTestConfiguration `
            -Environment $Environment

        $Config.schemaVersion | Should -Be 1
        $Config.paths.modRoot | Should -BeExactly 'Mods'
        $Config.components.cli | Should -BeFalse
    }

    It 'Does not modify the configuration when reading it' {
        $OriginalHash = (
            Get-FileHash -LiteralPath $Environment.ConfigPath `
                -Algorithm SHA256
        ).Hash

        Read-UpdaterTestConfiguration `
            -Environment $Environment | Out-Null

        $CurrentHash = (
            Get-FileHash -LiteralPath $Environment.ConfigPath `
                -Algorithm SHA256
        ).Hash

        $CurrentHash | Should -BeExactly $OriginalHash
    }

    It 'Saves modified configuration values' {
        $Config = Read-UpdaterTestConfiguration `
            -Environment $Environment

        $Config.schemaVersion = 999
        $Config.components.cli = $true

        Save-UpdaterTestConfiguration `
            -Environment $Environment `
            -Configuration $Config

        $SavedConfig = Get-Content `
            -LiteralPath $Environment.ConfigPath `
            -Raw -Encoding UTF8 | ConvertFrom-Json

        $SavedConfig.schemaVersion | Should -Be 999
        $SavedConfig.components.cli | Should -BeTrue
        $SavedConfig.components.templates | Should -BeFalse
    }

    It 'Preserves nested configuration values' {
        $Config = Read-UpdaterTestConfiguration `
            -Environment $Environment

        $Config.projects.registered = @(
            [PSCustomObject]@{
                name            = 'Test Mod'
                path            = 'Mods/TestMod/TestMod.csproj'
                enabled         = $true
                automaticUpdate = $false
            }
        )

        Save-UpdaterTestConfiguration `
            -Environment $Environment `
            -Configuration $Config

        $SavedConfig = Get-Content `
            -LiteralPath $Environment.ConfigPath `
            -Raw -Encoding UTF8 | ConvertFrom-Json

        @($SavedConfig.projects.registered).Count |
        Should -Be 1

        $Project = $SavedConfig.projects.registered[0]

        $Project.name | Should -BeExactly 'Test Mod'

        $Project.path |
        Should -BeExactly 'Mods/TestMod/TestMod.csproj'

        $Project.enabled | Should -BeTrue
        $Project.automaticUpdate | Should -BeFalse
    }

    It 'Preserves UTF8 configuration values' {
        $Config = Read-UpdaterTestConfiguration `
            -Environment $Environment

        $ExpectedName = 'Test ' + [char]0x0101

        $Config | Add-Member `
            -NotePropertyName 'testName' `
            -NotePropertyValue $ExpectedName

        Save-UpdaterTestConfiguration `
            -Environment $Environment `
            -Configuration $Config

        $SavedConfig = Get-Content `
            -LiteralPath $Environment.ConfigPath `
            -Raw -Encoding UTF8 | ConvertFrom-Json

        $SavedConfig.testName |
        Should -BeExactly $ExpectedName
    }

    It 'Rejects a missing configuration file' {
        Remove-Item -LiteralPath $Environment.ConfigPath

        {
            Read-UpdaterTestConfiguration `
                -Environment $Environment
        } | Should -Throw
    }

    It 'Rejects malformed JSON' {
        Set-Content -LiteralPath $Environment.ConfigPath `
            -Value '{ invalid json' -Encoding UTF8

        {
            Read-UpdaterTestConfiguration `
                -Environment $Environment
        } | Should -Throw
    }

    It 'Keeps saved changes isolated between environments' {
        $SecondEnvironment = Initialize-UpdaterTestConfiguration `
            -TestDrive $TestDrive

        $OriginalHash = (
            Get-FileHash `
                -LiteralPath $SecondEnvironment.ConfigPath `
                -Algorithm SHA256
        ).Hash

        $Config = Read-UpdaterTestConfiguration `
            -Environment $Environment

        $Config.schemaVersion = 999

        Save-UpdaterTestConfiguration `
            -Environment $Environment `
            -Configuration $Config

        $CurrentHash = (
            Get-FileHash `
                -LiteralPath $SecondEnvironment.ConfigPath `
                -Algorithm SHA256
        ).Hash

        $CurrentHash | Should -BeExactly $OriginalHash
    }
}