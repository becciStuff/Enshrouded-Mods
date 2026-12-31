BeforeAll {
    $UpdaterPath = Join-Path $PSScriptRoot '../../Update-Kiln.ps1'

    Import-Module (
        Join-Path $PSScriptRoot '../Helpers/TestFixtures.psm1'
    ) -Force
}

Describe 'Updater registered project configuration' {

    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration -TestDrive $TestDrive

        $ProjectDirectory = Join-Path $Environment.ModRoot 'TestMod'
        $ProjectPath = Join-Path $ProjectDirectory 'TestMod.csproj'
        $NuGetPath = Join-Path $ProjectDirectory 'nuget.config'
        $FeedPath = Join-Path $Environment.Root 'LocalFeed'

        New-Item -ItemType Directory -Path $ProjectDirectory |
        Out-Null

        New-Item -ItemType Directory -Path $FeedPath |
        Out-Null

        Set-Content -LiteralPath $ProjectPath -Encoding UTF8 -Value @'
<Project Sdk="Kiln.Sdk/0.2.0-dev.33.42">
</Project>
'@

        Set-Content -LiteralPath $NuGetPath -Encoding UTF8 -Value @"
<configuration>
    <packageSources>
        <add key="kiln-local" value="$([System.Security.SecurityElement]::Escape($FeedPath))" />
    </packageSources>
</configuration>
"@

        $Config = Get-Content -LiteralPath $Environment.ConfigPath `
            -Raw -Encoding UTF8 | ConvertFrom-Json

        $Config.projects.registered = @(
            [PSCustomObject]@{
                name            = 'Test Mod'
                path            = 'Mods/TestMod/TestMod.csproj'
                enabled         = $true
                automaticUpdate = $true
            }
        )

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

    It 'Displays an enabled automatic project correctly' {
        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Test Mod - Automatic'
    }

    It 'Displays an enabled manual project correctly' {
        $Config.projects.registered[0].automaticUpdate = $false

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Test Mod - Ask first'
    }

    It 'Displays a disabled project correctly' {
        $Config.projects.registered[0].enabled = $false

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Test Mod - Disabled'
    }

    It 'Identifies an existing registered project' {
        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Project file: Exists'
    }

    It 'Identifies a missing registered project' {
        Remove-Item -LiteralPath $ProjectPath

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Project file: Missing'
    }

    It 'Resolves a relative registered project path correctly' {
        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("Path: $ProjectPath")
        )
    }

    It 'Rejects a registered project with an invalid file extension' {
        $Config.projects.registered[0].path = 'Mods/TestMod/TestMod.txt'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage 'Not a csproj path:*'
    }

    It 'Rejects duplicate registered project paths' {
        $Config.projects.registered += [PSCustomObject]@{
            name            = 'Duplicate Mod'
            path            = 'Mods/TestMod/TestMod.csproj'
            enabled         = $true
            automaticUpdate = $false
        }

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage 'Duplicate registered project:*'
    }

    It 'Rejects a non-boolean enabled setting' {
        $Config.projects.registered[0].enabled = 'yes'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage 'Registered projects require boolean enabled and automaticUpdate settings.'
    }

    It 'Rejects a non-boolean automaticUpdate setting' {
        $Config.projects.registered[0].automaticUpdate = 'yes'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        {
            & $UpdaterPath -ViewConfiguration `
                -ConfigPath $Environment.ConfigPath
        } | Should -Throw -ExpectedMessage 'Registered projects require boolean enabled and automaticUpdate settings.'
    }

    It 'Displays the configured Kiln SDK version' {
        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape('Configured SDK: 0.2.0-dev.33.42')
        )
    }

    It 'Identifies a missing Kiln SDK reference' {
        Set-Content -LiteralPath $ProjectPath -Encoding UTF8 `
            -Value '<Project Sdk="Microsoft.NET.Sdk"></Project>'

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Kiln SDK reference not detected'
    }

    It 'Displays the configured local NuGet feed' {
        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("Configured feed: $FeedPath")
        )
    }

    It 'Identifies a missing local NuGet configuration' {
        Remove-Item -LiteralPath $NuGetPath

        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Local nuget.config not found'
    }

    It 'Preserves the configuration and registered project files' {
        $Config | ConvertTo-Json -Depth 10 |
        Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        $ProtectedFiles = @(
            $Environment.ConfigPath
            $ProjectPath
            $NuGetPath
        )

        $OriginalHashes = @{}

        foreach ($File in $ProtectedFiles) {
            $OriginalHashes[$File] = (
                Get-FileHash -LiteralPath $File -Algorithm SHA256
            ).Hash
        }

        & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-Null

        foreach ($File in $ProtectedFiles) {
            $CurrentHash = (
                Get-FileHash -LiteralPath $File -Algorithm SHA256
            ).Hash

            $CurrentHash | Should -BeExactly $OriginalHashes[$File]
        }
    }
}
