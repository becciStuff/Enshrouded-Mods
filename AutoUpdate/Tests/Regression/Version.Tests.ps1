
BeforeAll {
    $TestsRoot = Split-Path -Parent $PSScriptRoot
    $UpdaterRoot = Split-Path -Parent $TestsRoot
    $UpdaterPath = Join-Path $UpdaterRoot 'Update-Kiln.ps1'
    $ExpectedVersion = '0.4.4'
}

Describe 'Updater version' {

    It 'Returns the expected updater version' {
        $ConfigPath = Join-Path $TestDrive 'missing-config.json'

        $Result = & $UpdaterPath `
            -ShowUpdaterVersion `
            -ConfigPath $ConfigPath

        @($Result).Count | Should -Be 1
        $Result | Should -BeExactly $ExpectedVersion
    }

    It 'Does not require a configuration file' {
        $ConfigPath = Join-Path $TestDrive 'absent-config.json'

        Test-Path -LiteralPath $ConfigPath | Should -BeFalse

        {
            & $UpdaterPath `
                -ShowUpdaterVersion `
                -ConfigPath $ConfigPath
        } | Should -Not -Throw
    }

    It 'Does not create a configuration file' {
        $ConfigPath = Join-Path $TestDrive 'new-config.json'

        & $UpdaterPath `
            -ShowUpdaterVersion `
            -ConfigPath $ConfigPath | Out-Null

        Test-Path -LiteralPath $ConfigPath | Should -BeFalse
    }
}
