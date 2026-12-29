BeforeAll {
    Import-Module (
        Join-Path $PSScriptRoot '../../Modules/KilnProjectManagement.psm1'
    ) -Force -ErrorAction Stop

    function Invoke-NewProjectPath {
        param(
            [string]$InputPath,
            $Entries,
            [int]$IgnoreIndex = -1,
            [string]$ConfigDirectory
        )

        Test-NewProjectPath `
            -InputPath $InputPath `
            -Entries $Entries `
            -IgnoreIndex $IgnoreIndex `
            -ConfigDirectory $ConfigDirectory
    }
}

Describe 'Production new project path validation' {
    BeforeEach {
        $ConfigDirectory = $TestDrive

        $ProjectPath = Join-Path $TestDrive 'Example.csproj'
        $OrdinaryPath = Join-Path $TestDrive 'Ordinary.csproj'
        $TextPath = Join-Path $TestDrive 'Example.txt'

        Set-Content -LiteralPath $ProjectPath `
            -Value '<Project Sdk="Kiln.Sdk/0.2.0-dev.33.42" />'

        Set-Content -LiteralPath $OrdinaryPath `
            -Value '<Project Sdk="Microsoft.NET.Sdk" />'

        Set-Content -LiteralPath $TextPath `
            -Value '<Project Sdk="Kiln.Sdk/0.2.0-dev.33.42" />'

        $Entries = @()
    }

    It 'Accepts an existing Kiln project' {
        $Result = Invoke-NewProjectPath `
            -InputPath 'Example.csproj' `
            -Entries $Entries `
            -ConfigDirectory $ConfigDirectory

        $Result | Should -BeExactly $ProjectPath
    }

    It 'Rejects missing projects and incorrect file extensions' {
        {
            Invoke-NewProjectPath `
                -InputPath 'Missing.csproj' `
                -Entries $Entries `
                -ConfigDirectory $ConfigDirectory
        } | Should -Throw '*Select an existing .csproj file*'

        {
            Invoke-NewProjectPath `
                -InputPath $TextPath `
                -Entries $Entries `
                -ConfigDirectory $ConfigDirectory
        } | Should -Throw '*Select an existing .csproj file*'
    }

    It 'Rejects projects without a Kiln SDK reference' {
        {
            Invoke-NewProjectPath `
                -InputPath $OrdinaryPath `
                -Entries $Entries `
                -ConfigDirectory $ConfigDirectory
        } | Should -Throw '*supported Kiln SDK reference*'
    }

    It 'Rejects duplicate registration but allows editing the current entry' {
        $Entries = @(
            [pscustomobject]@{
                path = 'Example.csproj'
            }
        )

        {
            Invoke-NewProjectPath `
                -InputPath $ProjectPath `
                -Entries $Entries `
                -ConfigDirectory $ConfigDirectory
        } | Should -Throw '*Project is already registered*'

        $Result = Invoke-NewProjectPath `
            -InputPath $ProjectPath `
            -Entries $Entries `
            -IgnoreIndex 0 `
            -ConfigDirectory $ConfigDirectory

        $Result | Should -BeExactly $ProjectPath
    }
}