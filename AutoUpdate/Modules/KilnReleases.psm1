function Invoke-KilnGitHubCommand {
    param(
        [Parameter(Mandatory)]
        [string[]]$Arguments
    )

    $Output = & gh @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "GitHub CLI command failed with exit code $LASTEXITCODE."
    }

    return $Output
}

function Get-KilnManifestResponse {
    param([Parameter(Mandatory)][string]$Uri)

    try {
        $Manifest = Invoke-RestMethod -Uri $Uri -TimeoutSec 30 -ErrorAction Stop
        return [PSCustomObject]@{ Status = 'OK'; Manifest = $Manifest; Error = $null }
    }
    catch {
        if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 404) {
            return [PSCustomObject]@{ Status = 'NotFound'; Manifest = $null; Error = $null }
        }
        return [PSCustomObject]@{ Status = 'Failed'; Manifest = $null; Error = $_.Exception.Message }
    }
}

function Get-KilnChannelVersion {
    param(
        [Parameter(Mandatory)][ValidateSet('stable','dev','beta')][string]$Channel,
        [Parameter(Mandatory)][string]$Repository,
        $Manifests
    )

    $Primary = "https://frostdev.io/kiln/updates/$Channel/latest.json"
    if ($Channel -eq 'stable') {
        $Backup = "https://github.com/$Repository/releases/latest/download/latest.json"
        $Pattern = '^\d+\.\d+\.\d+$'
    }
    else {
        $Backup = "https://github.com/$Repository/releases/download/updates-dev/latest.json"
        $Pattern = '^\d+\.\d+\.\d+(-dev\.\d+(\.\d+)*)?$'
    }

    if ($Channel -eq 'beta') {
        $Pattern = '^\d+\.\d+\.\d+(-dev\.\d+(\.\d+)*)?(\+beta\.\d+)?
    $Failures = @()
    foreach ($Uri in @($Primary, $Backup)) {
        $Response = Get-KilnManifestResponse -Uri $Uri
        if ($Response.Status -eq 'NotFound') {
            $Missing++
            continue
        }
        if ($Response.Status -ne 'OK') {
            $Failures += ('{0}: {1}' -f $Uri, $Response.Error)
            continue
        }

        $Manifest = $Response.Manifest
        if ($Manifest.version -is [string] -and $Manifest.version -cmatch $Pattern) {
            $Version = $Manifest.version
            $Identity = $Manifest.kiln.channel
            if ($Version -cmatch '\+beta\.(\d+)
        $Failures += ('{0}: Invalid version or channel in manifest.' -f $Uri)
    }

    if ($Missing -eq 2) {
        return $null
    }
    throw "Could not resolve Kiln $Channel channel: $($Failures -join '; ')"
}

function Get-KilnLatestRelease {
    param(
        [Parameter(Mandatory)][string]$Repository,
        [ValidateSet('release','stable','beta')][string]$Channel = 'release',
        $Manifests
    )

    if ($Channel -eq 'beta') {
        $Version = Get-KilnChannelVersion -Channel beta -Repository $Repository -Manifests $Manifests
        if ($Version) { return $Version }
        throw 'No Kiln beta release manifest found.'
    }

    $Version = Get-KilnChannelVersion -Channel stable -Repository $Repository -Manifests $Manifests
    if ($Version) { return $Version }
    if ($Channel -eq 'stable') { throw 'No Kiln stable release manifest found.' }

    $Version = Get-KilnChannelVersion -Channel dev -Repository $Repository -Manifests $Manifests
    if ($Version) { return $Version }
    throw 'No public Kiln release manifest found.'
}

function Get-KilnVsCodeReleaseAsset {
    param(
        [Parameter(Mandatory)]
        [string]$Tag,

        [Parameter(Mandatory)]
        [string]$Repository
    )

    $AssetJson = Invoke-KilnGitHubCommand -Arguments @(
        'release',
        'view',
        $Tag,
        '-R', $Repository,
        '--json', 'assets'
    )

    try {
        $Release = ($AssetJson -join [Environment]::NewLine) | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "Could not parse Kiln release assets: $_"
    }

    $ExtensionAssets = @(
        $Release.assets |
        Where-Object {
            $_.name -match '^kiln-vscode-.+\.vsix$'
        }
    )

    $AssetName = $null
    $ExtensionVersion = 'Unknown'

    if ($ExtensionAssets.Count -eq 1) {
        $AssetName = $ExtensionAssets[0].name

        if ($AssetName -match '^kiln-vscode-(.+)\.vsix$') {
            $ExtensionVersion = $Matches[1]
        }
    }
    elseif ($ExtensionAssets.Count -gt 1) {
        Write-Warning 'Multiple VS Code extension assets found.'
    }

    [PSCustomObject]@{
        AssetName = $AssetName
        Version   = $ExtensionVersion
    }
}

Export-ModuleMember -Function @(
    'Get-KilnLatestRelease'
    'Get-KilnVsCodeReleaseAsset'
)

    }
    if ($null -ne $Manifests) {
        $Primary = $Manifests[$Channel].primary
        $Backup = $Manifests[$Channel].fallback
    }

    $Missing = 0
    $Failures = @()
    foreach ($Uri in @($Primary, $Backup)) {
        $Response = Get-KilnManifestResponse -Uri $Uri
        if ($Response.Status -eq 'NotFound') {
            $Missing++
            continue
        }
        if ($Response.Status -ne 'OK') {
            $Failures += ('{0}: {1}' -f $Uri, $Response.Error)
            continue
        }

        $Manifest = $Response.Manifest
        if ($Manifest.version -is [string] -and
            $Manifest.version -cmatch $Pattern -and
            $Manifest.kiln.channel -ceq $Channel) {
            return $Manifest.version
        }
        $Failures += ('{0}: Invalid version or channel in manifest.' -f $Uri)
    }

    if ($Missing -eq 2) {
        return $null
    }
    throw "Could not resolve Kiln $Channel channel: $($Failures -join '; ')"
}

function Get-KilnLatestRelease {
    param(
        [Parameter(Mandatory)]
        [string]$Repository
    )

    $Version = Get-KilnChannelVersion -Channel stable -Repository $Repository
    if ($Version) {
        return $Version
    }

    $Version = Get-KilnChannelVersion -Channel dev -Repository $Repository
    if ($Version) {
        return $Version
    }

    throw 'No public Kiln release manifest found.'
}

function Get-KilnVsCodeReleaseAsset {
    param(
        [Parameter(Mandatory)]
        [string]$Tag,

        [Parameter(Mandatory)]
        [string]$Repository
    )

    $AssetJson = Invoke-KilnGitHubCommand -Arguments @(
        'release',
        'view',
        $Tag,
        '-R', $Repository,
        '--json', 'assets'
    )

    try {
        $Release = ($AssetJson -join [Environment]::NewLine) | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "Could not parse Kiln release assets: $_"
    }

    $ExtensionAssets = @(
        $Release.assets |
        Where-Object {
            $_.name -match '^kiln-vscode-.+\.vsix$'
        }
    )

    $AssetName = $null
    $ExtensionVersion = 'Unknown'

    if ($ExtensionAssets.Count -eq 1) {
        $AssetName = $ExtensionAssets[0].name

        if ($AssetName -match '^kiln-vscode-(.+)\.vsix$') {
            $ExtensionVersion = $Matches[1]
        }
    }
    elseif ($ExtensionAssets.Count -gt 1) {
        Write-Warning 'Multiple VS Code extension assets found.'
    }

    [PSCustomObject]@{
        AssetName = $AssetName
        Version   = $ExtensionVersion
    }
}

Export-ModuleMember -Function @(
    'Get-KilnLatestRelease'
    'Get-KilnVsCodeReleaseAsset'
)
) {
                if ($Channel -eq 'beta' -and $Identity -ceq 'beta' -and
                    [string]$Manifest.kiln.beta -ceq $Matches[1]) {
                    return ($Version -replace '\+beta\.', '-beta.')
                }
            }
            elseif ($Version -cmatch '-dev\.') {
                if ($Channel -in @('dev','beta') -and $Identity -ceq 'dev') {
                    return $Version
                }
            }
            elseif ($Identity -ceq 'stable') {
                return $Version
            }
        }
        $Failures += ('{0}: Invalid version or channel in manifest.' -f $Uri)
    }

    if ($Missing -eq 2) {
        return $null
    }
    throw "Could not resolve Kiln $Channel channel: $($Failures -join '; ')"
}

