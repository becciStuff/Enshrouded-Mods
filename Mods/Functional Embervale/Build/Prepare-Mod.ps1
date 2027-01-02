$ErrorActionPreference = 'Stop'
$modPath = Split-Path -Parent $PSScriptRoot
$modId = 'becci-functional-embervale'
$zero = '00000000-0000-0000-0000-000000000000'

function Get-BlockGuid([string]$Kind, [string]$Name) {
    $hex = '6f6d2a4453c15c529d510a3c6e1f2b77'
    [byte[]]$ns = for ($i = 0; $i -lt 32; $i += 2) {
        [Convert]::ToByte($hex.Substring($i, 2), 16)
    }
    $sha = [Security.Cryptography.SHA1]::Create()
    try {
        [byte[]]$hash = $sha.ComputeHash([byte[]]($ns + [Text.Encoding]::UTF8.GetBytes("${modId}:${Kind}:$Name")))
    }
    finally { $sha.Dispose() }
    $hash[6] = ($hash[6] -band 15) -bor 80
    $hash[8] = ($hash[8] -band 63) -bor 128
    return ([guid]::ParseExact(([BitConverter]::ToString($hash, 0, 16).Replace('-', '')), 'N')).ToString()
}

# Format compact JSON without altering string contents or scalar values.
. (Join-Path $PSScriptRoot 'Format-BlockJson.ps1')

$documents = @()
$containers = @{}
$recipes = @{}
foreach ($file in Get-ChildItem -LiteralPath (Join-Path $modPath 'blocks') -Filter '*.json' -File) {
    $doc = [pscustomobject]@{ Path = $file.FullName; Data = (Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json); Changed = $false }
    $documents += $doc
    foreach ($section in @('containers', 'recipes')) {
        $index = if ($section -eq 'containers') { $containers } else { $recipes }
        if ($null -eq $doc.Data.$section) { continue }
        foreach ($entry in $doc.Data.$section.PSObject.Properties) {
            if ($index.ContainsKey($entry.Name)) { throw "Duplicate $section block: $($entry.Name)" }
            $index[$entry.Name] = @{ Block = $entry.Value; Document = $doc }
        }
    }
}

# Shared upgrade routes for converted furniture.
# Other furniture continues to use its dedicated recipes.
$sharedUpgradeRoutes = @{
    'carved-cabinet'            = @{
        Enchant = @('shared-enchantment-24', 'carved-cabinet-magical')
        Expand  = @('shared-expansion-32', 'carved-cabinet-32')
    }
    'carved-cabinet-32'         = @{
        Enchant = @('shared-enchantment-32', 'carved-cabinet-32-magical')
        Expand  = @('shared-expansion-40', 'carved-cabinet-40')
    }
    'carved-cabinet-40'         = @{
        Enchant = @('shared-enchantment-40', 'carved-cabinet-40-magical')
        Expand  = @('shared-expansion-56', 'carved-cabinet-56')
    }
    'carved-cabinet-56'         = @{
        Enchant = @('shared-enchantment-56', 'carved-cabinet-56-magical')
    }
    'carved-cabinet-magical'    = @{
        Expand = @('shared-magical-expansion-32', 'carved-cabinet-32-magical')
    }
    'carved-cabinet-32-magical' = @{
        Expand = @('shared-magical-expansion-40', 'carved-cabinet-40-magical')
    }
    'carved-cabinet-40-magical' = @{
        Expand = @('shared-magical-expansion-56', 'carved-cabinet-56-magical')
    }
    'carved-cabinet-56-magical' = @{}
}

