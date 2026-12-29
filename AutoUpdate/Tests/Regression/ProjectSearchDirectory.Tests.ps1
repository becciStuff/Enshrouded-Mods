BeforeAll {
    Import-Module (
        Join-Path $PSScriptRoot '../../Modules/KilnProjectManagement.psm1'
    ) -Force -ErrorAction Stop

    function Invoke-ProjectSearchDirectory {
        param(
            $Draft,
            [string]$ProjectPath,
            [string]$ConfigDirectory,
            [bool]$HasModRootOverride = $false
        )

        Request-ProjectSearchDirectory `
            -Draft $Draft `
            -ProjectPath $ProjectPath `
            -ConfigDirectory $ConfigDirectory `
            -HasModRootOverride $HasModRootOverride
    }
}

Describe 'Production project search directory requests' {
    BeforeEach {
        $ConfigDirectory = $TestDrive

        $InsideProject = Join-Path $TestDrive 'Mods\Example\Example.csproj'
        $OutsideProject = Join-Path $TestDrive 'External\Example.csproj'
        $OutsideDirectory = Split-Path -Parent $OutsideProject

        $Draft = [pscustomobject]@{
            paths    = [pscustomobject]@{
                modRoot = 'Mods'
            }
            projects = [pscustomobject]@{
                searchDirectories = @('Mods')
            }
        }

        Mock Write-Host -ModuleName KilnProjectManagement {}
    }

    It 'Does not prompt for projects inside configured search directories' {
        Mock Read-Host -ModuleName KilnProjectManagement {
            throw 'Unexpected directory prompt.'
        }

        Invoke-ProjectSearchDirectory `
            -Draft $Draft `
            -ProjectPath $InsideProject `
            -ConfigDirectory $ConfigDirectory

        Should -Invoke Read-Host -ModuleName KilnProjectManagement -Times 0 -Exactly

        $Draft.projects.searchDirectories.Count | Should -Be 1
        $Draft.projects.searchDirectories[0] | Should -BeExactly 'Mods'
    }

    It 'Adds the directory when the user accepts the prompt' {
        Mock Read-Host -ModuleName KilnProjectManagement { 'y' }

        Invoke-ProjectSearchDirectory `
            -Draft $Draft `
            -ProjectPath $OutsideProject `
            -ConfigDirectory $ConfigDirectory

        Should -Invoke Read-Host -ModuleName KilnProjectManagement -Times 1 -Exactly

        $Draft.projects.searchDirectories.Count | Should -Be 2
        $Draft.projects.searchDirectories[0] | Should -BeExactly 'Mods'
        $Draft.projects.searchDirectories[1] | Should -BeExactly $OutsideDirectory
    }

    It 'Preserves the draft when the user declines the prompt' {
        Mock Read-Host -ModuleName KilnProjectManagement { 'n' }

        $Original = $Draft | ConvertTo-Json -Depth 20 -Compress

        Invoke-ProjectSearchDirectory `
            -Draft $Draft `
            -ProjectPath $OutsideProject `
            -ConfigDirectory $ConfigDirectory

        Should -Invoke Read-Host -ModuleName KilnProjectManagement -Times 1 -Exactly

        $Result = $Draft | ConvertTo-Json -Depth 20 -Compress
        $Result | Should -BeExactly $Original
    }

    It 'Warns about an active ModRoot override when adding a directory' {
        Mock Read-Host -ModuleName KilnProjectManagement { 'y' }
        Mock Write-Warning -ModuleName KilnProjectManagement {}

        Invoke-ProjectSearchDirectory `
            -Draft $Draft `
            -ProjectPath $OutsideProject `
            -ConfigDirectory $ConfigDirectory `
            -HasModRootOverride $true

        $Draft.projects.searchDirectories.Count | Should -Be 2
        $Draft.projects.searchDirectories[1] | Should -BeExactly $OutsideDirectory

        Should -Invoke Write-Warning -ModuleName KilnProjectManagement -Times 1 -Exactly -ParameterFilter {
            $Message -eq 'The current ModRoot override takes precedence over saved search directories.'
        }
    }
}