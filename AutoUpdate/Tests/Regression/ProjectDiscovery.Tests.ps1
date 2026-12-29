BeforeAll {
    Import-Module (
        Join-Path $PSScriptRoot '../Helpers/TestFixtures.psm1'
    ) -Force

    Import-Module (
        Join-Path $PSScriptRoot '../../Modules/KilnProjects.psm1'
    ) -Force -ErrorAction Stop

    function Invoke-ProjectDiscovery {
        param(
            [bool]$AutoDiscover,
            [string[]]$SearchRoots,
            [hashtable]$Registered
        )

        Find-KilnProjects `
            -AutoDiscover $AutoDiscover `
            -SearchRoots $SearchRoots `
            -Registered $Registered
    }

    function New-TestProject {
        param(
            [string]$Root,
            [string]$RelativePath,
            [string]$Sdk = 'Kiln.Sdk/0.2.0-dev.33.42'
        )

        $Path = Join-Path $Root $RelativePath
        $Directory = Split-Path -Parent $Path

        New-Item -ItemType Directory -Path $Directory -Force |
        Out-Null

        "<Project Sdk=`"$Sdk`"></Project>" |
        Set-Content -LiteralPath $Path -Encoding UTF8

        return (Get-Item -LiteralPath $Path).FullName
    }
}

Describe 'Production project discovery' {
    BeforeEach {
        $Environment = Initialize-UpdaterTestConfiguration `
            -TestDrive $TestDrive

        $SearchRoots = @($Environment.ModRoot)
        $Registered = @{}
    }

    It 'Discovers Kiln projects but excludes ordinary C# projects' {
        $KilnProject = New-TestProject `
            $Environment.ModRoot 'KilnMod/KilnMod.csproj'

        New-TestProject `
            $Environment.ModRoot 'Other/Other.csproj' `
            'Microsoft.NET.Sdk' | Out-Null

        $Results = @(Invoke-ProjectDiscovery `
                $true $SearchRoots $Registered)

        $Results.Count | Should -Be 1
        $Results[0].Path | Should -Be $KilnProject
        $Results[0].Name | Should -Be 'KilnMod'
        $Results[0].Version | Should -Be '0.2.0-dev.33.42'
        $Results[0].Folder | Should -Be (Split-Path $KilnProject)
        $Results[0].Config | Should -Be (
            Join-Path (Split-Path $KilnProject) 'nuget.config'
        )
    }

    It 'Excludes build, SDK and backup directories' {
        $Expected = New-TestProject `
            $Environment.ModRoot 'Valid/Valid.csproj'

        foreach ($Directory in @(
                'bin',
                'obj',
                '.git',
                'node_modules',
                'kiln-sdk',
                'SDK',
                'SDK Downloads',
                'Tools',
                'AutoUpdate',
                '.kiln-updater-backups',
                'Mod - Copy',
                'Mod - Backup',
                'Mod.backup'
            )) {
            New-TestProject `
                $Environment.ModRoot "$Directory/Ignored.csproj" |
            Out-Null
        }

        $Results = @(Invoke-ProjectDiscovery `
                $true $SearchRoots $Registered)

        $Results.Count | Should -Be 1
        $Results[0].Path | Should -Be $Expected
    }

    It 'Only includes registered projects when discovery is disabled' {
        $Expected = New-TestProject `
            $Environment.ModRoot 'Registered/Registered.csproj'

        New-TestProject `
            $Environment.ModRoot 'Other/Other.csproj' | Out-Null

        $Registered[$Expected] = @{
            enabled         = $true
            automaticUpdate = $false
        }

        $Results = @(Invoke-ProjectDiscovery `
                $false $SearchRoots $Registered)

        $Results.Count | Should -Be 1
        $Results[0].Path | Should -Be $Expected
    }

    It 'Excludes disabled registered projects from automatic discovery' {
        $Path = New-TestProject `
            $Environment.ModRoot 'Disabled/Disabled.csproj'

        $Registered[$Path] = @{
            enabled         = $false
            automaticUpdate = $false
        }

        $Results = @(Invoke-ProjectDiscovery `
                $true $SearchRoots $Registered)

        $Results.Count | Should -Be 0
    }

    It 'Does not duplicate discovered and registered projects' {
        $Path = New-TestProject `
            $Environment.ModRoot 'Duplicate/Duplicate.csproj'

        $Registered[$Path] = @{
            enabled         = $true
            automaticUpdate = $true
        }

        $Results = @(Invoke-ProjectDiscovery `
                $true $SearchRoots $Registered)

        $Results.Count | Should -Be 1
        $Results[0].Path | Should -Be $Path
    }

    It 'Preserves automatic, manual and unregistered update modes' {
        $Automatic = New-TestProject `
            $Environment.ModRoot 'Automatic/Automatic.csproj'

        $Manual = New-TestProject `
            $Environment.ModRoot 'Manual/Manual.csproj'

        New-TestProject `
            $Environment.ModRoot 'Unregistered/Unregistered.csproj' |
        Out-Null

        $Registered[$Automatic] = @{
            enabled         = $true
            automaticUpdate = $true
        }

        $Registered[$Manual] = @{
            enabled         = $true
            automaticUpdate = $false
        }

        $Results = @(Invoke-ProjectDiscovery `
                $true $SearchRoots $Registered)

        $Results.Count | Should -Be 3

        $ByName = @{}

        foreach ($Project in $Results) {
            $ByName[$Project.Name] = $Project
        }

        $ByName['Automatic'].Mode | Should -Be 'Automatic'
        $ByName['Automatic'].AutomaticUpdate | Should -BeTrue

        $ByName['Manual'].Mode | Should -Be 'Ask first'
        $ByName['Manual'].AutomaticUpdate | Should -BeFalse

        $ByName['Unregistered'].Mode | Should -Be 'Unregistered / ask'
        $ByName['Unregistered'].AutomaticUpdate | Should -BeFalse
    }

    It 'Skips missing registered projects and emits a warning' {
        $Path = Join-Path $Environment.ModRoot 'Missing.csproj'

        $Registered[$Path] = @{
            enabled         = $true
            automaticUpdate = $false
        }

        $Output = @(Invoke-ProjectDiscovery `
                $false $SearchRoots $Registered 3>&1)

        $Projects = @($Output | Where-Object {
                $_ -isnot [System.Management.Automation.WarningRecord]
            })

        $Warnings = @($Output | Where-Object {
                $_ -is [System.Management.Automation.WarningRecord]
            })

        $Projects.Count | Should -Be 0
        $Warnings.Count | Should -Be 1
        $Warnings[0].Message |
        Should -Be "Registered project not found; skipping: $Path"
    }

    It 'Rejects registered projects that do not use Kiln.Sdk' {
        $Path = New-TestProject `
            $Environment.ModRoot 'Invalid/Invalid.csproj' `
            'Microsoft.NET.Sdk'

        $Registered[$Path] = @{
            enabled         = $true
            automaticUpdate = $false
        }

        {
            Invoke-ProjectDiscovery `
                $false $SearchRoots $Registered
        } | Should -Throw -ExpectedMessage `
            "*Registered project does not use Kiln.Sdk*"
    }
}