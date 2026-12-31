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

Describe 'Public Kiln manifest discovery' {
    BeforeEach {
        $global:KilnManifestFixtures = @{}
        Mock Get-KilnManifestResponse -ModuleName KilnReleases {
            if ($global:KilnManifestFixtures.ContainsKey($Uri)) {
                return $global:KilnManifestFixtures[$Uri]
            }
            return [PSCustomObject]@{ Status = 'NotFound'; Manifest = $null; Error = $null }
        }
    }

    AfterEach {
        Remove-Variable -Name KilnManifestFixtures -Scope Global -ErrorAction SilentlyContinue
    }

    It 'Prefers the stable manifest without checking dev' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/stable/latest.json'] = @{
            Status = 'OK'; Manifest = @{ version = '1.0.0'; kiln = @{ channel = 'stable' } }
        }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' | Should -BeExactly '1.0.0'
        Should -Invoke Get-KilnManifestResponse -ModuleName KilnReleases -Times 1 -Exactly
    }

    It 'Uses dev only when both stable sources return 404' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/dev/latest.json'] = @{
            Status = 'OK'; Manifest = @{ version = '0.2.0-dev.33.44'; kiln = @{ channel = 'dev' } }
        }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' | Should -BeExactly '0.2.0-dev.33.44'
        Should -Invoke Get-KilnManifestResponse -ModuleName KilnReleases -Times 3 -Exactly
    }

    It 'Uses the stable GitHub backup when the primary fails' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/stable/latest.json'] = @{
            Status = 'Failed'; Error = 'Network failure'
        }
        $global:KilnManifestFixtures['https://github.com/Kiln-Team/kiln/releases/latest/download/latest.json'] = @{
            Status = 'OK'; Manifest = @{ version = '1.0.0'; kiln = @{ channel = 'stable' } }
        }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' | Should -BeExactly '1.0.0'
    }

    It 'Uses the dev GitHub backup when the primary fails' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/dev/latest.json'] = @{
            Status = 'Failed'; Error = 'Network failure'
        }
        $global:KilnManifestFixtures['https://github.com/Kiln-Team/kiln/releases/download/updates-dev/latest.json'] = @{
            Status = 'OK'; Manifest = @{ version = '0.2.0-dev.33.44'; kiln = @{ channel = 'dev' } }
        }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' | Should -BeExactly '0.2.0-dev.33.44'
    }

    It 'Does not fall back to dev on an inconclusive stable lookup' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/stable/latest.json'] = @{
            Status = 'Failed'; Error = 'Network failure'
        }
        { Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' } | Should -Throw -ExpectedMessage '*Could not resolve Kiln stable channel*'
        Should -Invoke Get-KilnManifestResponse -ModuleName KilnReleases -Times 2 -Exactly
    }

    It 'Rejects a beta manifest returned by the public source' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/dev/latest.json'] = @{
            Status = 'OK'; Manifest = @{ version = '1.0.1+beta.1'; kiln = @{ channel = 'beta' } }
        }
        { Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' } | Should -Throw -ExpectedMessage '*Invalid version or channel*'
    }

    It 'Rejects malformed manifest content' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/stable/latest.json'] = @{
            Status = 'OK'; Manifest = 'not-json'
        }
        { Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' } | Should -Throw -ExpectedMessage '*Invalid version or channel*'
    }

    It 'Reports absence of all public manifests' {
        { Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' } | Should -Throw -ExpectedMessage '*No public Kiln release manifest found*'
    }

    It 'Does not fall back from explicit stable to dev' {
        { Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Channel stable } | Should -Throw -ExpectedMessage '*No Kiln stable release manifest found*'
        Should -Invoke Get-KilnManifestResponse -ModuleName KilnReleases -Times 2 -Exactly
    }

    It 'Normalises an explicitly selected beta version' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/beta/latest.json'] = @{
            Status = 'OK'; Manifest = @{ version = '1.0.1+beta.1'; kiln = @{ channel = 'beta'; beta = 1 } }
        }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Channel beta | Should -BeExactly '1.0.1-beta.1'
    }

    It 'Accepts a final release offered on the beta channel' {
        $global:KilnManifestFixtures['https://frostdev.io/kiln/updates/beta/latest.json'] = @{
            Status = 'OK'; Manifest = @{ version = '1.0.1'; kiln = @{ channel = 'stable' } }
        }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Channel beta | Should -BeExactly '1.0.1'
    }

    It 'Uses configured primary and fallback endpoints' {
        $Endpoints = @{ stable = @{ primary = 'https://example.org/primary'; fallback = 'https://example.org/backup' } }
        $global:KilnManifestFixtures['https://example.org/backup'] = @{
            Status = 'OK'; Manifest = @{ version = '1.0.0'; kiln = @{ channel = 'stable' } }
        }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Channel stable -Manifests $Endpoints | Should -BeExactly '1.0.0'
        Should -Invoke Get-KilnManifestResponse -ModuleName KilnReleases -Times 2 -Exactly
    }
}



