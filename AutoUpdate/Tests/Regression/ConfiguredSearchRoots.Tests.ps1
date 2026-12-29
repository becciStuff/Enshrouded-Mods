BeforeAll {
    Import-Module (
        Join-Path $PSScriptRoot '../../Modules/KilnProjectManagement.psm1'
    ) -Force -ErrorAction Stop

    function Invoke-ConfiguredSearchRoots {
        param(
            $Draft,
            [bool]$HasModRootOverride,
            [string]$ModRoot,
            [string]$ConfigDirectory
        )

        Get-ConfiguredSearchRoots `
            -Draft $Draft `
            -HasModRootOverride $HasModRootOverride `
            -ModRoot $ModRoot `
            -ConfigDirectory $ConfigDirectory
    }
}
Describe 'Production configured search roots' {
    BeforeEach {
        $ConfigDirectory = $TestDrive
        $ModRoot = Join-Path $TestDrive 'Mods'
        $Draft = [pscustomobject]@{
            projects = [pscustomobject]@{
                searchDirectories = @('ProjectsA', 'ProjectsB')
            }
        }
    }

    It 'Uses ModRoot when an explicit override is supplied' {
        $Roots = @(Invoke-ConfiguredSearchRoots `
                -Draft $Draft `
                -HasModRootOverride $true `
                -ModRoot $ModRoot `
                -ConfigDirectory $ConfigDirectory)

        $Roots.Count | Should -Be 1
        $Roots[0] | Should -BeExactly $ModRoot
    }

    It 'Defaults to ModRoot when search directories are absent' {
        $Draft.projects.PSObject.Properties.Remove('searchDirectories')

        $Roots = @(Invoke-ConfiguredSearchRoots `
                -Draft $Draft `
                -HasModRootOverride $false `
                -ModRoot $ModRoot `
                -ConfigDirectory $ConfigDirectory)

        $Roots.Count | Should -Be 1
        $Roots[0] | Should -BeExactly $ModRoot
    }

    It 'Resolves explicitly configured search directories' {
        $Roots = @(Invoke-ConfiguredSearchRoots `
                -Draft $Draft `
                -HasModRootOverride $false `
                -ModRoot $ModRoot `
                -ConfigDirectory $ConfigDirectory)

        $Roots.Count | Should -Be 2
        $Roots[0] | Should -BeExactly (
            Join-Path $ConfigDirectory 'ProjectsA'
        )
        $Roots[1] | Should -BeExactly (
            Join-Path $ConfigDirectory 'ProjectsB'
        )
    }
}