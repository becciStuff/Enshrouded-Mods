[CmdletBinding()]
param(
    [string]$CataloguePath = (Join-Path $env:LOCALAPPDATA 'Kiln\catalog\client.json'),
    [string]$OutputDirectory = (Join-Path $PSScriptRoot 'Output')
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $CataloguePath -PathType Leaf)) {
    throw "Catalogue not found: $CataloguePath"
}
$data = Get-Content -LiteralPath $CataloguePath -Raw -Encoding UTF8 | ConvertFrom-Json
$sections = @('items','templates','recipes','workshops')
foreach ($section in $sections) {
    $property = $data.sections.PSObject.Properties[$section]
    $count = $data.counts.PSObject.Properties[$section]
    if ($null -eq $property -or $null -eq $count) { throw "Missing section or count: $section" }
    if (@($property.Value).Count -ne $count.Value) { throw "Source count mismatch: $section" }
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
function Export-Records {
    param([string]$FileName, [object[]]$Records, [object[]]$Columns)
    $path = Join-Path $OutputDirectory $FileName
    $Records | Select-Object -Property $Columns | Export-Csv -LiteralPath $path -NoTypeInformation -Encoding UTF8
    $actual = @(Import-Csv -LiteralPath $path -Encoding UTF8).Count
    if ($actual -ne $Records.Count) { throw "Export count mismatch: $FileName" }
    Write-Host ("{0}: {1} records" -f $FileName, $actual)
}
$itemColumns = @('displayName','name','id','guid','kind','description','icon','tier','maxStack','rarity','generateRarity','registered')
Export-Records 'AllItems.csv' @($data.sections.items) $itemColumns
$placement = @($data.sections.items | Where-Object { $_.kind -eq 'BuildTools' })
Export-Records 'PlacementItems.csv' $placement $itemColumns
Export-Records 'EntityTemplates.csv' @($data.sections.templates) @('name','id','guid','family',@{Name='components';Expression={ ConvertTo-Json -InputObject $_.components -Compress -Depth 20 }})
Export-Records 'Recipes.csv' @($data.sections.recipes) @('displayName','name','id','guid','workshop','workshopName',@{Name='inputs';Expression={ ConvertTo-Json -InputObject $_.inputs -Compress -Depth 20 }},@{Name='outputs';Expression={ ConvertTo-Json -InputObject $_.outputs -Compress -Depth 20 }})
Export-Records 'Workshops.csv' @($data.sections.workshops) @('displayName','name','id','guid','kind')
Write-Host "Export complete: $OutputDirectory"
