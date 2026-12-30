BeforeAll {
    Import-Module (
        Join-Path $PSScriptRoot '../../Modules/KilnProjectManagement.psm1'
    ) -Force -ErrorAction Stop
}

Describe 'Production interactive project management workflow' {
    BeforeEach {
        $ConfigDirectory = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $ConfigDirectory -Force | Out-Null
        $ModRoot = Join-Path $ConfigDirectory 'Mods'
        $ProjectDirectory = Join-Path $ModRoot 'TestMod'
        $ExternalDirectory = Join-Path $ConfigDirectory 'External'
        New-Item -ItemType Directory -Path $ProjectDirectory -Force | Out-Null
        New-Item -ItemType Directory -Path $ExternalDirectory -Force | Out-Null

        $ProjectPath = Join-Path $ProjectDirectory 'TestMod.csproj'
        Set-Content -LiteralPath $ProjectPath -Encoding UTF8 -Value '<Project Sdk="Kiln.Sdk/0.2.0-dev.33.42"></Project>'

        $ConfigPath = Join-Path $ConfigDirectory 'config.json'
        $Settings = [pscustomobject]@{
            schemaVersion = 1
            paths = [pscustomobject]@{
                modRoot = 'Mods'
                cliDirectory = 'CLI'
                backupDirectory = 'Backups'
            }
            projects = [pscustomobject]@{
                autoDiscover = $true
                searchDirectories = @('Mods')
                registered = @(
                    [pscustomobject]@{
                        name = 'Test Mod'
                        path = 'Mods/TestMod/TestMod.csproj'
                        enabled = $true
                        automaticUpdate = $false
                    }
                )
            }
        }
        [IO.File]::WriteAllText($ConfigPath, ($Settings | ConvertTo-Json -Depth 10), [Text.UTF8Encoding]::new($false))
        $global:KilnProjectManagementTestResponses = [System.Collections.Queue]::new()

        Mock Read-Host -ModuleName KilnProjectManagement {
            if ($null -eq $global:KilnProjectManagementTestResponses -or $global:KilnProjectManagementTestResponses.Count -eq 0) {
                throw 'Unexpected additional Read-Host prompt.'
            }
            return $global:KilnProjectManagementTestResponses.Dequeue()
        }
        Mock Wait-ForContinue -ModuleName KilnProjectManagement {}
        Mock Clear-Host -ModuleName KilnProjectManagement {}
        Mock Write-Host -ModuleName KilnProjectManagement {}
    }

    AfterEach {
        Remove-Variable -Name KilnProjectManagementTestResponses -Scope Global -ErrorAction SilentlyContinue
    }

    It 'Adds an existing search directory and saves the configuration' {
        $global:KilnProjectManagementTestResponses.Enqueue('A')
        $global:KilnProjectManagementTestResponses.Enqueue($ExternalDirectory)
        $global:KilnProjectManagementTestResponses.Enqueue('0')
        $Draft = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json

        Show-SearchDirectoryManager -Draft $Draft -ConfigPath $ConfigPath -ConfigDirectory $ConfigDirectory -HasModRootOverride $false -ModRoot $ModRoot -UpdaterVersion '0.4.4'

        $Saved = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $Saved.projects.searchDirectories.Count | Should -Be 2
        $Saved.projects.searchDirectories[1] | Should -BeExactly $ExternalDirectory
        @(Get-ChildItem -LiteralPath $ConfigDirectory -Filter '*.backup').Count | Should -Be 1
    }

    It 'Rejects a duplicate search directory without changing configuration' {
        $global:KilnProjectManagementTestResponses.Enqueue('A')
        $global:KilnProjectManagementTestResponses.Enqueue('Mods')
        $global:KilnProjectManagementTestResponses.Enqueue('0')
        $Original = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8
        $Draft = $Original | ConvertFrom-Json

        Show-SearchDirectoryManager -Draft $Draft -ConfigPath $ConfigPath -ConfigDirectory $ConfigDirectory -HasModRootOverride $false -ModRoot $ModRoot -UpdaterVersion '0.4.4'

        (Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8) | Should -BeExactly $Original
        @(Get-ChildItem -LiteralPath $ConfigDirectory -Filter '*.backup').Count | Should -Be 0
    }

    It 'Honours cancellation when removing a search directory' {
        $global:KilnProjectManagementTestResponses.Enqueue('R')
        $global:KilnProjectManagementTestResponses.Enqueue('1')
        $global:KilnProjectManagementTestResponses.Enqueue('n')
        $global:KilnProjectManagementTestResponses.Enqueue('0')
        $Original = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8
        $Draft = $Original | ConvertFrom-Json

        Show-SearchDirectoryManager -Draft $Draft -ConfigPath $ConfigPath -ConfigDirectory $ConfigDirectory -HasModRootOverride $false -ModRoot $ModRoot -UpdaterVersion '0.4.4'

        (Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8) | Should -BeExactly $Original
        @(Get-ChildItem -LiteralPath $ConfigDirectory -Filter '*.backup').Count | Should -Be 0
    }

    It 'Toggles a registered project setting and persists it' {
        $global:KilnProjectManagementTestResponses.Enqueue('1')
        $global:KilnProjectManagementTestResponses.Enqueue('1')
        $global:KilnProjectManagementTestResponses.Enqueue('0')

        Show-ProjectManager -ConfigPath $ConfigPath -ConfigDirectory $ConfigDirectory -HasModRootOverride $false -ModRoot $ModRoot -UpdaterVersion '0.4.4'

        $Saved = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $Saved.projects.registered[0].enabled | Should -BeFalse
        $Saved.projects.registered[0].name | Should -BeExactly 'Test Mod'
        $Saved.projects.registered[0].automaticUpdate | Should -BeFalse
        @(Get-ChildItem -LiteralPath $ConfigDirectory -Filter '*.backup').Count | Should -Be 1
    }
}
