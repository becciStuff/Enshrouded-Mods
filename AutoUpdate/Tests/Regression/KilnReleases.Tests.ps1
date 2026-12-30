BeforeAll {
    $ModulePath = Join-Path $PSScriptRoot '../../Modules/KilnReleases.psm1'
    Import-Module $ModulePath -Force -ErrorAction Stop
}

Describe 'Production GitHub release retrieval' {
    BeforeEach {
        $global:GitHubCommandOutput = $null
        $global:GitHubCommandError = $null

        Mock Invoke-KilnGitHubCommand -ModuleName KilnReleases {
            if ($null -ne $global:GitHubCommandError) {
                throw $global:GitHubCommandError
            }
            return $global:GitHubCommandOutput
        }
    }

    AfterEach {
        Remove-Variable -Name GitHubCommandOutput -Scope Global -ErrorAction SilentlyContinue
        Remove-Variable -Name GitHubCommandError -Scope Global -ErrorAction SilentlyContinue
    }

    It 'Selects the newest valid release, including prereleases' {
        $global:GitHubCommandOutput = @'
[
  {"tagName":"v0.2.0-dev.33.41","isDraft":false,"isPrerelease":true,"publishedAt":"2026-12-28T10:00:00Z"},
  {"tagName":"v0.2.0-dev.33.43","isDraft":false,"isPrerelease":true,"publishedAt":"2026-12-30T10:00:00Z"},
  {"tagName":"v0.2.0-dev.33.99","isDraft":true,"isPrerelease":true,"publishedAt":"2026-12-31T10:00:00Z"},
  {"tagName":"notes-only","isDraft":false,"isPrerelease":false,"publishedAt":"2026-12-31T12:00:00Z"}
]
'@
        $Version = Get-KilnLatestRelease -Repository 'frostdev-io/Kiln'
        $Version | Should -BeExactly '0.2.0-dev.33.43'
        Should -Invoke Invoke-KilnGitHubCommand -ModuleName KilnReleases -Times 1 -Exactly -ParameterFilter {
            $Arguments -contains 'release' -and $Arguments -contains 'list' -and $Arguments -contains 'frostdev-io/Kiln'
        }
    }

    It 'Rejects a release list with no suitable releases' {
        $global:GitHubCommandOutput = @'
[
  {"tagName":"v0.2.0-dev.33.99","isDraft":true,"isPrerelease":true,"publishedAt":"2026-12-31T10:00:00Z"},
  {"tagName":"notes-only","isDraft":false,"isPrerelease":false,"publishedAt":"2026-12-31T12:00:00Z"}
]
'@
        { Get-KilnLatestRelease -Repository 'frostdev-io/Kiln' } |
            Should -Throw -ExpectedMessage '*No suitable Kiln release found*'
    }

    It 'Reports a GitHub CLI failure while listing releases' {
        $global:GitHubCommandError = 'GitHub CLI command failed with exit code 1.'
        { Get-KilnLatestRelease -Repository 'frostdev-io/Kiln' } |
            Should -Throw -ExpectedMessage '*GitHub CLI command failed*'
    }

    It 'Reports malformed release-list JSON' {
        $global:GitHubCommandOutput = '{not-json'
        { Get-KilnLatestRelease -Repository 'frostdev-io/Kiln' } |
            Should -Throw -ExpectedMessage '*Could not parse Kiln release information*'
    }

    It 'Finds the single VS Code extension asset and its version' {
        $global:GitHubCommandOutput = @'
{"assets":[{"name":"kiln-cli-windows-x86_64.exe"},{"name":"kiln-vscode-0.1.1.vsix"},{"name":"source.zip"}]}
'@
        $Asset = Get-KilnVsCodeReleaseAsset -Tag 'v0.2.0-dev.33.43' -Repository 'frostdev-io/Kiln'
        $Asset.AssetName | Should -BeExactly 'kiln-vscode-0.1.1.vsix'
        $Asset.Version | Should -BeExactly '0.1.1'
    }

    It 'Returns no extension asset when the release has none' {
        $global:GitHubCommandOutput = '{"assets":[{"name":"kiln-cli.exe"}]}'
        $Asset = Get-KilnVsCodeReleaseAsset -Tag 'v0.2.0-dev.33.43' -Repository 'frostdev-io/Kiln'
        $Asset.AssetName | Should -BeNullOrEmpty
        $Asset.Version | Should -BeExactly 'Unknown'
    }

    It 'Warns and returns no asset when multiple VS Code assets are present' {
        $global:GitHubCommandOutput = '{"assets":[{"name":"kiln-vscode-0.1.1.vsix"},{"name":"kiln-vscode-0.1.2.vsix"}]}'
        $Warnings = $null
        $Asset = Get-KilnVsCodeReleaseAsset -Tag 'v0.2.0-dev.33.43' -Repository 'frostdev-io/Kiln' -WarningVariable Warnings
        @($Warnings).Count | Should -Be 1
        $Warnings[0] | Should -BeExactly 'Multiple VS Code extension assets found.'
        $Asset.AssetName | Should -BeNullOrEmpty
        $Asset.Version | Should -BeExactly 'Unknown'
    }

    It 'Reports a GitHub CLI failure while inspecting release assets' {
        $global:GitHubCommandError = 'GitHub CLI command failed with exit code 1.'
        { Get-KilnVsCodeReleaseAsset -Tag 'v0.2.0-dev.33.43' -Repository 'frostdev-io/Kiln' } |
            Should -Throw -ExpectedMessage '*GitHub CLI command failed*'
    }
}
