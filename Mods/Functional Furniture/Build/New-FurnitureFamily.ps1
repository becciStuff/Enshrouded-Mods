# Windows PowerShell 5.1. Generate a new furniture family for review.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-z][a-z0-9-]{0,55}$')][string]$Key,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Name,
    [Parameter(Mandatory)][ValidatePattern('^Prop_[A-Za-z0-9_]+$')][string]$OriginalItem,
    [Parameter(Mandatory)][string]$OutputPath,
    [string]$Category,
    [switch]$RegisterMenu
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Format-BlockJson.ps1')
$root = Split-Path -Parent $PSScriptRoot
$reference = Get-Content -LiteralPath (Join-Path $root 'blocks\carved-wooden-small-cabinet.json') -Raw | ConvertFrom-Json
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
$menuPath = Join-Path $root 'blocks\menus.json'
$encoding = New-Object System.Text.UTF8Encoding($false)
if ($RegisterMenu) {
    $blocksPath = (Get-Item -LiteralPath (Join-Path $root 'blocks')).FullName
    if ($parent -ne $blocksPath -or [IO.Path]::GetExtension($fullPath) -ne '.json') {
        throw 'Menu registration requires a new JSON file directly in blocks.'
    }
    $oldMenu = [IO.File]::ReadAllText($menuPath)
    $menu = $oldMenu | ConvertFrom-Json
    $tabs = $menu.menus.'furniture-menu'.tabs
    if ([string]::IsNullOrWhiteSpace($Category)) {
        throw 'Menu registration requires -Category (a tab key from menus.json).'
    }
    $tab = @($tabs | Where-Object { $_.key -eq $Category })
    if ($tab.Count -ne 1) { throw "Missing or ambiguous menu tab: $Category" }
    foreach ($kind in @('functional','magical')) {
        $set = @($tab[0].sets | Where-Object { $_.key -eq "$kind-storage" })
        if ($set.Count -ne 1) { throw "Missing or ambiguous menu set: $kind-storage" }
        $menuKey = if ($kind -eq 'magical') { "$Key-magical" } else { $Key }
        foreach ($t in $tabs) {
            foreach ($group in $t.sets) {
                if ($group.recipes -contains $menuKey) { throw "Menu key already exists: $menuKey" }
            }
        }
        if (@($tab[0].sets | ForEach-Object { $_.recipes }).Count -ge 512) { throw "Menu tab full: $Category" }
        $set[0].recipes = @($set[0].recipes) + $menuKey
    }
    $newMenu = (Format-BlockJson ($menu | ConvertTo-Json -Depth 30 -Compress)) + [Environment]::NewLine
}
$familyJson = (Format-BlockJson ($result | ConvertTo-Json -Depth 30 -Compress)) + [Environment]::NewLine
[IO.File]::WriteAllText($fullPath, $familyJson, $encoding)
if ($RegisterMenu) {
    try {
        [IO.File]::WriteAllText($menuPath, $newMenu, $encoding)
    } catch {
        [IO.File]::WriteAllText($menuPath, $oldMenu, $encoding)
        Remove-Item -LiteralPath $fullPath
        throw
    }
    Write-Host 'Registered both workbench menu entries.'
}
Write-Host "Generated $fullPath (8 containers, 10 native recipes)."
if (-not $RegisterMenu) { Write-Host 'Review only: menu unchanged.' }
Write-Host 'Prepare-Mod.ps1 generates upgrade references before deployment.'