Describe 'Release discovery configuration' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '../../Modules/KilnConfiguration.psm1') -Force
    }

    It 'Defaults legacy configuration to public release and official endpoints' {
        $Resolved = Resolve-KilnReleaseDiscovery $null
        $Resolved.Channel | Should -BeExactly 'release'
        $Resolved.Manifests.beta.primary | Should -BeExactly 'https://frostdev.io/kiln/updates/beta/latest.json'
    }

    It 'Preserves partial overrides and defaults remaining endpoints' {
        $Resolved = Resolve-KilnReleaseDiscovery @{ channel = 'beta'; manifests = @{ beta = @{ primary = 'https://example.org/beta' } } }
        $Resolved.Channel | Should -BeExactly 'beta'
        $Resolved.Manifests.beta.primary | Should -BeExactly 'https://example.org/beta'
        $Resolved.Manifests.beta.fallback | Should -BeExactly 'https://github.com/Kiln-Team/kiln/releases/download/updates-beta/latest.json'
    }

    It 'Rejects unsupported channel settings' {
        { Resolve-KilnReleaseDiscovery @{ channel = 'unknown' } } | Should -Throw -ExpectedMessage '*releaseDiscovery.channel*'
    }

    It 'Rejects insecure manifest URLs' {
        { Resolve-KilnReleaseDiscovery @{ manifests = @{ stable = @{ primary = 'http://example.org' } } } } | Should -Throw -ExpectedMessage '*absolute HTTPS URL*'
    }
}


Describe 'Numeric Kiln version comparison' {
    It 'Orders versions numerically: <Older> before <Newer>' -TestCases @(
        @{ Older = '0.2.0-dev.33.9'; Newer = '0.2.0-dev.33.44' }
        @{ Older = '0.2.0-dev.33.44'; Newer = '0.2.0-dev.34.1' }
        @{ Older = '0.2.0-dev.33'; Newer = '0.2.0-dev.33.1' }
        @{ Older = '1.0.1-beta.2'; Newer = '1.0.1-beta.10' }
        @{ Older = '1.0.1-beta.10'; Newer = '1.0.1' }
        @{ Older = '0.2.0-dev.33.44'; Newer = '1.0.0' }
        @{ Older = '0.2.0-dev.29+beta.3'; Newer = '0.2.0-dev.29' }
        @{ Older = '0.2.0-dev.29'; Newer = '0.2.0-dev.30-beta.1' }
        @{ Older = '0.2.0-dev.33.44'; Newer = '0.2.0' }
        @{ Older = '1.0.9'; Newer = '1.0.10-beta.1' }
    ) {
        param($Older, $Newer)
        Compare-KilnVersion -Left $Older -Right $Newer | Should -Be -1
        Compare-KilnVersion -Left $Newer -Right $Older | Should -Be 1
    }

    It 'Treats manifest and download beta notation as equivalent' {
        Compare-KilnVersion -Left '1.0.1+beta.1' -Right '1.0.1-beta.1' | Should -Be 0
    }

    It 'Accepts CLI output and GitHub tag prefixes' {
        Compare-KilnVersion -Left 'kiln 0.2.0-dev.33.42' -Right 'v0.2.0-dev.33.42' | Should -Be 0
    }

    It 'Rejects unknown installed versions rather than guessing' {
        { Compare-KilnVersion -Left 'Unknown' -Right '1.0.1' } | Should -Throw -ExpectedMessage '*Unrecognised Kiln version*'
    }

    It 'Rejects unsupported target suffixes' {
        { Compare-KilnVersion -Left '1.0.1' -Right '1.0.2-rc.1' } | Should -Throw -ExpectedMessage '*Unrecognised Kiln version*'
    }
}


