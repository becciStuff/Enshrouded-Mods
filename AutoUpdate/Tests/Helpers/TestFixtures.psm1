function Initialize-UpdaterTestConfiguration {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$TestDrive
    )

    $ErrorActionPreference = 'Stop'

    $EnvironmentModule = Join-Path $PSScriptRoot 'TestEnvironment.psm1'
    Import-Module $EnvironmentModule -ErrorAction Stop

    $TestsRoot = Split-Path -Parent $PSScriptRoot

    $FixturePath = Join-Path $TestsRoot `
        'Fixtures\Configurations\Valid.json'

    if (-not (Test-Path -LiteralPath $FixturePath -PathType Leaf)) {
        throw "Configuration fixture not found: $FixturePath"
    }

    $Environment = New-UpdaterTestEnvironment -TestDrive $TestDrive

    Copy-Item -LiteralPath $FixturePath `
        -Destination $Environment.ConfigPath `
        -ErrorAction Stop

    return $Environment
}

Export-ModuleMember -Function Initialize-UpdaterTestConfiguration