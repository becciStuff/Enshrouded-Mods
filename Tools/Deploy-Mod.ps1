param(
    [Parameter(Mandatory = $true)]
    [string]$Mod,

    [Parameter(Mandatory = $true)]
    [string]$Server
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$kiln = Join-Path $PSScriptRoot "Kiln CLI\kiln.exe"
$modPath = Join-Path $repoRoot "Mods\$Mod"

if (-not (Test-Path -LiteralPath $kiln -PathType Leaf)) {
    throw "Kiln CLI not found: $kiln"
}

if (-not (Test-Path -LiteralPath $modPath -PathType Container)) {
    throw "Mod directory not found: $modPath"
}

if (-not (Test-Path -LiteralPath $Server -PathType Container)) {
    throw "Game directory not found: $Server"
}

$projects = @(
    Get-ChildItem -LiteralPath $modPath -Filter "*.csproj" -File
)

if ($projects.Count -ne 1) {
    throw "Expected exactly one .csproj in $modPath"
}

$project = $projects[0].FullName

$prepare = Join-Path $modPath 'Build\Prepare-Mod.ps1'
if (Test-Path -LiteralPath $prepare -PathType Leaf) {
    Write-Host "Preparing mod: $Mod" -ForegroundColor Cyan
    & $prepare
}

$original = [System.IO.File]::ReadAllText($project)

$match = [regex]::Match(
    $original,
    '<Version>(\d+)\.(\d+)\.(\d+)</Version>'
)

if (-not $match.Success) {
    throw "Could not find a valid project version."
}

$oldVersion = "$($match.Groups[1]).$($match.Groups[2]).$($match.Groups[3])"
$patch = [int]$match.Groups[3].Value + 1
$newVersion = "$($match.Groups[1]).$($match.Groups[2]).$patch"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Kiln Mod Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Mod:     $Mod"
Write-Host "Version: $oldVersion -> $newVersion"
Write-Host "Target:  $Server"
Write-Host ""

$updated = $original.Replace(
    "<Version>$oldVersion</Version>",
    "<Version>$newVersion</Version>"
)

[System.IO.File]::WriteAllText($project, $updated)

Write-Host "Deploying with hot reload (--reload)..." -ForegroundColor Cyan

& $kiln deploy $modPath --server $Server --reload

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "Deployment failed." -ForegroundColor Red
    Write-Host "Project version retained at $newVersion." -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " Deployment successful" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "Mod:     $Mod"
Write-Host "Version: $newVersion"
Write-Host ""