Describe 'Kiln update transition safety' {
    It 'Classifies <Installed> to <Target>' -TestCases @(
        @{ Installed = '0.2.0-dev.33.9'; Target = '0.2.0-dev.33.44'; Action = 'Update'; Down = $false; Switch = $false }
        @{ Installed = '0.2.0-dev.33.44'; Target = '0.2.0-dev.33.9'; Action = 'Downgrade'; Down = $true; Switch = $false }
        @{ Installed = '1.0.1-beta.1'; Target = '0.2.0-dev.33.44'; Action = 'Downgrade'; Down = $true; Switch = $true }
        @{ Installed = '0.2.0-dev.33.44'; Target = '1.0.1-beta.1'; Action = 'Update'; Down = $false; Switch = $true }
        @{ Installed = '1.0.1-beta.1'; Target = '1.0.1'; Action = 'Update'; Down = $false; Switch = $true }
        @{ Installed = '0.2.0-dev.33.44'; Target = '1.0.0'; Action = 'Update'; Down = $false; Switch = $false }
        @{ Installed = '1.0.1-beta.10'; Target = '1.0.1-beta.2'; Action = 'Downgrade'; Down = $true; Switch = $false }
        @{ Installed = 'kiln 1.0.1'; Target = '1.0.1'; Action = 'Current'; Down = $false; Switch = $false }
    ) {
        param($Installed, $Target, $Action, $Down, $Switch)
        $Decision = Get-KilnUpdateDecision -Installed $Installed -Target $Target
        $Decision.Action | Should -BeExactly $Action
        $Decision.Downgrade | Should -Be $Down
        $Decision.ChannelSwitch | Should -Be $Switch
    }

    It 'Allows a confirmed fresh installation' {
        (Get-KilnUpdateDecision -Installed 'Not installed' -Target '1.0.1' -NotInstalled).Action | Should -BeExactly 'Install'
    }

    It 'Rejects an unknown installed version' {
        { Get-KilnUpdateDecision -Installed 'Unknown' -Target '1.0.1' } | Should -Throw
    }

    It 'Rejects an unknown target even for a fresh installation' {
        { Get-KilnUpdateDecision -Installed 'Not installed' -Target 'Unknown' -NotInstalled } | Should -Throw
    }
}

