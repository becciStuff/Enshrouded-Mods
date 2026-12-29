[CmdletBinding()]
param(
    [ValidateSet('Regression', 'Integration')]
    [string]$Suite = 'Regression'
)

$ErrorActionPreference = 'Stop'

$RequiredPesterVersion = '6.3.0'

Import-Module Pester `
    -RequiredVersion $RequiredPesterVersion `
    -ErrorAction Stop `
    -DisableNameChecking

$TestPath = Join-Path $PSScriptRoot $Suite

if (-not (Test-Path -LiteralPath $TestPath -PathType Container)) {
    throw "Test suite directory not found: $TestPath"
}

$TestFiles = @(Get-ChildItem -LiteralPath $TestPath `
        -Filter '*.Tests.ps1' -File -Recurse)

if ($TestFiles.Count -eq 0) {
    throw "No test files found in suite: $Suite"
}

Write-Host "`nKILN UPDATER TEST HARNESS" -ForegroundColor Cyan
Write-Host "Suite:      $Suite"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"
Write-Host "Pester:     $RequiredPesterVersion"
Write-Host ''

$Configuration = New-PesterConfiguration
$Configuration.Run.Path = $TestPath
$Configuration.Run.PassThru = $true
$Configuration.Output.Verbosity = 'Detailed'

$Result = Invoke-Pester -Configuration $Configuration

if ($Result.Result -ne 'Passed' -or $Result.PassedCount -eq 0) {
    exit 1
}

exit 0