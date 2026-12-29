BeforeAll {
    $RegressionRoot = Split-Path -Parent $PSScriptRoot
    $TestsRoot = Split-Path -Parent $RegressionRoot
    $ModulePath = Join-Path $TestsRoot 'Helpers\TestEnvironment.psm1'

    Import-Module $ModulePath -Force -ErrorAction Stop
}

Describe 'Isolated test environment' {

    BeforeEach {
        $Environment = New-UpdaterTestEnvironment -TestDrive $TestDrive
    }

    It 'Creates the environment root' {
        Test-Path -LiteralPath $Environment.Root -PathType Container |
        Should -BeTrue
    }

    It 'Creates the required subdirectories' {
        foreach ($Path in @(
                $Environment.ModRoot
                $Environment.CliDirectory
                $Environment.BackupDirectory
            )) {
            Test-Path -LiteralPath $Path -PathType Container |
            Should -BeTrue
        }
    }

    It 'Keeps all environment paths within TestDrive' {
        $ExpectedPrefix = [IO.Path]::GetFullPath($TestDrive).TrimEnd('\') + '\'

        foreach ($Path in @(
                $Environment.Root
                $Environment.ConfigPath
                $Environment.ModRoot
                $Environment.CliDirectory
                $Environment.BackupDirectory
            )) {
            $FullPath = [IO.Path]::GetFullPath($Path)

            $FullPath.StartsWith(
                $ExpectedPrefix,
                [StringComparison]::OrdinalIgnoreCase
            ) | Should -BeTrue
        }
    }

    It 'Creates a unique environment for each invocation' {
        $SecondEnvironment = New-UpdaterTestEnvironment -TestDrive $TestDrive

        $SecondEnvironment.Root |
        Should -Not -Be $Environment.Root
    }

    It 'Does not create a configuration file prematurely' {
        Test-Path -LiteralPath $Environment.ConfigPath |
        Should -BeFalse
    }

    It 'Does not share files between environments' {
        $SecondEnvironment = New-UpdaterTestEnvironment -TestDrive $TestDrive

        $FirstFile = Join-Path $Environment.ModRoot 'test.txt'
        $SecondFile = Join-Path $SecondEnvironment.ModRoot 'test.txt'

        Set-Content -LiteralPath $FirstFile -Value 'Isolation test'

        Test-Path -LiteralPath $FirstFile | Should -BeTrue
        Test-Path -LiteralPath $SecondFile | Should -BeFalse
    }
}