function Test-SharedUpgradeReferences([string]$Key) {
    $block = $containers[$Key].Block
    $routes = $sharedUpgradeRoutes[$Key]

    foreach ($kind in @('Enchant', 'Expand')) {
        $config = if ($kind -eq 'Enchant') {
            'UpgradeStorage.enchantConfig'
        }
        else {
            'UpgradeStorage.increaseSizeConfig'
        }

        $recipeGuid = $zero
        $templateName = $zero

        if ($routes.ContainsKey($kind)) {
            $recipeKey = $routes[$kind][0]
            $targetKey = $routes[$kind][1]

            if (-not $recipes.ContainsKey($recipeKey)) {
                throw "Missing shared recipe: $recipeKey"
            }

            if (-not $containers.ContainsKey($targetKey)) {
                throw "Missing shared upgrade target: $targetKey"
            }

            $recipe = $recipes[$recipeKey].Block
            $target = $containers[$targetKey].Block

            if ($recipe.station -ne '0xfd28ca06' -or
                $recipe.identity -or $recipe.was) {
                throw "Invalid shared recipe: $recipeKey"
            }

            $expectedOutput = $recipeKey.Substring(7)
            $expectedOutput = $expectedOutput -replace '^(magical-expansion|expansion|enchantment)-', '$1-token-'

            if ($recipe.output -cne $expectedOutput) {
                throw "Unexpected shared recipe output: $recipeKey"
            }

            if ($target.visual.like -ne $block.visual.like) {
                throw "Shared upgrade changes furniture appearance: $Key"
            }

            if ($kind -eq 'Enchant') {
                if ($target.slots -ne $block.slots -or
                    $block.craftingStock -or
                    -not $target.craftingStock -or
                    -not $target.areaDeposit) {
                    throw "Invalid shared enchantment target: $targetKey"
                }
            }
            else {
                if ($target.slots -le $block.slots -or
                    $target.craftingStock -ne $block.craftingStock -or
                    $target.areaDeposit -ne $block.areaDeposit) {
                    throw "Invalid shared expansion target: $targetKey"
                }
            }

            $recipeGuid = Get-BlockGuid 'recipe' "recipes/$recipeKey"
            $templateName = "$modId.$targetKey.prop"
        }

        $actualTemplate = $block.tweakPlaced."$config.upgradedEntityTemplate"
        $actualRecipe = $block.tweakPlaced."$config.recipeReference"

        if ($actualTemplate -ne $templateName) {
            throw "Incorrect shared upgrade template for ${Key}: $kind"
        }

        if ($actualRecipe -ne $recipeGuid) {
            # Terminal variants may omit unused recipe references.
            if (-not ($recipeGuid -eq $zero -and
                    [string]::IsNullOrEmpty($actualRecipe))) {
                throw "Incorrect shared recipe reference for ${Key}: $kind"
            }
        }
    }

    Write-Host "Validated shared upgrade references: $Key"
}

