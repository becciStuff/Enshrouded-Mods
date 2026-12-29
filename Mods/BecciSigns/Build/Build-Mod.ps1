$ErrorActionPreference = "Stop"

$mod = Split-Path -Parent $PSScriptRoot
$project = Join-Path $mod "BecciSigns.csproj"
$repoRoot = Split-Path -Parent (Split-Path -Parent $mod)
$kiln = Join-Path $repoRoot "Tools\Kiln CLI\kiln.exe"

if (-not (Test-Path -LiteralPath $kiln -PathType Leaf)) {
    throw "Kiln CLI not found at: $kiln"
}

# Read the current project version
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

Write-Host "Building $oldVersion -> $newVersion" -ForegroundColor Cyan

try {
    # Update the project version
    $updated = $original.Replace(
        "<Version>$oldVersion</Version>",
        "<Version>$newVersion</Version>"
    )

    [System.IO.File]::WriteAllText($project, $updated)

    # Build and package
    & $kiln pack $mod

    if ($LASTEXITCODE -ne 0) {
        throw "Kiln packaging failed."
    }

    $package = Join-Path $mod "bin\Debug\becci-signs-$newVersion.kiln"

    if (-not (Test-Path $package)) {
        throw "Expected package was not found."
    }
}
catch {
    [System.IO.File]::WriteAllText($project, $original)
    Write-Host "Version restored to $oldVersion" -ForegroundColor Yellow
    throw
}

Set-Clipboard -Value $package

Write-Host ""
Write-Host "Build successful: $newVersion" -ForegroundColor Green
Write-Host "Package path copied to clipboard."
Write-Host $package