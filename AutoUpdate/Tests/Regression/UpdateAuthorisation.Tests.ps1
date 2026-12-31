BeforeAll {
    $UpdaterPath = Join-Path $PSScriptRoot '../../Update-Kiln.ps1'
    Import-Module (Join-Path $PSScriptRoot '../Helpers/TestFixtures.psm1') -Force
}

Describe 'Updater transition authorisation before mutation' {
    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration -TestDrive $TestDrive
        $ProjectPath = Join-Path $Environment.ModRoot 'TestMod.csproj'
        $NuGetPath = Join-Path $Environment.ModRoot 'nuget.config'
        Set-Content -LiteralPath $NuGetPath -Value '<configuration><packageSources><add key="kiln-local" value="https://example.invalid/feed" /></packageSources><packageSourceMapping><packageSource key="kiln-local"><package pattern="Kiln.*" /></packageSource></packageSourceMapping></configuration>'
        $Config = Get-Content -LiteralPath $Environment.ConfigPath -Raw | ConvertFrom-Json
        $Config.projects.registered = @([PSCustomObject]@{
            name = 'TestMod'; path = 'Mods/TestMod.csproj'; enabled = $true; automaticUpdate = $true
        })
        $Config | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $Environment.ConfigPath -Encoding UTF8

        # Shadow external executables in the test scope; never invoke real tools.
        function dotnet {
            if (($args -join ' ') -ne 'new uninstall') { throw 'Unexpected dotnet operation in safety test' }
            $global:LASTEXITCODE = 0
        }
        function gh { throw 'Unexpected GitHub operation in safety test' }
        function code { throw 'Unexpected VS Code operation in safety test' }
        Mock Get-Command {
            Microsoft.PowerShell.Core\Get-Command -Name $Name -ErrorAction Stop
        }
        Mock Get-Command { [PSCustomObject]@{ Name = $Name } } -ParameterFilter { $Name -in @('gh','dotnet') }
        Mock Get-Command { return } -ParameterFilter { $Name -eq 'code' }
        Mock Invoke-RestMethod { throw 'TEST FEED BOUNDARY' }
        Mock Read-Host { throw 'Unexpected confirmation prompt' }
    }

    It 'Cancels an automatic project downgrade when consent is declined' {
        Set-Content -LiteralPath $ProjectPath -Value '<Project Sdk="Kiln.Sdk/0.2.0-dev.33.44" />'
        $Hash = (Get-FileHash -LiteralPath $ProjectPath).Hash
        $FeedHash = (Get-FileHash -LiteralPath $NuGetPath).Hash
        Mock Read-Host { 'n' } -ParameterFilter { $Prompt -like 'Authorise the listed downgrades*' }
        $Output = & $UpdaterPath -ConfigPath $Environment.ConfigPath -Update -Version '0.2.0-dev.33.39' 6>&1 | Out-String
        $Output | Should -Match 'Update cancelled'
        Should -Invoke Read-Host -Exactly -Times 1
        Should -Invoke Invoke-RestMethod -Exactly -Times 0
        (Get-FileHash -LiteralPath $ProjectPath).Hash | Should -BeExactly $Hash
        (Get-FileHash -LiteralPath $NuGetPath).Hash | Should -BeExactly $FeedHash
        @(Get-ChildItem -LiteralPath $Environment.BackupDirectory -Force).Count | Should -Be 0
    }

    It 'Cancels a channel switch even when downgrade permission is supplied' {
        Set-Content -LiteralPath $ProjectPath -Value '<Project Sdk="Kiln.Sdk/1.0.1-beta.1" />'
        Mock Read-Host { 'n' } -ParameterFilter { $Prompt -like 'Authorise the listed channel switches*' }
        $Output = & $UpdaterPath -ConfigPath $Environment.ConfigPath -Update -Version '0.2.0-dev.33.44' -AllowDowngrade 6>&1 | Out-String
        $Output | Should -Match 'Update cancelled'
        Should -Invoke Read-Host -Exactly -Times 1
        Should -Invoke Invoke-RestMethod -Exactly -Times 0
    }

    It 'Cancels a downgrade even when channel switch permission is supplied' {
        Set-Content -LiteralPath $ProjectPath -Value '<Project Sdk="Kiln.Sdk/1.0.1-beta.1" />'
        Mock Read-Host { 'n' } -ParameterFilter { $Prompt -like 'Authorise the listed downgrades*' }
        $Output = & $UpdaterPath -ConfigPath $Environment.ConfigPath -Update -Version '0.2.0-dev.33.44' -AllowChannelSwitch 6>&1 | Out-String
        $Output | Should -Match 'Update cancelled'
        Should -Invoke Read-Host -Exactly -Times 1
        Should -Invoke Invoke-RestMethod -Exactly -Times 0
    }

    It 'Reaches the feed boundary with both explicit permissions' {
        Set-Content -LiteralPath $ProjectPath -Value '<Project Sdk="Kiln.Sdk/1.0.1-beta.1" />'
        { & $UpdaterPath -ConfigPath $Environment.ConfigPath -Update -Version '0.2.0-dev.33.44' -AllowDowngrade -AllowChannelSwitch } | Should -Throw -ExpectedMessage '*TEST FEED BOUNDARY*'
        Should -Invoke Read-Host -Exactly -Times 0
        Should -Invoke Invoke-RestMethod -Exactly -Times 1
        @(Get-ChildItem -LiteralPath $Environment.BackupDirectory -Force).Count | Should -Be 0
    }

    It 'Reports risky transitions in check mode without prompting' {
        Set-Content -LiteralPath $ProjectPath -Value '<Project Sdk="Kiln.Sdk/1.0.1-beta.1" />'
        $Hash = (Get-FileHash -LiteralPath $ProjectPath).Hash
        $Output = & $UpdaterPath -ConfigPath $Environment.ConfigPath -CheckOnly -Version '0.2.0-dev.33.44' 3>&1 6>&1 | Out-String
        $Output | Should -Match 'downgrade: True, channel switch: True'
        $Output | Should -Match 'Check complete. No changes made.'
        Should -Invoke Read-Host -Exactly -Times 0
        Should -Invoke Invoke-RestMethod -Exactly -Times 0
        (Get-FileHash -LiteralPath $ProjectPath).Hash | Should -BeExactly $Hash
    }
}