foreach ($key in $containers.Keys | Sort-Object) {
    if ($sharedUpgradeRoutes.ContainsKey($key)) {
        Test-SharedUpgradeReferences $key
        continue
    }
    if ($key.EndsWith('-magical')) {
        $entry = $containers[$key]
        $block = $entry.Block
        $enlargeKey = "$key-enlarge"
        if (-not $recipes.ContainsKey($enlargeKey)) { continue }
        $enlarge = $recipes[$enlargeKey].Block
        $targetKey = [string]$enlarge.output
        if (-not $containers.ContainsKey($targetKey) -or $enlarge.station -ne '0xfd28ca06' -or $enlarge.identity -or $enlarge.was -or $block.was) {
            throw "Invalid magical enlargement recipe: $enlargeKey"
        }
        $target = $containers[$targetKey].Block
        if ($target.was -or $target.slots -le $block.slots -or $target.visual.like -ne $block.visual.like -or -not $target.craftingStock -or -not $block.craftingStock -or $target.areaDeposit -ne $block.areaDeposit -or -not $targetKey.EndsWith('-magical')) {
            throw "Invalid magical enlargement target: $targetKey"
        }
        $expected = [ordered]@{
            'UpgradeStorage.enchantConfig.recipeReference'             = $zero
            'UpgradeStorage.enchantConfig.upgradedEntityTemplate'      = $zero
            'UpgradeStorage.increaseSizeConfig.recipeReference'        = Get-BlockGuid 'recipe' "recipes/$enlargeKey"
            'UpgradeStorage.increaseSizeConfig.upgradedEntityTemplate' = "$modId.$targetKey.prop"
        }
        if ($null -eq $block.tweakPlaced) {
            $block | Add-Member -NotePropertyName tweakPlaced -NotePropertyValue ([pscustomobject]@{}) -Force
        }
        foreach ($field in $expected.Keys) {
            $property = $block.tweakPlaced.PSObject.Properties[$field]
            if ($null -eq $property) {
                $block.tweakPlaced | Add-Member -NotePropertyName $field -NotePropertyValue $expected[$field]
                $entry.Document.Changed = $true
            }
            elseif ($property.Value -ne $expected[$field]) {
                throw "Conflicting reference for ${key}: $field ($($property.Value))"
            }
        }
        Write-Host "Validated magical enlargement references: $key"
        continue
    }
    $entry = $containers[$key]
    $block = $entry.Block
    $magicKey = "$key-magical"
    $recipeKey = "$key-enchant"
    if (-not $containers.ContainsKey($magicKey) -or -not $recipes.ContainsKey($recipeKey)) {
        throw "Missing magical container or enchant recipe for $key"
    }
    $magic = $containers[$magicKey].Block
    $recipe = $recipes[$recipeKey].Block
    if ($block.was -or $magic.was -or $recipe.was -or $recipe.identity) {
        throw "Explicit identity or renamed block requires manual review: $key"
    }
    if ($recipe.output -cne $magicKey -or $recipe.station -ne '0xfd28ca06') {
        throw "Unexpected enchant recipe output or station: $recipeKey"
    }
    $recipeGuid = Get-BlockGuid 'recipe' "recipes/$recipeKey"
    $templateGuid = Get-BlockGuid 'template' "$magicKey.prop"
    $templateName = "$modId.$magicKey.prop"
    $expected = [ordered]@{
        'UpgradeStorage.enchantConfig.recipeReference'             = $recipeGuid
        'UpgradeStorage.enchantConfig.upgradedEntityTemplate'      = $templateName
        'UpgradeStorage.increaseSizeConfig.recipeReference'        = $zero
        'UpgradeStorage.increaseSizeConfig.upgradedEntityTemplate' = $zero
    }
    # Explicit enlargement recipes are optional; validate the target and derive its references.
    $enlargeKey = "$key-enlarge"
    if ($recipes.ContainsKey($enlargeKey)) {
        $enlarge = $recipes[$enlargeKey].Block
        $targetKey = [string]$enlarge.output
        if (-not $containers.ContainsKey($targetKey) -or $enlarge.station -ne '0xfd28ca06' -or $enlarge.identity -or $enlarge.was) {
            throw "Invalid enlargement recipe: $enlargeKey"
        }
        $target = $containers[$targetKey].Block
        if ($target.was -or $target.slots -le $block.slots -or $target.visual.like -ne $block.visual.like -or $target.craftingStock -ne $block.craftingStock) {
            throw "Invalid enlargement target: $targetKey"
        }
        $expected['UpgradeStorage.increaseSizeConfig.recipeReference'] = Get-BlockGuid 'recipe' "recipes/$enlargeKey"
        $expected['UpgradeStorage.increaseSizeConfig.upgradedEntityTemplate'] = "$modId.$targetKey.prop"
    }
    if ($null -eq $block.tweakPlaced) {
        $block | Add-Member -NotePropertyName tweakPlaced -NotePropertyValue ([pscustomobject]@{}) -Force
    }
    foreach ($field in $expected.Keys) {
        $property = $block.tweakPlaced.PSObject.Properties[$field]
        if ($null -eq $property) {
            $block.tweakPlaced | Add-Member -NotePropertyName $field -NotePropertyValue $expected[$field]
            $entry.Document.Changed = $true
        }
        elseif ($property.Value -ne $expected[$field] -and -not ($field -eq 'UpgradeStorage.enchantConfig.upgradedEntityTemplate' -and $property.Value -eq $templateGuid)) {
            throw "Conflicting reference for ${key}: $field ($($property.Value))"
        }
    }
    Write-Host "Validated enchanting references: $key ($recipeGuid)"
}

# Validate every block before writing any file. Unchanged files are untouched.
foreach ($doc in $documents) {
    if ($doc.Changed) {
        $compact = $doc.Data | ConvertTo-Json -Depth 100 -Compress
        $json = Format-BlockJson $compact
        # Verify formatting did not alter the serialized data.
        $roundTrip = ($json | ConvertFrom-Json) | ConvertTo-Json -Depth 100 -Compress
        if ($roundTrip -cne $compact) { throw "JSON formatting changed data: $($doc.Path)" }
        [IO.File]::WriteAllText($doc.Path, $json + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))
        Write-Host "Prepared $($doc.Path)"
    }
}
