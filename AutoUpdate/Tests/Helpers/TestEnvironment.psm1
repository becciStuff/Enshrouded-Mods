function New-UpdaterTestEnvironment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$TestDrive
    )

    $ErrorActionPreference = 'Stop'

    $Root = Join-Path $TestDrive ([guid]::NewGuid().ToString())

    $Environment = [PSCustomObject]@{
        Root            = $Root
        ConfigPath      = Join-Path $Root 'config.json'
        ModRoot         = Join-Path $Root 'Mods'
        CliDirectory    = Join-Path $Root 'CLI'
        BackupDirectory = Join-Path $Root 'Backups'
    }

    foreach ($Path in @(
            $Environment.Root
            $Environment.ModRoot
            $Environment.CliDirectory
            $Environment.BackupDirectory
        )) {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }

    return $Environment
}

Export-ModuleMember -Function New-UpdaterTestEnvironment