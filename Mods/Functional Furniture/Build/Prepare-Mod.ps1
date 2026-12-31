$ErrorActionPreference = 'Stop'
$modPath = Split-Path -Parent $PSScriptRoot
$modId = 'becci-functional-furniture'
$zero = '00000000-0000-0000-0000-000000000000'

function Get-BlockGuid([string]$Kind, [string]$Name) {
    $hex = '6f6d2a4453c15c529d510a3c6e1f2b77'
    [byte[]]$ns = for ($i = 0; $i -lt 32; $i += 2) {
        [Convert]::ToByte($hex.Substring($i, 2), 16)
    }
    $sha = [Security.Cryptography.SHA1]::Create()
    try {
        [byte[]]$hash = $sha.ComputeHash([byte[]]($ns + [Text.Encoding]::UTF8.GetBytes("${modId}:${Kind}:$Name")))
    } finally { $sha.Dispose() }
    $hash[6] = ($hash[6] -band 15) -bor 80
    $hash[8] = ($hash[8] -band 63) -bor 128
    return ([guid]::ParseExact(([BitConverter]::ToString($hash, 0, 16).Replace('-', '')), 'N')).ToString()
}

# Format compact JSON without altering string contents or scalar values.
function Format-BlockJson([string]$Json) {
    $tokens = [regex]::Matches($Json, '"(?:\\.|[^"\\])*"|[{}\[\],:]|[^\s{}\[\],:"]+')
    $builder = New-Object System.Text.StringBuilder
    $depth = 0
    $newline = [Environment]::NewLine
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        $token = $tokens[$i].Value
        $previous = if ($i -gt 0) { $tokens[$i - 1].Value } else { '' }
        $next = if ($i + 1 -lt $tokens.Count) { $tokens[$i + 1].Value } else { '' }
        switch -CaseSensitive ($token) {
            { $_ -eq '{' -or $_ -eq '[' } {
                [void]$builder.Append($token)
                $depth++
                if ($next -ne '}' -and $next -ne ']') {
                    [void]$builder.Append($newline + ('  ' * $depth))
                }
            }
            { $_ -eq '}' -or $_ -eq ']' } {
                $depth--
                if ($previous -ne '{' -and $previous -ne '[') {
                    [void]$builder.Append($newline + ('  ' * $depth))
                }
                [void]$builder.Append($token)
            }
            ',' { [void]$builder.Append(',' + $newline + ('  ' * $depth)) }
            ':' { [void]$builder.Append(': ') }
            default { [void]$builder.Append($token) }
        }
    }
    return $builder.ToString()
}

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

foreach ($key in $containers.Keys | Sort-Object) {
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
            'UpgradeStorage.enchantConfig.recipeReference' = $zero
            'UpgradeStorage.enchantConfig.upgradedEntityTemplate' = $zero
            'UpgradeStorage.increaseSizeConfig.recipeReference' = Get-BlockGuid 'recipe' "recipes/$enlargeKey"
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
            } elseif ($property.Value -ne $expected[$field]) {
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
        'UpgradeStorage.enchantConfig.recipeReference' = $recipeGuid
        'UpgradeStorage.enchantConfig.upgradedEntityTemplate' = $templateName
        'UpgradeStorage.increaseSizeConfig.recipeReference' = $zero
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
        } elseif ($property.Value -ne $expected[$field] -and -not ($field -eq 'UpgradeStorage.enchantConfig.upgradedEntityTemplate' -and $property.Value -eq $templateGuid)) {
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
