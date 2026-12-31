function Resolve-KilnReleaseDiscovery {
    param($Settings)

    if ($null -ne $Settings -and $Settings -isnot [PSCustomObject] -and $Settings -isnot [hashtable]) {
        throw 'releaseDiscovery must be an object.'
    }
    $Channel = 'release'
    if ($null -ne $Settings.channel) {
        if ($Settings.channel -isnot [string] -or $Settings.channel -cnotin @('release','stable','beta')) {
            throw 'releaseDiscovery.channel must be release, stable or beta.'
        }
        $Channel = $Settings.channel
    }
    $Manifests = @{}
    if ($null -ne $Settings.manifests -and $Settings.manifests -isnot [PSCustomObject] -and $Settings.manifests -isnot [hashtable]) {
        throw 'releaseDiscovery.manifests must be an object.'
    }
    foreach ($Name in @('stable','dev','beta')) {
        $Backup = "https://github.com/Kiln-Team/kiln/releases/download/updates-$Name/latest.json"
        if ($Name -eq 'stable') {
            $Backup = 'https://github.com/Kiln-Team/kiln/releases/latest/download/latest.json'
        }
        $Endpoints = @{
            primary = "https://frostdev.io/kiln/updates/$Name/latest.json"
            fallback = $Backup
        }
        $Override = $Settings.manifests.$Name
        if ($null -ne $Override -and $Override -isnot [PSCustomObject] -and $Override -isnot [hashtable]) {
            throw "releaseDiscovery.manifests.$Name must be an object."
        }
        foreach ($Key in @('primary','fallback')) {
            $Value = $Override.$Key
            if ($null -ne $Value) {
                $Parsed = $null
                if ($Value -isnot [string] -or -not [Uri]::TryCreate($Value, [UriKind]::Absolute, [ref]$Parsed) -or
                    $Parsed.Scheme -ne 'https' -or [string]::IsNullOrWhiteSpace($Parsed.Host) -or $Parsed.UserInfo) {
                    throw "releaseDiscovery.manifests.$Name.$Key must be an absolute HTTPS URL without credentials."
                }
                $Endpoints[$Key] = $Value
            }
        }
        $Manifests[$Name] = $Endpoints
    }
    $Method = 'manifest'
    if ($null -ne $Settings.method) {
        if ($Settings.method -isnot [string] -or $Settings.method -cnotin @('manifest','tags')) {
            throw 'releaseDiscovery.method must be manifest or tags.'
        }
        $Method = $Settings.method
    }
    $Patterns = @{
        stable = '^v\d+\.\d+\.\d+$'
        dev = '^v\d+\.\d+\.\d+-dev\.\d+(\.\d+)*$'
        beta = '^v\d+\.\d+\.\d+(-dev\.\d+(\.\d+)*)?-beta\.\d+$'
    }
    if ($null -ne $Settings.tagPatterns -and $Settings.tagPatterns -isnot [PSCustomObject] -and $Settings.tagPatterns -isnot [hashtable]) {
        throw 'releaseDiscovery.tagPatterns must be an object.'
    }
    foreach ($Name in @('stable','dev','beta')) {
        $Pattern = $Settings.tagPatterns.$Name
        if ($null -ne $Pattern) {
            if ($Pattern -isnot [string] -or [string]::IsNullOrWhiteSpace($Pattern)) {
                throw "releaseDiscovery.tagPatterns.$Name must be a non-empty regex."
            }
            $null = [regex]::new($Pattern, [System.Text.RegularExpressions.RegexOptions]::None, [TimeSpan]::FromSeconds(1))
            $Patterns[$Name] = $Pattern
        }
    }
    return [PSCustomObject]@{ Channel = $Channel; Manifests = $Manifests; Method = $Method; TagPatterns = $Patterns }
}

function Resolve-KilnDistribution {
    param($Settings)
    if ($null -ne $Settings -and $Settings -isnot [PSCustomObject] -and $Settings -isnot [hashtable]) {
        throw 'distribution must be an object.'
    }
    $Values = @{
        repository = 'Kiln-Team/kiln'
        feedUrlPattern = 'https://frostdev.io/kiln/downloads/{version}/sdk/feed/index.json'
        sdkDownloadUrlPattern = 'https://frostdev.io/kiln/downloads/{version}/sdk/{package}.{version}.nupkg'
        cliDownloadUrlPattern = 'https://frostdev.io/kiln/downloads/{version}/sdk/kiln.exe'
    }
    foreach ($Key in @('repository','feedUrlPattern','sdkDownloadUrlPattern','cliDownloadUrlPattern')) {
        if ($null -ne $Settings.$Key) {
            if ($Settings.$Key -isnot [string] -or [string]::IsNullOrWhiteSpace($Settings.$Key)) {
                throw "distribution.$Key must be a non-empty string."
            }
            $Values[$Key] = $Settings.$Key
        }
    }
    if ($Values.repository -cnotmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
        throw 'distribution.repository must be owner/repository.'
    }
    foreach ($Key in @('feedUrlPattern','sdkDownloadUrlPattern','cliDownloadUrlPattern')) {
        $Pattern = $Values[$Key]
        if (-not $Pattern.Contains('{version}') -or ($Key -eq 'sdkDownloadUrlPattern' -and -not $Pattern.Contains('{package}'))) {
            throw "distribution.$Key is missing a required placeholder."
        }
        $Expanded = $Pattern.Replace('{version}','1.0.1-beta.1').Replace('{package}','Kiln.Templates')
        $Uri = $null
        if ($Expanded -match '[{}]' -or -not [Uri]::TryCreate($Expanded,[UriKind]::Absolute,[ref]$Uri) -or
            $Uri.Scheme -ne 'https' -or -not $Uri.Host -or $Uri.UserInfo) {
            throw "distribution.$Key must resolve to an absolute HTTPS URL without credentials."
        }
        if ($Key -ne 'sdkDownloadUrlPattern' -and $Pattern.Contains('{package}')) {
            throw 'distribution.$Key cannot contain a package placeholder.'
        }
    }
    return [PSCustomObject]$Values
}