function Get-KilnLatestRelease {
    param(
        [Parameter(Mandatory)]
        [string]$Repository
    )

    $Version = Get-KilnChannelVersion -Channel stable -Repository $Repository
    if ($Version) {
        return $Version
    }

    $Version = Get-KilnChannelVersion -Channel dev -Repository $Repository
    if ($Version) {
        return $Version
    }

    throw 'No public Kiln release manifest found.'
}

function Get-KilnVsCodeReleaseAsset {
    param(
        [Parameter(Mandatory)]
        [string]$Tag,

        [Parameter(Mandatory)]
        [string]$Repository
    )

    $AssetJson = Invoke-KilnGitHubCommand -Arguments @(
        'release',
        'view',
        $Tag,
        '-R', $Repository,
        '--json', 'assets'
    )

    try {
        $Release = ($AssetJson -join [Environment]::NewLine) | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "Could not parse Kiln release assets: $_"
    }

    $ExtensionAssets = @(
        $Release.assets |
        Where-Object {
            $_.name -match '^kiln-vscode-.+\.vsix$'
        }
    )

    $AssetName = $null
    $ExtensionVersion = 'Unknown'

    if ($ExtensionAssets.Count -eq 1) {
        $AssetName = $ExtensionAssets[0].name

        if ($AssetName -match '^kiln-vscode-(.+)\.vsix$') {
            $ExtensionVersion = $Matches[1]
        }
    }
    elseif ($ExtensionAssets.Count -gt 1) {
        Write-Warning 'Multiple VS Code extension assets found.'
    }

    [PSCustomObject]@{
        AssetName = $AssetName
        Version   = $ExtensionVersion
    }
}

