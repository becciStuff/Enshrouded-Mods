
BeforeAll {
    Import-Module (
        Join-Path $PSScriptRoot '../../Modules/KilnProjectManagement.psm1'
    ) -Force -ErrorAction Stop
}

Describe 'Production project configuration saving' {

    BeforeEach {
        $ConfigDirectory = Join-Path $TestDrive (
            'Config-' + [guid]::NewGuid().ToString()
        )
        New-Item -ItemType Directory -Path $ConfigDirectory -Force |
        Out-Null

        $ConfigPath = Join-Path $ConfigDirectory 'kiln-config.json'

        $OriginalContent = @'
{
  "schemaVersion": 1,
  "name": "Original configuration"
}
'@

        [IO.File]::WriteAllText(
            $ConfigPath,
            $OriginalContent,
            [Text.UTF8Encoding]::new($false)
        )

        $Draft = [pscustomobject]@{
            schemaVersion = 1
            name          = 'Updated configuration'
        }

        Mock Write-Host {}
    }

    It 'Saves the updated configuration as valid JSON' {
        Save-ProjectSettings `
            -Draft $Draft `
            -ConfigPath $ConfigPath `
            -ConfigDirectory $ConfigDirectory

        $Saved = Get-Content -LiteralPath $ConfigPath -Raw |
        ConvertFrom-Json

        $Saved.name | Should -BeExactly 'Updated configuration'
        $Saved.schemaVersion | Should -Be 1
    }

    It 'Preserves the original configuration in a backup' {
        Save-ProjectSettings `
            -Draft $Draft `
            -ConfigPath $ConfigPath `
            -ConfigDirectory $ConfigDirectory

        $Backups = @(
            Get-ChildItem -LiteralPath $ConfigDirectory -Filter '*.backup'
        )

        $Backups.Count | Should -Be 1

        $BackupContent = Get-Content -LiteralPath $Backups[0].FullName -Raw

        $BackupContent | Should -BeExactly $OriginalContent
    }

    It 'Does not replace the original configuration when formatting validation fails' {
        Mock Format-ConfigurationJson {
            param([string]$Json)

            return '{"invalid":'
        } -ModuleName KilnProjectManagement

        {
            Save-ProjectSettings `
                -Draft $Draft `
                -ConfigPath $ConfigPath `
                -ConfigDirectory $ConfigDirectory
        } | Should -Throw '*Invalid object passed in*'

        $CurrentContent = Get-Content -LiteralPath $ConfigPath -Raw

        $CurrentContent | Should -BeExactly $OriginalContent

        $Backups = @(
            Get-ChildItem -LiteralPath $ConfigDirectory -Filter '*.backup'
        )

        $Backups.Count | Should -Be 0
    }

    It 'Removes temporary files after a successful save' {
        Save-ProjectSettings `
            -Draft $Draft `
            -ConfigPath $ConfigPath `
            -ConfigDirectory $ConfigDirectory

        $TemporaryFiles = @(
            Get-ChildItem -LiteralPath $ConfigDirectory -Filter '.kiln-config-*.tmp'
        )

        $TemporaryFiles.Count | Should -Be 0
    }

    
    It 'Removes temporary files when the atomic replacement fails' {
        Mock Write-Host {}

        Mock Invoke-ConfigurationFileReplace {
            param(
                [string]$Source,
                [string]$Destination,
                [string]$Backup
            )

            if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
                throw 'Temporary file was not created before replacement.'
            }

            throw 'Simulated replacement failure.'
        } -ModuleName KilnProjectManagement

        {
            Save-ProjectSettings `
                -Draft $Draft `
                -ConfigPath $ConfigPath `
                -ConfigDirectory $ConfigDirectory
        } | Should -Throw '*Simulated replacement failure*'

        $TemporaryFiles = @(
            Get-ChildItem -LiteralPath $ConfigDirectory `
                -Filter '.kiln-config-*.tmp'
        )

        $TemporaryFiles.Count | Should -Be 0

        $Backups = @(
            Get-ChildItem -LiteralPath $ConfigDirectory `
                -Filter '*.backup'
        )

        $Backups.Count | Should -Be 0

        $CurrentContent = Get-Content -LiteralPath $ConfigPath -Raw
        $CurrentContent | Should -BeExactly $OriginalContent
    }
}
