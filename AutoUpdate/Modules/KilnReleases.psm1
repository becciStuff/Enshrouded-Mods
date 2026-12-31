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
    $Backup = "https://github.com/$Repository/releases/download/updates-$Channel/latest.json"
    if ($Channel -eq 'stable') {
        $Backup = "https://github.com/$Repository/releases/latest/download/latest.json"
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
        $Version = $Manifest.version
        $Identity = $Manifest.kiln.channel
        if ($Version -is [string]) {
            if ($Version -cmatch '^\d+\.\d+\.\d+(-dev\.\d+(\.\d+)*)?\+beta\.(\d+)$') {
                if ($Channel -eq 'beta' -and $Identity -ceq 'beta' -and
                    [string]$Manifest.kiln.beta -ceq $Matches[3]) {
                    return ($Version -replace '\+beta\.', '-beta.')
                }
            }
            elseif ($Version -cmatch '^\d+\.\d+\.\d+-dev\.\d+(\.\d+)*$') {
                if ($Channel -in @('dev','beta') -and $Identity -ceq 'dev') {
                    return $Version
                }
            }
            elseif ($Version -cmatch '^\d+\.\d+\.\d+$' -and $Identity -ceq 'stable') {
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

function Get-KilnTagVersion {
    param([string]$Repository, [string]$Channel, [hashtable]$TagPatterns)

    $Json = Invoke-KilnGitHubCommand -Arguments @('api', '--paginate', "repos/$Repository/releases?per_page=100")
    $Best = @{}
    # gh emits one JSON array per page; parse each compact output line separately.
    foreach ($Line in $Json) {
        # Windows PowerShell 5.1 emits a JSON array as a single pipeline object.
        $Page = $Line | ConvertFrom-Json -ErrorAction Stop
        foreach ($Release in $Page) {
            if ($Release.draft -ne $false -or $Release.tag_name -isnot [string]) { continue }
            $Tag = $Release.tag_name
            if ($Tag -cnotmatch '^v\d+\.\d+\.\d+(-dev\.\d+(\.\d+)*)?(-beta\.\d+)?$') { continue }
            $Version = $Tag.Substring(1)
            $Parts = ConvertTo-KilnVersionParts $Version
            $Kind = if ($Parts.IsBeta) { 'beta' } elseif ($Parts.IsDev) { 'dev' } else { 'stable' }
            if (-not [regex]::IsMatch($Tag, $TagPatterns[$Kind], [System.Text.RegularExpressions.RegexOptions]::None, [TimeSpan]::FromSeconds(1))) { continue }
            if (-not $Best.ContainsKey($Kind) -or (Compare-KilnVersion $Version $Best[$Kind]) -gt 0) {
                $Best[$Kind] = $Version
            }
        }
    }
    $Order = switch ($Channel) {
        'release' { 'stable'; 'dev' }
        'stable' { 'stable' }
        'beta' { 'beta' }
    }
    foreach ($Kind in $Order) {
        if ($Best.ContainsKey($Kind)) { return $Best[$Kind] }
    }
    throw "No matching Kiln $Channel release tags found."
}

function Get-KilnLatestRelease {
    param(
        [Parameter(Mandatory)][string]$Repository,
        [ValidateSet('release','stable','beta')][string]$Channel = 'release',
        $Manifests,
        [ValidateSet('manifest','tags')][string]$Method = 'manifest',
        [hashtable]$TagPatterns
    )

    if ($Method -eq 'tags') {
        if ($null -eq $TagPatterns) { throw 'Tag discovery requires configured channel patterns.' }
        return Get-KilnTagVersion -Repository $Repository -Channel $Channel -TagPatterns $TagPatterns
    }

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

function ConvertTo-KilnVersionParts {
    param([Parameter(Mandatory)][string]$Version)

    $Value = $Version.Trim() -creplace '^kiln\s+', '' -creplace '^v', ''
    if ($Value -cnotmatch '^(?<base>\d+\.\d+\.\d+)(?:-dev\.(?<dev>\d+(?:\.\d+)*))?(?:[-+]beta\.(?<beta>\d+))?$') {
        throw "Unrecognised Kiln version: $Version"
    }

    $Base = $Matches['base']
    $Dev = $Matches['dev']
    $Beta = $Matches['beta']
    [PSCustomObject]@{
        Base = [version]$Base
        IsDev = [bool]$Dev
        Dev = @(
            if ($Dev) {
                $Dev.Split('.') | ForEach-Object { [decimal]$_ }
            }
        )
        IsBeta = [bool]$Beta
        Beta = if ($Beta) { [decimal]$Beta } else { [decimal]0 }
    }
}

function Compare-KilnVersion {
    param(
        [Parameter(Mandatory)][string]$Left,
        [Parameter(Mandatory)][string]$Right
    )

    $A = ConvertTo-KilnVersionParts $Left
    $B = ConvertTo-KilnVersionParts $Right
    $Result = $A.Base.CompareTo($B.Base)
    if ($Result -ne 0) { return [Math]::Sign($Result) }

    # A non-dev base supersedes a development build of the same base.
    if ($A.IsDev -ne $B.IsDev) {
        if ($A.IsDev) { return -1 }
        return 1
    }

    if ($A.IsDev) {
        $Length = [Math]::Min($A.Dev.Count, $B.Dev.Count)
        for ($Index = 0; $Index -lt $Length; $Index++) {
            if ($A.Dev[$Index] -lt $B.Dev[$Index]) { return -1 }
            if ($A.Dev[$Index] -gt $B.Dev[$Index]) { return 1 }
        }
        if ($A.Dev.Count -lt $B.Dev.Count) { return -1 }
        if ($A.Dev.Count -gt $B.Dev.Count) { return 1 }
    }

    # For the same base/build, the final release supersedes all betas.
    if ($A.IsBeta -ne $B.IsBeta) {
        if ($A.IsBeta) { return -1 }
        return 1
    }
    if ($A.Beta -lt $B.Beta) { return -1 }
    if ($A.Beta -gt $B.Beta) { return 1 }
    return 0
}

function Get-KilnUpdateDecision {
    param(
        [Parameter(Mandatory)][string]$Installed,
        [Parameter(Mandatory)][string]$Target,
        [switch]$NotInstalled
    )

    $TargetParts = ConvertTo-KilnVersionParts $Target
    if ($NotInstalled) {
        return [PSCustomObject]@{ Action = 'Install'; Downgrade = $false; ChannelSwitch = $false }
    }
    $InstalledParts = ConvertTo-KilnVersionParts $Installed
    $Order = Compare-KilnVersion -Left $Installed -Right $Target
    [PSCustomObject]@{
        Action = if ($Order -eq 0) { 'Current' } elseif ($Order -gt 0) { 'Downgrade' } else { 'Update' }
        Downgrade = ($Order -gt 0)
        ChannelSwitch = ($InstalledParts.IsBeta -ne $TargetParts.IsBeta)
    }
}

Export-ModuleMember -Function @(
    'Get-KilnUpdateDecision'
    'Compare-KilnVersion'
    'Get-KilnLatestRelease'
    'Get-KilnVsCodeReleaseAsset'
)