Export-ModuleMember -Function @(
    'Get-KilnLatestRelease'
    'Get-KilnVsCodeReleaseAsset'
)

    }
    if ($null -ne $Manifests) {
        $Primary = $Manifests[$Channel].primary
        $Backup = $Manifests[$Channel].fallback
    }

    $Missing = 0
    $Failures = @()
    foreach ($Uri in @($Primary, $Backup)) {
        $Response = Get-KilnManifestResponse -Uri $Uri
        if ($Response.Status -eq 'NotFound') {
            $Missing++
            continue
        }
        if ($Response.Status -ne 'OK') {
            $Failures += ('{0}: {1}' -f $Uri, $Response.Error)
            continue
        }

        $Manifest = $Response.Manifest
        if ($Manifest.version -is [string] -and
            $Manifest.version -cmatch $Pattern -and
            $Manifest.kiln.channel -ceq $Channel) {
            return $Manifest.version
        }
        $Failures += ('{0}: Invalid version or channel in manifest.' -f $Uri)
    }

    if ($Missing -eq 2) {
        return $null
    }
    throw "Could not resolve Kiln $Channel channel: $($Failures -join '; ')"
}

function Get-KilnLatestRelease {
    param(
        [Parameter(Mandatory)]
        [string]$Repository
    )

    $Version = Get-KilnChannelVersion -Channel stable -Repository $Repository
    if ($Version) {
        return $Version
    }

    $Version = Get-KilnChannelVersion -Channel dev -Repository $Repository
    if ($Version) {
        return $Version
    }

    throw 'No public Kiln release manifest found.'
}

function Get-KilnVsCodeReleaseAsset {
    param(
        [Parameter(Mandatory)]
        [string]$Tag,

        [Parameter(Mandatory)]
        [string]$Repository
    )

    $AssetJson = Invoke-KilnGitHubCommand -Arguments @(
        'release',
        'view',
        $Tag,
        '-R', $Repository,
        '--json', 'assets'
    )

    try {
        $Release = ($AssetJson -join [Environment]::NewLine) | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "Could not parse Kiln release assets: $_"
    }

    $ExtensionAssets = @(
        $Release.assets |
        Where-Object {
            $_.name -match '^kiln-vscode-.+\.vsix$'
        }
    )

    $AssetName = $null
    $ExtensionVersion = 'Unknown'

    if ($ExtensionAssets.Count -eq 1) {
        $AssetName = $ExtensionAssets[0].name

        if ($AssetName -match '^kiln-vscode-(.+)\.vsix$') {
            $ExtensionVersion = $Matches[1]
        }
    }
    elseif ($ExtensionAssets.Count -gt 1) {
        Write-Warning 'Multiple VS Code extension assets found.'
    }

    [PSCustomObject]@{
        AssetName = $AssetName
        Version   = $ExtensionVersion
    }
}

Export-ModuleMember -Function @(
    'Get-KilnLatestRelease'
    'Get-KilnVsCodeReleaseAsset'
)