function Resolve-KilnConfigPath {
    param(
        [string]$Value,
        [string]$ConfigDirectory
    )

    if ([string]::IsNullOrWhiteSpace($Value)) {
        throw "Configuration path must not be empty."
    }

    if (-not [System.IO.Path]::IsPathRooted($Value)) {
        $Value = Join-Path $ConfigDirectory $Value
    }

    return [System.IO.Path]::GetFullPath($Value)
}

function Read-KilnConfiguration {
    param(
        [string]$ConfigPath,
        [string]$ModRoot,
        [string]$CliDirectory
    )

    $ErrorActionPreference = "Stop"

    $ConfigPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ConfigPath)

    if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
        throw "Configuration not found: $ConfigPath"
    }

    $Settings = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json

    if ($Settings.schemaVersion -ne 1) {
        throw "Unsupported configuration schema version."
    }

    $ConfigDirectory = Split-Path -Parent $ConfigPath

    $HasModRootOverride = $PSBoundParameters.ContainsKey('ModRoot')

    if (-not $HasModRootOverride) {
        $ModRoot = Resolve-KilnConfigPath $Settings.paths.modRoot $ConfigDirectory
    }
    else {
        $ModRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ModRoot)
    }

    if (-not $PSBoundParameters.ContainsKey('CliDirectory')) {
        $CliDirectory = Resolve-KilnConfigPath $Settings.paths.cliDirectory $ConfigDirectory
    }
    else {
        $CliDirectory = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($CliDirectory)
    }

    $BackupDirectory = Resolve-KilnConfigPath $Settings.paths.backupDirectory $ConfigDirectory

    if (-not (Test-Path -LiteralPath $ModRoot -PathType Container)) {
        throw "Mod root directory not found: $ModRoot"
    }

    if (Test-Path -LiteralPath $CliDirectory -PathType Leaf) {
        throw "CLI directory points to a file: $CliDirectory"
    }

    if (Test-Path -LiteralPath $BackupDirectory -PathType Leaf) {
        throw "Backup directory points to a file: $BackupDirectory"
    }

    # Optional settings; older configuration files retain previous behaviour.
    $ComponentEnabled = @{}

    foreach ($key in @('cli', 'templates', 'vscodeExtension')) {
        $value = $Settings.components.$key

        if ($null -ne $value -and $value -isnot [bool]) {
            throw "components.$key must be a boolean."
        }

        $ComponentEnabled[$key] = ($null -eq $value -or $value)
    }

    $AutoDiscover = $true

    if ($null -ne $Settings.projects.autoDiscover) {
        if ($Settings.projects.autoDiscover -isnot [bool]) {
            throw 'projects.autoDiscover must be a boolean.'
        }

        $AutoDiscover = $Settings.projects.autoDiscover
    }

    $Registered = @{}

    foreach ($entry in $Settings.projects.registered) {
        if ($null -eq $entry) { continue }

        if ($entry.enabled -isnot [bool] -or $entry.automaticUpdate -isnot [bool]) {
            throw 'Registered projects require boolean enabled and automaticUpdate settings.'
        }

        $path = Resolve-KilnConfigPath $entry.path $ConfigDirectory

        if ([IO.Path]::GetExtension($path) -ne '.csproj') {
            throw "Not a csproj path: $path"
        }

        if ($Registered.ContainsKey($path)) {
            throw "Duplicate registered project: $path"
        }

        $Registered[$path] = $entry
    }

    $SearchRoots = @($ModRoot)

    if ($null -ne $Settings.projects.searchDirectories -and -not $HasModRootOverride) {
        $SearchRoots = @(
            $Settings.projects.searchDirectories |
            ForEach-Object {
                Resolve-KilnConfigPath $_ $ConfigDirectory
            }
        )
    }

    return [PSCustomObject]@{
        ConfigPath         = $ConfigPath
        ConfigDirectory    = $ConfigDirectory
        Settings           = $Settings
        ModRoot            = $ModRoot
        CliDirectory       = $CliDirectory
        BackupDirectory    = $BackupDirectory
        ComponentEnabled   = $ComponentEnabled
        AutoDiscover       = $AutoDiscover
        Registered         = $Registered
        HasModRootOverride = $HasModRootOverride
        SearchRoots        = $SearchRoots
        ReleaseDiscovery   = Resolve-KilnReleaseDiscovery $Settings.releaseDiscovery
        Distribution       = Resolve-KilnDistribution $Settings.distribution
    }
}

Export-ModuleMember -Function @(
    'Resolve-KilnReleaseDiscovery'
    'Resolve-KilnDistribution'
    'Read-KilnConfiguration'
    'Resolve-KilnConfigPath'
)