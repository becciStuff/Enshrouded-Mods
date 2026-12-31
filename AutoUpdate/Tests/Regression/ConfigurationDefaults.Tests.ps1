BeforeAll {
    $UpdaterPath = Join-Path $PSScriptRoot '../../Update-Kiln.ps1'

    Import-Module (
        Join-Path $PSScriptRoot '../Helpers/TestFixtures.psm1'
    ) -Force
    Import-Module (
        Join-Path $PSScriptRoot '../Helpers/TestConfiguration.psm1'
    ) -Force -ErrorAction Stop
}

Describe 'Updater backwards-compatible configuration defaults' {

    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration -TestDrive $TestDrive

        $Config = Read-UpdaterTestConfiguration -Environment $Environment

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

    It 'Enables all update components when the components section is absent' {
        $Config.PSObject.Properties.Remove('components')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Standalone CLI: Enabled'
        $Output | Should -Match 'Kiln templates: Enabled'
        $Output | Should -Match 'VS Code extension: Enabled'
    }

    It 'Enables unspecified components while preserving explicitly disabled components' {
        $Config.components.PSObject.Properties.Remove('templates')
        $Config.components.PSObject.Properties.Remove('vscodeExtension')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Standalone CLI: Disabled'
        $Output | Should -Match 'Kiln templates: Enabled'
        $Output | Should -Match 'VS Code extension: Enabled'
    }

    It 'Preserves explicitly enabled and disabled component settings' {
        $Config.components.cli = $true
        $Config.components.templates = $false
        $Config.components.vscodeExtension = $true

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Standalone CLI: Enabled'
        $Output | Should -Match 'Kiln templates: Disabled'
        $Output | Should -Match 'VS Code extension: Enabled'
    }

    It 'Enables automatic discovery when the projects section is absent' {
        $Config.PSObject.Properties.Remove('projects')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Automatic discovery: True'
    }

    It 'Enables automatic discovery when only its setting is absent' {
        $Config.projects.PSObject.Properties.Remove('autoDiscover')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Automatic discovery: True'
    }

    It 'Preserves explicitly disabled automatic discovery' {
        $Config.projects.autoDiscover = $false
        $Config.projects.PSObject.Properties.Remove('searchDirectories')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Automatic discovery: False'
    }

    It 'Defaults the project search directory to ModRoot' {
        $Config.projects.PSObject.Properties.Remove('searchDirectories')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("$($Environment.ModRoot) [Exists]")
        )
    }

    It 'Preserves explicitly configured project search directories' {
        $CustomSearchRoot = Join-Path $Environment.Root 'CustomProjects'

        New-Item -ItemType Directory -Path $CustomSearchRoot |
        Out-Null

        $Config.projects.searchDirectories = @('CustomProjects')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match (
            [regex]::Escape("$CustomSearchRoot [Exists]")
        )

        $Output | Should -Not -Match (
            [regex]::Escape("$($Environment.ModRoot) [Exists]")
        )
    }

    It 'Defaults to no registered projects when the setting is absent' {
        $Config.projects.PSObject.Properties.Remove('registered')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'No registered projects.'
    }

    It 'Loads a minimal legacy configuration with the expected defaults' {
        $Config.PSObject.Properties.Remove('components')
        $Config.PSObject.Properties.Remove('projects')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $Output = & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-String

        $Output | Should -Match 'Schema version: 1'
        $Output | Should -Match 'Standalone CLI: Enabled'
        $Output | Should -Match 'Kiln templates: Enabled'
        $Output | Should -Match 'VS Code extension: Enabled'
        $Output | Should -Match 'Automatic discovery: True'
        $Output | Should -Match 'No registered projects.'

        $Output | Should -Match (
            [regex]::Escape("$($Environment.ModRoot) [Exists]")
        )
    }

    It 'Does not rewrite a legacy configuration to include default settings' {
        $Config.PSObject.Properties.Remove('components')
        $Config.PSObject.Properties.Remove('projects')

        Save-UpdaterTestConfiguration -Environment $Environment -Configuration $Config

        $OriginalHash = (
            Get-FileHash -LiteralPath $Environment.ConfigPath -Algorithm SHA256
        ).Hash

        & $UpdaterPath -ViewConfiguration `
            -ConfigPath $Environment.ConfigPath 6>&1 | Out-Null

        $CurrentHash = (
            Get-FileHash -LiteralPath $Environment.ConfigPath -Algorithm SHA256
        ).Hash

        $CurrentHash | Should -BeExactly $OriginalHash

        $SavedConfig = Get-Content -LiteralPath $Environment.ConfigPath `
            -Raw -Encoding UTF8 | ConvertFrom-Json

        $SavedConfig.PSObject.Properties.Name |
        Should -Not -Contain 'components'

        $SavedConfig.PSObject.Properties.Name |
        Should -Not -Contain 'projects'
    }
}
