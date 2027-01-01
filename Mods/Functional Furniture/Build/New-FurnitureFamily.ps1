# Windows PowerShell 5.1. Generate a new furniture family for review.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-z][a-z0-9-]*$')][string]$Key,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Name,
    [Parameter(Mandatory)][ValidatePattern('^Prop_[A-Za-z0-9_]+$')][string]$OriginalItem,
    [Parameter(Mandatory)][string]$OutputPath
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$reference = Get-Content -LiteralPath (Join-Path $root 'blocks\carved-wooden.json') -Raw | ConvertFrom-Json
if (Test-Path -LiteralPath $OutputPath) { throw "Refusing to overwrite $OutputPath" }
if ($Key -eq 'carved-cabinet') { throw 'The reference family cannot be regenerated.' }
foreach ($file in Get-ChildItem -LiteralPath (Join-Path $root 'blocks') -Filter '*.json' -File) {
    $existing = Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json
    foreach ($section in @('containers','recipes')) {
        if ($existing.$section) {
            foreach ($p in $existing.$section.PSObject.Properties) {
                if ($p.Name -eq $Key -or $p.Name.StartsWith("$Key-")) { throw "Existing family/key conflict: $($p.Name)" }
            }
        }
    }
}
$result = [ordered]@{
    '$schema' = $reference.'$schema'
    format = $reference.format
    containers = [ordered]@{}
    recipes = [ordered]@{}
}
foreach ($section in @('containers','recipes')) {
    foreach ($p in $reference.$section.PSObject.Properties) {
        if ($p.Name -ne 'carved-cabinet' -and -not $p.Name.StartsWith('carved-cabinet-')) { continue }
        $newKey = $Key + $p.Name.Substring('carved-cabinet'.Length)
        $json = $p.Value | ConvertTo-Json -Depth 30
        $json = $json.Replace('Prop_Decoration_T1_Cabinet_Carved_Wooden', $OriginalItem)
        $json = $json.Replace('carved-cabinet', $Key)
        # Escape the display name as JSON before inserting it.
        $escapedName = ConvertTo-Json -InputObject $Name -Compress
        $json = $json.Replace('Carved Wooden Cabinet', $escapedName.Substring(1,$escapedName.Length-2))
        $block = $json | ConvertFrom-Json
        if ($section -eq 'containers') {
            $block.PSObject.Properties.Remove('tweakPlaced')
            if ($block.craftingStock) {
                $block.description = 'Enchanted furniture that makes stored materials available for crafting.'
            } else {
                $block.description = 'Furniture providing practical household storage.'
            }
        }
        $result[$section][$newKey] = $block
    }
}
if ($result.containers.Count -ne 8 -or $result.recipes.Count -ne 10) { throw 'Unexpected reference family structure.' }
foreach ($recipe in $result.recipes.Values) {
    if (-not $result.containers.Contains($recipe.output)) { throw "Missing output: $($recipe.output)" }
}
$fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
$parent = Split-Path -Parent $fullPath
if (-not (Test-Path -LiteralPath $parent -PathType Container)) { throw "Output directory does not exist: $parent" }
[System.IO.File]::WriteAllText($fullPath, ($result | ConvertTo-Json -Depth 30) + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Generated $fullPath (8 containers, 10 native recipes)."
Write-Host 'Review the file and add the two workbench menu keys before deployment. Prepare-Mod.ps1 generates upgrade references.'