Describe 'Explicit GitHub tag discovery' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '../../Modules/KilnConfiguration.psm1') -Force
    }
    BeforeEach {
        $Discovery = Resolve-KilnReleaseDiscovery
        $global:TagPages = @(
            '[{"tag_name":"v0.2.0-dev.33.9","draft":false},{"tag_name":"v1.0.1-beta.1","draft":false},{"tag_name":"v9.0.0","draft":true}]'
            '[{"tag_name":"v0.2.0-dev.33.44","draft":false},{"tag_name":"updates-dev","draft":false}]'
        )
        Mock Invoke-KilnGitHubCommand -ModuleName KilnReleases { $global:TagPages }
        Mock Get-KilnManifestResponse -ModuleName KilnReleases { throw 'Unexpected manifest request' }
    }
    AfterEach {
        Remove-Variable TagPages -Scope Global -ErrorAction SilentlyContinue
    }
    It 'Defaults to manifest discovery' {
        $Discovery.Method | Should -BeExactly 'manifest'
    }
    It 'Selects numeric public dev version across pages and excludes beta and drafts' {
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Method tags -TagPatterns $Discovery.TagPatterns | Should -BeExactly '0.2.0-dev.33.44'
        Should -Invoke Get-KilnManifestResponse -ModuleName KilnReleases -Times 0 -Exactly
    }
    It 'Prefers stable when published' {
        $global:TagPages += '[{"tag_name":"v1.0.0","draft":false}]'
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Method tags -TagPatterns $Discovery.TagPatterns | Should -BeExactly '1.0.0'
    }
    It 'Does not switch explicit stable to dev' {
        { Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Channel stable -Method tags -TagPatterns $Discovery.TagPatterns } | Should -Throw -ExpectedMessage '*No matching*'
    }
    It 'Selects beta only when requested' {
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Channel beta -Method tags -TagPatterns $Discovery.TagPatterns | Should -BeExactly '1.0.1-beta.1'
    }
    It 'Honours custom patterns without allowing beta into public selection' {
        $Discovery = Resolve-KilnReleaseDiscovery @{ method = 'tags'; tagPatterns = @{ dev = '.*' } }
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Method $Discovery.Method -TagPatterns $Discovery.TagPatterns | Should -BeExactly '0.2.0-dev.33.44'
        $Discovery.TagPatterns.dev = '33\.9$'
        Get-KilnLatestRelease -Repository 'Kiln-Team/kiln' -Method tags -TagPatterns $Discovery.TagPatterns | Should -BeExactly '0.2.0-dev.33.9'
    }
    It 'Rejects invalid discovery method and invalid regex' {
        { Resolve-KilnReleaseDiscovery @{ method = 'automatic' } } | Should -Throw
        { Resolve-KilnReleaseDiscovery @{ tagPatterns = @{ dev = '[' } } } | Should -Throw
    }
}

Describe 'Distribution configuration' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '../../Modules/KilnConfiguration.psm1') -Force
    }
    It 'Preserves existing repository and feed defaults' {
        $Distribution = Resolve-KilnDistribution
        $Distribution.repository | Should -BeExactly 'Kiln-Team/kiln'
        $Distribution.feedUrlPattern.Replace('{version}','0.2.0-dev.33.44') | Should -BeExactly 'https://frostdev.io/kiln/downloads/0.2.0-dev.33.44/sdk/feed/index.json'
    }
    It 'Resolves the documented beta template package URL' {
        $Distribution = Resolve-KilnDistribution
        $Distribution.sdkDownloadUrlPattern.Replace('{version}','1.0.1-beta.1').Replace('{package}','Kiln.Templates') | Should -BeExactly 'https://frostdev.io/kiln/downloads/1.0.1-beta.1/sdk/Kiln.Templates.1.0.1-beta.1.nupkg'
    }
    It 'Preserves individual distribution overrides' {
        $Distribution = Resolve-KilnDistribution @{ repository = 'Example/Kiln'; feedUrlPattern = 'https://example.invalid/{version}/index.json' }
        $Distribution.repository | Should -BeExactly 'Example/Kiln'
        $Distribution.feedUrlPattern | Should -BeExactly 'https://example.invalid/{version}/index.json'
        $Distribution.sdkDownloadUrlPattern | Should -Match 'frostdev'
    }
    It 'Rejects invalid repository and insecure URL' {
        { Resolve-KilnDistribution @{ repository = 'https://example.invalid' } } | Should -Throw
        { Resolve-KilnDistribution @{ feedUrlPattern = 'http://example.invalid/{version}' } } | Should -Throw
    }
    It 'Rejects missing or unknown placeholders' {
        { Resolve-KilnDistribution @{ feedUrlPattern = 'https://example.invalid/index.json' } } | Should -Throw
        { Resolve-KilnDistribution @{ sdkDownloadUrlPattern = 'https://example.invalid/{version}/{other}' } } | Should -Throw
    }
}
