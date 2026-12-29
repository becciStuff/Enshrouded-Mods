function Read-UpdaterTestConfiguration {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [PSCustomObject]$Environment
    )

    $ErrorActionPreference = 'Stop'

    Get-Content -LiteralPath $Environment.ConfigPath `
        -Raw -Encoding UTF8 |
    ConvertFrom-Json
}

function Save-UpdaterTestConfiguration {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [PSCustomObject]$Environment,

        [Parameter(Mandatory)]
        [PSCustomObject]$Configuration
    )

    $ErrorActionPreference = 'Stop'

    $Configuration | ConvertTo-Json -Depth 10 |
    Set-Content -LiteralPath $Environment.ConfigPath `
        -Encoding UTF8
}

Export-ModuleMember -Function @(
    'Read-UpdaterTestConfiguration'
    'Save-UpdaterTestConfiguration'
)