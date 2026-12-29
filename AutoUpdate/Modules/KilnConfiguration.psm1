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
    }
}

Export-ModuleMember -Function @(
    'Read-KilnConfiguration'
    'Resolve-KilnConfigPath'
)