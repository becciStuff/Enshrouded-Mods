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

function Get-KilnLatestRelease {
    param(
        [Parameter(Mandatory)]
        [string]$Repository
    )

    $ReleaseJson = Invoke-KilnGitHubCommand -Arguments @(
        'release',
        'list',
        '-R', $Repository,
        '--limit', '30',
        '--json', 'tagName,isDraft,isPrerelease,publishedAt'
    )

    try {
        $Releases = @((($ReleaseJson -join [Environment]::NewLine) | ConvertFrom-Json -ErrorAction Stop))
    }
    catch {
        throw "Could not parse Kiln release information: $_"
    }

    $Latest = $Releases |
    Where-Object {
        -not $_.isDraft -and
        $_.tagName -match '^v?\d+\.\d+\.\d+'
    } |
    Sort-Object publishedAt -Descending |
    Select-Object -First 1

    if (-not $Latest) {
        throw 'No suitable Kiln release found.'
    }

    return ($Latest.tagName -replace '^v', '')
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
