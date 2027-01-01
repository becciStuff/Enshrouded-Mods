param(
    [Parameter(Mandatory = $true)]
    [string]$Mod,

    [Parameter(Mandatory = $true)]
    [string]$Server,

    [switch]$Package
)

$ErrorActionPreference = "Stop"

# Functional Embervale uses verified package deployment; other mods remain opt-in.
if ($Mod -eq "Functional Embervale") {
    $Package = $true
}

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

# Require an explicit mod identity for package deployment and prevent shadowing.
if ($Package) {
    $idMatch = [regex]::Match($original, '<KilnModId>([a-z0-9][a-z0-9._-]*)</KilnModId>')
    if (-not $idMatch.Success) {
        throw "Package deployment requires an explicit KilnModId."
    }
    $devFolder = Join-Path $Server ("kiln\mods\" + $idMatch.Groups[1].Value)
    if (Test-Path -LiteralPath $devFolder) {
        throw "Move the existing development folder outside kiln/mods before package deployment: $devFolder"
    }
}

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

$deployArgs = @('deploy', $modPath, '--server', $Server, '--reload')
if ($Package) {
    $deployArgs += '--package'
}
& $kiln @deployArgs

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