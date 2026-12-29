param(
    [switch]$CheckOnly,
    [switch]$ViewConfiguration,
    [switch]$Update,
    [switch]$History,
    [switch]$Rollback,
    [switch]$VerifyRestorePoint,
    [Parameter(Position = 0)]
    [string]$Version,
    [string]$ModRoot,
    [string]$CliDirectory,
    [switch]$ShowUpdaterVersion,
    [string]$ConfigPath = (Join-Path $PSScriptRoot "config.json")
)

# Updater version (independent of the installed Kiln version)
$UpdaterVersion = '0.4.4'

if ($ShowUpdaterVersion) {
    Write-Output $UpdaterVersion
    return
}

$ErrorActionPreference = "Stop"

# Validate operating mode

if (@($CheckOnly, $Update, $ViewConfiguration, $History, $Rollback, $VerifyRestorePoint | Where-Object { $_ }).Count -gt 1) {
    throw "Choose only one operating mode."
}



# Load configuration without modifying it.
$ConfigPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ConfigPath)
if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
    throw "Configuration not found: $ConfigPath"
}
$Settings = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($Settings.schemaVersion -ne 1) { throw "Unsupported configuration schema version." }
$ConfigDirectory = Split-Path -Parent $ConfigPath
function Resolve-ConfigPath {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { throw "Configuration path must not be empty." }
    if (-not [System.IO.Path]::IsPathRooted($Value)) {
        $Value = Join-Path $ConfigDirectory $Value
    }
    return [System.IO.Path]::GetFullPath($Value)
}
if (-not $PSBoundParameters.ContainsKey('ModRoot')) {
    $ModRoot = Resolve-ConfigPath $Settings.paths.modRoot
}
else {
    $ModRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ModRoot)
}
if (-not $PSBoundParameters.ContainsKey('CliDirectory')) {
    $CliDirectory = Resolve-ConfigPath $Settings.paths.cliDirectory
}
else {
    $CliDirectory = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($CliDirectory)
}
$BackupDirectory = Resolve-ConfigPath $Settings.paths.backupDirectory
if (-not (Test-Path -LiteralPath $ModRoot -PathType Container)) {
    throw "Mod root directory not found: $ModRoot"
}
if (Test-Path -LiteralPath $CliDirectory -PathType Leaf) { throw "CLI directory points to a file: $CliDirectory" }
if (Test-Path -LiteralPath $BackupDirectory -PathType Leaf) { throw "Backup directory points to a file: $BackupDirectory" }

# Optional settings; older configuration files retain previous behaviour.
$ComponentEnabled = @{}
foreach ($key in @('cli', 'templates', 'vscodeExtension')) {
    $value = $Settings.components.$key
    if ($null -ne $value -and $value -isnot [bool]) { throw "components.$key must be a boolean." }
    $ComponentEnabled[$key] = ($null -eq $value -or $value)
}
$AutoDiscover = $true
if ($null -ne $Settings.projects.autoDiscover) {
    if ($Settings.projects.autoDiscover -isnot [bool]) { throw 'projects.autoDiscover must be a boolean.' }
    $AutoDiscover = $Settings.projects.autoDiscover
}
$Registered = @{}
foreach ($entry in $Settings.projects.registered) {
    if ($null -eq $entry) { continue }
    if ($entry.enabled -isnot [bool] -or $entry.automaticUpdate -isnot [bool]) {
        throw 'Registered projects require boolean enabled and automaticUpdate settings.'
    }
    $path = Resolve-ConfigPath $entry.path
    if ([IO.Path]::GetExtension($path) -ne '.csproj') { throw "Not a csproj path: $path" }
    if ($Registered.ContainsKey($path)) { throw "Duplicate registered project: $path" }
    $Registered[$path] = $entry
}
$HasModRootOverride = $PSBoundParameters.ContainsKey('ModRoot')
$SearchRoots = @($ModRoot)
if ($null -ne $Settings.projects.searchDirectories -and -not $PSBoundParameters.ContainsKey('ModRoot')) {
    $SearchRoots = @($Settings.projects.searchDirectories | ForEach-Object { Resolve-ConfigPath $_ })
}

function Show-Separator {
    $width = 64

    if ($Host.Name -notlike '*ISE*') {
        try {
            $windowWidth = $Host.UI.RawUI.WindowSize.Width

            if ($windowWidth -gt 0) {
                $width = [Math]::Max(
                    1, [Math]::Min(76, $windowWidth - 2)
                )
            }
        }
        catch {}
    }

    Write-Host ('-' * $width) -ForegroundColor Gray
}
function Show-Header {
    param([string]$Screen)
    Write-Host ''
    Write-Host "KILN DEVELOPMENT UPDATER - v$UpdaterVersion" -ForegroundColor Cyan
    Write-Host $Screen -ForegroundColor Gray
    Show-Separator
}
function Show-MenuSection {
    param([string]$Label)
    Write-Host ''
    Write-Host $Label -ForegroundColor Cyan
}
function Show-MenuOption {
    param([string]$Key, [string]$Label)
    Write-Host "  [$Key] " -ForegroundColor Cyan -NoNewline
    Write-Host $Label -ForegroundColor White
}
function Wait-ForContinue {
    Write-Host ''
    Read-Host 'Press Enter to continue' | Out-Null
}
# Local inspection only; a failed probe must not prevent other checks.
function Get-LocalVersionOutput {
    param([string]$Command, [string[]]$Arguments)
    try {
        $output = & $Command @Arguments 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { return $null }
        return $output.Trim()
    }
    catch { return $null }
}

function Show-LocalInstallation {
    param([string]$Component)
    switch ($Component) {
        'cli' {
            $exe = Join-Path $CliDirectory 'kiln.exe'
            Write-Host "  Executable: $exe"
            if (Test-Path -LiteralPath $exe -PathType Leaf) {
                $v = Get-LocalVersionOutput $exe @('--version')
                if ($v) { Write-Host "  Installed: $v" } else { Write-Host '  Executable exists; version check failed.' -ForegroundColor Yellow }
            }
            else { Write-Host '  Not found at configured path.' -ForegroundColor Yellow }
        }
        'templates' {
            if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) { Write-Host '  Unknown: dotnet unavailable.'; return }
            $v = Get-LocalVersionOutput 'dotnet' @('new', 'uninstall')
            if (-not $v) { Write-Host '  Unknown: template inspection failed.' }
            elseif ($v -match 'Kiln\.Templates\s+Version:\s+([^\s]+)') { Write-Host "  Installed: $($Matches[1])" }
            elseif ($v -match 'Kiln\.Templates') { Write-Host '  Package detected; version not recognised.' }
            else { Write-Host '  Not detected in template listing.' }
        }
        'vscodeExtension' {
            if (-not (Get-Command code -ErrorAction SilentlyContinue)) { Write-Host '  Unknown: VS Code CLI unavailable.'; return }
            $v = Get-LocalVersionOutput 'code' @('--list-extensions', '--show-versions')
            if ($null -eq $v) { Write-Host '  Unknown: extension inspection failed.' }
            elseif ($v -match '(?m)^kiln\.kiln-vscode@([^\r\n]+)') { Write-Host "  Installed: $($Matches[1])" }
            else { Write-Host '  Not detected in VS Code extension listing.' }
        }
    }
}

# Read-only configuration overview (local tool checks only).
function Show-Configuration {
    Clear-Host
    Show-Header "Configuration"
    Write-Host ""
    Write-Host "=== Configuration file ===" -ForegroundColor Cyan
    Write-Host "File: $ConfigPath"
    Write-Host "Schema version: $($Settings.schemaVersion)"
    Write-Host ""
    Write-Host "=== Directories (resolved) ===" -ForegroundColor Cyan
    Write-Host "Mod root: $ModRoot"
    Write-Host "CLI directory: $CliDirectory"
    Write-Host "Backup directory: $BackupDirectory"
    Write-Host ""
    Write-Host "=== Update components ===" -ForegroundColor Cyan
    foreach ($component in @('cli', 'templates', 'vscodeExtension')) {
        $label = switch ($component) {
            'cli' { 'Standalone CLI' }
            'templates' { 'Kiln templates' }
            'vscodeExtension' { 'VS Code extension' }
        }
        $status = if ($ComponentEnabled[$component]) { 'Enabled' } else { 'Disabled' }
        Write-Host "${label}: $status"
        Show-LocalInstallation $component
    }
    Write-Host ""
    Write-Host "=== Local development tools ===" -ForegroundColor Cyan
    foreach ($tool in @('gh', 'dotnet', 'code')) {
        $cmd = Get-Command $tool -ErrorAction SilentlyContinue
        if ($cmd) {
            $v = Get-LocalVersionOutput $tool @('--version')
            Write-Host "${tool}: Available"
            if ($v) { Write-Host "  $($v -replace '\r?\n', '; ')" }
            else { Write-Host '  Version check failed.' }
        }
        else { Write-Host "${tool}: Command not found" -ForegroundColor Yellow }
    }
    Write-Host ""
    Write-Host "=== Project discovery ===" -ForegroundColor Cyan
    Write-Host "Automatic discovery: $AutoDiscover"
    Write-Host "Search directories:"
    foreach ($directory in $SearchRoots) {
        $status = if (Test-Path -LiteralPath $directory -PathType Container) { 'Exists' } else { 'Missing' }
        Write-Host "  $directory [$status]"
    }
    Write-Host ""
    Write-Host "=== Registered projects ===" -ForegroundColor Cyan
    if ($Registered.Count -eq 0) { Write-Host 'No registered projects.' }
    foreach ($path in ($Registered.Keys | Sort-Object)) {
        $entry = $Registered[$path]
        $mode = if (-not $entry.enabled) { 'Disabled' } elseif ($entry.automaticUpdate) { 'Automatic' } else { 'Ask first' }
        $status = if (Test-Path -LiteralPath $path -PathType Leaf) { 'Exists' } else { 'Missing' }
        Write-Host ""
        Write-Host "$($entry.name) - $mode" -ForegroundColor Cyan
        Write-Host "  Path: $path"
        Write-Host "  Project file: $status"
        if ($status -eq 'Exists') {
            try {
                $content = Get-Content -LiteralPath $path -Raw
                if ($content -match 'Sdk\s*=\s*"Kiln\.Sdk/([^"]+)"') {
                    Write-Host "  Configured SDK: $($Matches[1])"
                }
                else { Write-Host '  Kiln SDK reference not detected.' -ForegroundColor Yellow }
                $nuget = Join-Path (Split-Path -Parent $path) 'nuget.config'
                if (Test-Path -LiteralPath $nuget -PathType Leaf) {
                    [xml]$xml = Get-Content -LiteralPath $nuget -Raw
                    $source = @($xml.configuration.packageSources.add | Where-Object { $_.key -eq 'kiln-local' })
                    if ($source.Count -eq 1) { Write-Host "  Configured feed: $($source[0].value)" }
                    else { Write-Host '  Expected kiln-local source not detected.' -ForegroundColor Yellow }
                }
                else { Write-Host '  Local nuget.config not found.' -ForegroundColor Yellow }
            }
            catch { Write-Host "  Inspection failed: $($_.Exception.Message)" -ForegroundColor Yellow }
        }
    }
    Write-Host ""
    Write-Host "=== Safety settings ===" -ForegroundColor Cyan
    Write-Host 'Backups: enabled for existing CLI and project files'
    Write-Host 'Project restore and build verification: enabled'
    Write-Host 'Unregistered projects: ask first'
    Write-Host 'Deployment: not performed by updater'
    Write-Host ""
}

if ($ViewConfiguration) { Show-Configuration; return }

# Format serialized JSON without modifying quoted strings or escaped characters.
function Format-ConfigurationJson {
    param([string]$Json)
    $tokens = [regex]::Matches($Json, '"(?:\\.|[^"\\])*"|[{}\[\],:]|[^\s{}\[\],:"]+')
    $result = New-Object System.Text.StringBuilder
    $depth = 0
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        $token = $tokens[$i].Value
        $next = if ($i + 1 -lt $tokens.Count) { $tokens[$i + 1].Value } else { '' }
        $previous = if ($i -gt 0) { $tokens[$i - 1].Value } else { '' }
        switch -CaseSensitive ($token) {
            { $_ -eq '{' -or $_ -eq '[' } {
                [void]$result.Append($token)
                $depth++
                if ($next -ne '}' -and $next -ne ']') { [void]$result.Append("`n" + ('  ' * $depth)) }
            }
            { $_ -eq '}' -or $_ -eq ']' } {
                $depth--
                if ($previous -ne '{' -and $previous -ne '[') { [void]$result.Append("`n" + ('  ' * $depth)) }
                [void]$result.Append($token)
            }
            ',' { [void]$result.Append(",`n" + ('  ' * $depth)) }
            ':' { [void]$result.Append(': ') }
            default { [void]$result.Append($token) }
        }
    }
    return ($result.ToString() + "`n")
}

function Get-ConfiguredSearchRoots {
    param($Draft)
    if ($HasModRootOverride) { return $ModRoot }
    if ($null -eq $Draft.projects.searchDirectories) { return $ModRoot }
    foreach ($directory in $Draft.projects.searchDirectories) { Resolve-ConfigPath $directory }
}

function Show-SearchDirectoryManager {
    param($Draft)
    while ($true) {
        $directories = if ($null -eq $Draft.projects.searchDirectories) { @($Draft.paths.modRoot) } else { @($Draft.projects.searchDirectories) }
        $directories = @($directories | Where-Object { $null -ne $_ })
        Clear-Host
        Show-Header 'Search Directories'
        Show-MenuSection "Configured search directories ($($directories.Count))"

        if ($HasModRootOverride) {
            Write-Warning "Current session uses ModRoot override: $ModRoot. Saved changes apply when no override is supplied."
        }

        if ($directories.Count -eq 0) {
            Write-Host '  No search directories configured.' -ForegroundColor Gray
        }

        for ($i = 0; $i -lt $directories.Count; $i++) {
            $resolved = Resolve-ConfigPath $directories[$i]
            $folderName = Split-Path -Path $resolved -Leaf

            if (-not $folderName) {
                $folderName = $resolved
            }

            $status = if (Test-Path -LiteralPath $resolved -PathType Container) {
                'Available'
            }
            else {
                'Missing'
            }

            Write-Host "  [$($i + 1)] $folderName" -ForegroundColor Cyan
            Write-Host "      $resolved" -ForegroundColor Gray

            if (-not [IO.Path]::IsPathRooted($directories[$i])) {
                Write-Host "      Relative path: $($directories[$i])" -ForegroundColor Gray
            }

            $color = if ($status -eq 'Available') { 'Green' } else { 'Yellow' }
            Write-Host "      $status" -ForegroundColor $color

            if ($i -lt ($directories.Count - 1)) {
                Write-Host ''
            }
        }

        Show-Separator
        Show-MenuSection 'Directory actions'
        Show-MenuOption A 'Add search directory'
        Show-MenuOption R 'Remove search directory'
        Show-Separator
        Show-MenuOption 0 'Return to project management'
        Write-Host ''
        $choice = Read-Host 'Select an option'
        if ($choice -eq '0') { return }
        try {
            if ($choice -eq 'A') {
                $value = (Read-Host 'Directory path (relative to config or absolute; blank cancels)').Trim().Trim('"')
                if (-not $value) { continue }
                $resolved = Resolve-ConfigPath $value
                if (-not (Test-Path -LiteralPath $resolved -PathType Container)) { throw 'Select an existing directory.' }
                if (@($directories | ForEach-Object { (Resolve-ConfigPath $_).TrimEnd([char[]]@('\', '/')) }) -contains $resolved.TrimEnd([char[]]@('\', '/'))) { throw 'Directory is already configured.' }
                $directories += $value
            }
            elseif ($choice -eq 'R') {
                $pick = Read-Host 'Directory number to remove (0 cancels)'
                if ($pick -eq '0') { continue }
                $n = 0
                if (-not [int]::TryParse($pick, [ref]$n) -or $n -lt 1 -or $n -gt $directories.Count) { throw 'Invalid directory selection.' }
                if ((Read-Host 'Remove search directory? Registered projects and files are not removed. [y/N]') -notmatch '^(y|yes)$') { continue }
                $directories = @(for ($j = 0; $j -lt $directories.Count; $j++) { if ($j -ne ($n - 1)) { $directories[$j] } })
            }
            else { throw 'Invalid selection.' }
            $Draft.projects | Add-Member -NotePropertyName searchDirectories -NotePropertyValue @($directories) -Force
            Save-ProjectSettings $Draft
        }
        catch {
            Write-Host $_.Exception.Message -ForegroundColor Red
            $Draft = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        }
        Wait-ForContinue
    }
}

# Project configuration editor. Save atomically and keep the previous JSON.
function Save-ProjectSettings {
    param($Draft)
    $temp = Join-Path $ConfigDirectory ('.kiln-config-' + [guid]::NewGuid() + '.tmp')
    $backup = "$ConfigPath.$([guid]::NewGuid()).backup"
    try {
        $original = $Draft | ConvertTo-Json -Depth 20 -Compress
        $json = Format-ConfigurationJson $original
        $roundTrip = $json | ConvertFrom-Json | ConvertTo-Json -Depth 20 -Compress
        if ($roundTrip -cne $original) { throw "Configuration formatting validation failed; original file retained." }
        [IO.File]::WriteAllText($temp, $json, [Text.UTF8Encoding]::new($false))
        [IO.File]::Replace($temp, $ConfigPath, $backup)
        Write-Host "Configuration saved. Backup: $backup" -ForegroundColor Green
    }
    finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
    }
}
function Test-NewProjectPath {
    param([string]$InputPath, $Entries, [int]$IgnoreIndex = -1)
    $path = Resolve-ConfigPath ($InputPath.Trim().Trim('"'))
    if ([IO.Path]::GetExtension($path) -ne '.csproj' -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Select an existing .csproj file.' }
    if ((Get-Content -LiteralPath $path -Raw) -notmatch 'Sdk\s*=\s*"Kiln\.Sdk/([^"]+)"') { throw 'Project does not contain a supported Kiln SDK reference.' }
    for ($i = 0; $i -lt $Entries.Count; $i++) {
        if ($i -ne $IgnoreIndex -and (Resolve-ConfigPath $Entries[$i].path) -eq $path) { throw 'Project is already registered.' }
    }
    return $path
}
function Request-ProjectSearchDirectory {
    param($Draft, [string]$ProjectPath)
    $folder = Split-Path -Parent $ProjectPath
    $directories = if ($null -eq $Draft.projects.searchDirectories) { @($Draft.paths.modRoot) } else { @($Draft.projects.searchDirectories) }
    $directories = @($directories | Where-Object { $null -ne $_ })
    foreach ($directory in $directories) {
        $root = (Resolve-ConfigPath $directory).TrimEnd([char[]]@('\', '/'))
        if ($folder.Equals($root, [StringComparison]::OrdinalIgnoreCase) -or $folder.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) { return }
    }
    Write-Host ''
    Write-Host 'This project is outside the configured search directories.' -ForegroundColor Yellow
    Write-Host "  $folder" -ForegroundColor Gray
    if ((Read-Host 'Add this directory to automatic discovery? [y/N]') -match '^(y|yes)$') {
        $Draft.projects | Add-Member -NotePropertyName searchDirectories -NotePropertyValue @($directories + $folder) -Force
        Write-Host 'Search directory selected; will be saved with the project.' -ForegroundColor Green
        if ($HasModRootOverride) { Write-Warning 'The current ModRoot override takes precedence over saved search directories.' }
    }
}
function Show-ProjectManager {
    while ($true) {
        $draft = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $draft.projects) { $draft | Add-Member -NotePropertyName projects -NotePropertyValue ([pscustomobject]@{}) -Force }
        if ($null -eq $draft.projects.autoDiscover) { $draft.projects | Add-Member -NotePropertyName autoDiscover -NotePropertyValue $true -Force }
        $entries = @($draft.projects.registered | Where-Object { $null -ne $_ })
        Clear-Host
        Show-Header 'Project Management'
        $missingCount = @($entries | Where-Object { -not (Test-Path -LiteralPath (Resolve-ConfigPath $_.path) -PathType Leaf) }).Count
        Show-MenuSection "Registered projects ($($entries.Count) registered, $missingCount missing)"
        if ($entries.Count -eq 0) { Write-Host '  No registered projects.' -ForegroundColor Gray }
        for ($i = 0; $i -lt $entries.Count; $i++) {
            $e = $entries[$i]
            $mode = if (-not $e.enabled) { 'Disabled' } elseif ($e.automaticUpdate) { 'Automatic' } else { 'Ask first' }
            $exists = Test-Path -LiteralPath (Resolve-ConfigPath $e.path) -PathType Leaf
            Show-MenuOption ($i + 1) $e.name
            Write-Host "      $mode | " -ForegroundColor Gray -NoNewline
            if ($exists) { Write-Host 'Available' -ForegroundColor Green } else { Write-Host 'Missing' -ForegroundColor Yellow }
            if ($i -lt ($entries.Count - 1)) { Write-Host '' }
        }
        Write-Host ''
        Write-Host '  Select a project number to manage its settings.' -ForegroundColor Gray
        Show-Separator
        Show-MenuSection 'Project actions'
        Show-MenuOption A 'Add project manually'
        Show-MenuOption R 'Remove registered project'
        Show-MenuOption S 'Scan for projects'
        Show-MenuSection 'Discovery settings'
        Show-MenuOption P 'Manage search directories'
        $discovery = if ($draft.projects.autoDiscover) { 'Enabled' } else { 'Disabled' }
        Show-MenuOption D "Automatic discovery: $discovery"
        Show-Separator
        Show-MenuOption 0 'Return to main menu'
        Write-Host ''
        $choice = Read-Host 'Select an option'
        if ($choice -eq '0') { return }
        try {
            $changed = $false
            if ($choice -eq 'P') {
                Show-SearchDirectoryManager $draft
                continue
            }
            elseif ($choice -eq 'R') {
                if ($entries.Count -eq 0) { Write-Host 'No registered projects to remove.' -ForegroundColor Yellow }
                else {
                    $pick = Read-Host 'Project number to remove (0 cancels)'
                    if ($pick -eq '0') { continue }
                    $n = 0
                    if (-not [int]::TryParse($pick, [ref]$n) -or $n -lt 1 -or $n -gt $entries.Count) { throw 'Invalid project selection.' }
                    Write-Host "Selected: $($entries[$n-1].name)" -ForegroundColor Yellow
                    Write-Host 'Files and search directories will not be deleted. Discovery may find this project again; disable it instead to exclude it.' -ForegroundColor Gray
                    if ((Read-Host 'Remove registration? [y/N]') -match '^(y|yes)$') {
                        $entries = @(for ($j = 0; $j -lt $entries.Count; $j++) { if ($j -ne ($n - 1)) { $entries[$j] } })
                        $changed = $true
                    }
                }
            }
            elseif ($choice -eq 'D') {
                $draft.projects.autoDiscover = -not $draft.projects.autoDiscover
                $changed = $true
            }
            elseif ($choice -eq 'A' -or $choice -eq 'S') {
                $inputPath = ''
                if ($choice -eq 'A') { $inputPath = Read-Host 'Enter .csproj path (relative to config or absolute; blank cancels)' }
                else {
                    $missing = @($entries | Where-Object { -not (Test-Path -LiteralPath (Resolve-ConfigPath $_.path) -PathType Leaf) })
                    Clear-Host
                    Show-Header 'Project Scan Results'
                    Write-Host "Available registrations: $($entries.Count - $missing.Count)" -ForegroundColor Green
                    Write-Host "Missing registrations:   $($missing.Count)" -ForegroundColor $(if ($missing.Count) { 'Yellow' } else { 'Green' })
                    if ($missing.Count -gt 0) {
                        Show-MenuSection 'Missing projects'
                        Write-Host "Missing registered projects: $($missing.Count)" -ForegroundColor Yellow
                        foreach ($entry in $missing) { Write-Host "  $($entry.name): $(Resolve-ConfigPath $entry.path)" }
                        Show-MenuOption 1 'Remove all missing registrations'
                        Show-MenuOption 2 'Review missing projects individually'
                        Show-MenuOption 0 'Keep existing registrations'
                        $review = Read-Host 'Select an option'
                        if ($review -eq '1' -and (Read-Host 'Remove missing registrations only (no files deleted)? [y/N]') -match '^(y|yes)$') {
                            $entries = @($entries | Where-Object { $missing -notcontains $_ })
                            $changed = $true
                        }
                        elseif ($review -eq '2') {
                            foreach ($entry in $missing) {
                                Write-Host "Missing: $($entry.name) - $($entry.path)"
                                $action = Read-Host '[R] Remove registration, [P] Change path, [K] Keep (default)'
                                if ($action -eq 'R' -and (Read-Host 'Remove registration only? [y/N]') -match '^(y|yes)$') {
                                    $entries = @($entries | Where-Object { $_ -ne $entry })
                                    $changed = $true
                                }
                                elseif ($action -eq 'P') {
                                    $newPath = Read-Host 'New .csproj path (blank cancels)'
                                    if (-not [string]::IsNullOrWhiteSpace($newPath)) {
                                        try {
                                            $index = [array]::IndexOf($entries, $entry)
                                            $entry.path = Test-NewProjectPath $newPath $entries $index
                                            Request-ProjectSearchDirectory $draft $entry.path
                                            $changed = $true
                                        }
                                        catch { Write-Warning $_.Exception.Message }
                                    }
                                }
                            }
                        }
                        if ($changed) {
                            $draft.projects | Add-Member -NotePropertyName registered -NotePropertyValue @($entries) -Force
                            Save-ProjectSettings $draft
                            $changed = $false
                        }
                    }
                    Show-MenuSection "Discovery results"
                    $found = @{}
                    foreach ($root in @(Get-ConfiguredSearchRoots $draft)) {
                        Write-Host "Scanning: $root"
                        if (-not (Test-Path -LiteralPath $root -PathType Container)) { Write-Warning "Missing search directory: $root"; continue }
                        foreach ($file in (Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.csproj')) {
                            if ($file.FullName -match '[\\/](bin|obj|\.git|node_modules|kiln-sdk|SDK|SDK Downloads|Tools|AutoUpdate|\.kiln-updater-backups)[\\/]' -or $file.FullName -match '[\\/][^\\/]*( - Copy| - Backup|\.backup)[^\\/]*[\\/]') { continue }
                            try { $p = Test-NewProjectPath $file.FullName $entries; $found[$p] = $true } catch { continue }
                        }
                    }
                    $paths = @($found.Keys | Sort-Object)
                    Write-Host "New projects discovered: $($paths.Count)" -ForegroundColor Cyan
                    if ($paths.Count -eq 0) { Write-Host 'No unregistered Kiln projects found.' }
                    else {
                        for ($i = 0; $i -lt $paths.Count; $i++) { Write-Host "[$($i + 1)] $($paths[$i])" }
                        $pick = Read-Host 'Select a project to register (0 cancels)'
                        $n = 0
                        if ([int]::TryParse($pick, [ref]$n) -and $n -ge 1 -and $n -le $paths.Count) { $inputPath = $paths[$n - 1] }
                    }
                }
                if (-not [string]::IsNullOrWhiteSpace($inputPath)) {
                    $p = Test-NewProjectPath $inputPath $entries
                    Request-ProjectSearchDirectory $draft $p
                    $entries += [pscustomobject]@{name = [IO.Path]::GetFileNameWithoutExtension($p); path = $p; enabled = $true; automaticUpdate = $false }
                    $changed = $true
                }
            }
            else {
                $n = 0
                if (-not [int]::TryParse($choice, [ref]$n) -or $n -lt 1 -or $n -gt $entries.Count) { throw 'Invalid selection.' }
                $index = $n - 1
                $e = $entries[$index]
                Clear-Host
                Show-Header "Manage Project: $($e.name)"
                Write-Host "Path: $($e.path)"
                Show-MenuSection "Project settings"
                Write-Host "[1] Toggle enabled (currently $($e.enabled))"
                Write-Host "[2] Toggle automatic updates (currently $($e.automaticUpdate))"
                Show-MenuOption 3 'Change project path'
                Show-MenuOption 4 'Rename project'
                Show-MenuOption R 'Remove registration'
                Show-MenuOption 0 'Cancel'
                switch (Read-Host 'Select an option') {
                    '1' { $e.enabled = -not $e.enabled; $changed = $true }
                    '2' { if ($e.automaticUpdate -or (Read-Host 'Allow updates without individual confirmation? [y/N]') -match '^(y|yes)$') { $e.automaticUpdate = -not $e.automaticUpdate; $changed = $true } }
                    '3' { $p = Read-Host 'New .csproj path (blank cancels)'; if ($p.Trim()) { $e.path = Test-NewProjectPath $p $entries $index; Request-ProjectSearchDirectory $draft $e.path; $changed = $true } }
                    '4' { $name = Read-Host 'New display name'; if ($name.Trim()) { $e.name = $name.Trim(); $changed = $true } }
                    'R' { Write-Host 'Files will not be deleted. Automatic discovery may find this project again; disable it instead to exclude it.'; if ((Read-Host 'Remove registration? [y/N]') -match '^(y|yes)$') { $entries = @(for ($j = 0; $j -lt $entries.Count; $j++) { if ($j -ne $index) { $entries[$j] } }); $changed = $true } }
                }
            }
            if ($changed) {
                $draft.projects | Add-Member -NotePropertyName registered -NotePropertyValue @($entries) -Force
                Save-ProjectSettings $draft
            }
        }
        catch { Write-Host $_.Exception.Message -ForegroundColor Red }
        Wait-ForContinue
    }
}

# Interactive menu when no operating mode is specified

function Save-RestoreManifest {
    New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null
    $path = Join-Path $BackupRoot 'manifest.json'
    $temp = Join-Path $BackupRoot 'manifest.tmp'
    $json = Format-ConfigurationJson (ConvertTo-Json -InputObject $RestoreManifest -Depth 12)
    [IO.File]::WriteAllText($temp, $json, (New-Object System.Text.UTF8Encoding($false)))
    if (Test-Path -LiteralPath $path) {
        [IO.File]::Replace($temp, $path, [NullString]::Value)
    }
    else {
        [IO.File]::Move($temp, $path)
    }
}

function New-RestoreFileRecord {
    param([string]$Original, [string]$Backup)
    $exists = Test-Path -LiteralPath $Original -PathType Leaf
    $hash = $null
    if ($exists) {
        $hash = (Get-FileHash -LiteralPath $Original -Algorithm SHA256).Hash
        if ((Get-FileHash -LiteralPath $Backup -Algorithm SHA256).Hash -ne $hash) {
            throw "Backup verification failed: $Original"
        }
    }
    [ordered]@{ original = $Original; backup = $Backup; existed = $exists; sha256 = $hash; afterSha256 = $null }
}

function Add-RestoreEntry {
    param([string]$Component, [string]$PreviousVersion, [string]$TargetVersion, [array]$Files, [string]$Recovery)
    $entry = [ordered]@{ component = $Component; previousVersion = $PreviousVersion; targetVersion = $TargetVersion; files = @($Files); recovery = $Recovery; status = 'Pending' }
    $RestoreManifest.entries += $entry
    Save-RestoreManifest
    return $entry
}

function Complete-RestoreEntry {
    param($Entry, [string]$Status = 'Updated')
    foreach ($file in $Entry.files) {
        if (Test-Path -LiteralPath $file.original -PathType Leaf) {
            $file.afterSha256 = (Get-FileHash -LiteralPath $file.original -Algorithm SHA256).Hash
        }
    }
    $Entry.status = $Status
    Save-RestoreManifest
}

function Get-RestoreHistory {
    if (-not (Test-Path -LiteralPath $BackupDirectory -PathType Container)) { return }
    foreach ($dir in (Get-ChildItem -LiteralPath $BackupDirectory -Directory | Sort-Object Name -Descending)) {
        $manifestPath = Join-Path $dir.FullName 'manifest.json'
        $m = $null
        $state = 'Unreadable'
        $operation = 'Unspecified'
        if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
            $state = if (Test-Path -LiteralPath (Join-Path $dir.FullName 'manifest.tmp')) { 'Interrupted' } else { 'Legacy' }
        }
        else {
            try {
                $m = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($m.schemaVersion -ne 1 -or $m.id -ne $dir.Name -or $m.status -notin @('Completed', 'InProgress', 'FailedOrPartial')) { throw 'Invalid manifest identity, schema or status.' }
                $state = $m.status
                if ($state -eq 'InProgress' -or (Test-Path -LiteralPath (Join-Path $dir.FullName 'manifest.tmp'))) { $state = 'Interrupted' }
                if ($m.operation -in @('Update', 'Rollback')) { $operation = $m.operation }
            }
            catch { $m = $null; $state = 'Unreadable' }
        }
        [pscustomobject]@{ Id = $dir.Name; Root = $dir.FullName; Status = $state; Manifest = $m; Operation = $operation }
    }
}
function Show-RestoreHistory {
    param($Points)
    Show-Header 'Update history'
    if (-not @($Points).Count) { Write-Host 'No restore points found.'; return }
    for ($i = 0; $i -lt $Points.Count; $i++) {
        $p = $Points[$i]
        Write-Host "  [$($i+1)] " -ForegroundColor Cyan -NoNewline
        Write-Host "$($p.Id) - $($p.Operation) - " -ForegroundColor White -NoNewline
        Write-Host $p.Status -ForegroundColor $(if ($p.Status -eq 'Completed') { 'Green' } elseif ($p.Status -eq 'Unreadable') { 'Red' } else { 'Yellow' })
        if ($p.Manifest.sourceRestorePoint) { Write-Host "      Source: $($p.Manifest.sourceRestorePoint)" -ForegroundColor Gray }
        foreach ($e in $p.Manifest.entries) {
            $label = if ($p.Operation -eq 'Rollback' -and $e.status -eq 'Updated') { 'Restored' } else { $e.status }
            Write-Host "      $($e.component): $($e.previousVersion) -> $($e.targetVersion) [$label]" -ForegroundColor Gray
        }
    }
    Show-Separator
    Write-Host 'Completed describes the operation, not current backup integrity.' -ForegroundColor Gray
}
function Show-RollbackCancelled {
    Write-Host 'Rollback cancelled.' -ForegroundColor Yellow
    Write-Host 'No component files were modified by rollback. No restore point was created.' -ForegroundColor Green
}
function Show-RestoreVerification {
    $points = @(Get-RestoreHistory)
    Show-RestoreHistory $points
    if (-not $points.Count) { return }
    $n = 0
    $choice = Read-Host 'Restore point number (0 cancels)'
    if (-not [int]::TryParse($choice, [ref]$n) -or $n -lt 1 -or $n -gt $points.Count) { return }
    $point = $points[$n - 1]
    if ($null -eq $point.Manifest) { Write-Warning 'No readable manifest to verify.'; return }
    Show-MenuSection 'Backup integrity (read-only)'
    $valid = 0; $failed = 0; $unverified = 0
    $prefix = [IO.Path]::GetFullPath($point.Root).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    foreach ($entry in $point.Manifest.entries) {
        Write-Host $entry.component -ForegroundColor Cyan
        if ($entry.recovery -ne 'FileSnapshot' -or -not @($entry.files).Count) {
            Write-Host '  No file snapshot to verify.' -ForegroundColor Yellow
            $unverified++; continue
        }
        foreach ($f in $entry.files) {
            try {
                if ($f.existed -ne $true) { Write-Host '  Original absent; no backup hash to verify.' -ForegroundColor Yellow; $unverified++; continue }
                if ($f.sha256 -notmatch '^[0-9a-f]{64}$' -or -not [IO.Path]::IsPathRooted($f.backup)) { throw 'Invalid backup record.' }
                if (-not ([IO.Path]::GetFullPath($f.backup)).StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw 'Backup is outside restore point.' }
                Assert-RecoveryPath $f.backup
                if ((Get-FileHash -LiteralPath $f.backup -Algorithm SHA256).Hash -ne $f.sha256) { throw 'Backup hash mismatch.' }
                Write-Host "  Valid: $($f.backup)" -ForegroundColor Green
                $valid++
            }
            catch { Write-Host "  Failed: $($f.backup) - $($_.Exception.Message)" -ForegroundColor Red; $failed++ }
        }
    }
    Show-Separator
    Write-Host "Valid: $valid | Failed: $failed | Not verified: $unverified"
    Write-Host 'Backup verification does not establish rollback eligibility or buildability.' -ForegroundColor Gray
}
function Assert-RecoveryPath {
    param([string]$Path)
    if (-not [IO.Path]::IsPathRooted($Path)) { throw "Expected absolute path: $Path" }
    $item = Get-Item -LiteralPath $Path -Force
    while ($null -ne $item) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Reparse point not supported: $($item.FullName)" }
        if ($item -is [IO.FileInfo]) { $item = $item.Directory } else { $item = $item.Parent }
    }
}
function Test-ProjectRestoreEntry {
    param($Point, $Entry)
    if ($Point.Status -ne 'Completed' -or $Entry.status -notin @('Updated', 'Restored') -or $Entry.recovery -ne 'FileSnapshot' -or $Entry.component -notlike 'project:*') { throw 'Only completed project snapshots are supported.' }
    $files = @($Entry.files)
    if ($files.Count -ne 2) { throw 'Expected exactly two project configuration files.' }
    $project = @($files | Where-Object { [IO.Path]::GetExtension($_.original) -eq '.csproj' })
    $config = @($files | Where-Object { [IO.Path]::GetFileName($_.original) -eq 'nuget.config' })
    if ($project.Count -ne 1 -or $config.Count -ne 1 -or (Split-Path $project[0].original -Parent) -ne (Split-Path $config[0].original -Parent)) { throw 'Invalid project file pair.' }
    $projectPath = [IO.Path]::GetFullPath($project[0].original)
    if (-not $Registered.ContainsKey($projectPath) -or -not $Registered[$projectPath].enabled) { throw 'Register and enable the original project before restoring it.' }
    $prefix = [IO.Path]::GetFullPath($Point.Root).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    foreach ($f in $files) {
        if ($f.existed -ne $true -or $f.sha256 -notmatch '^[0-9a-f]{64}$' -or $f.afterSha256 -notmatch '^[0-9a-f]{64}$') { throw 'Incomplete file snapshot.' }
        Assert-RecoveryPath $f.original
        Assert-RecoveryPath $f.backup
        if (-not ([IO.Path]::GetFullPath($f.backup)).StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw 'Backup is outside restore point.' }
        if ((Get-FileHash -LiteralPath $f.backup).Hash -ne $f.sha256) { throw "Backup integrity failure: $($f.backup)" }
        if ((Get-FileHash -LiteralPath $f.original).Hash -ne $f.afterSha256) { throw "Current file has changed: $($f.original)" }
    }
}
function Invoke-ProjectRollback {
    param($Point, $Entry)
    try { Test-ProjectRestoreEntry $Point $Entry } catch {
        Write-Warning "Rollback blocked: $($_.Exception.Message)"
        Write-Host 'No component files were modified by rollback. No restore point was created.' -ForegroundColor Green
        return
    }
    Write-Host "Restore $($Entry.component) to $($Entry.previousVersion)?" -ForegroundColor Yellow
    foreach ($f in $Entry.files) { Write-Host "  $($f.original)" }
    if ((Read-Host 'Confirm rollback [y/N]') -ne 'y') { Show-RollbackCancelled; return }
    try { Test-ProjectRestoreEntry $Point $Entry } catch { Write-Warning "Rollback blocked: $($_.Exception.Message)"; Write-Host 'No component files were modified by rollback. No restore point was created.' -ForegroundColor Green; return }
    $BackupRoot = Join-Path $BackupDirectory ((Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    $RestoreManifest = [ordered]@{schemaVersion = 1; updaterVersion = $UpdaterVersion; id = (Split-Path $BackupRoot -Leaf); createdUtc = [DateTime]::UtcNow.ToString('o'); targetVersion = $Entry.previousVersion; status = 'InProgress'; operation = 'Rollback'; sourceRestorePoint = $Point.Id; entries = @() }
    New-Item -ItemType Directory -Path $BackupRoot | Out-Null
    $records = @(foreach ($f in $Entry.files) {
            $copy = Join-Path $BackupRoot ([IO.Path]::GetFileName($f.original))
            Copy-Item -LiteralPath $f.original -Destination $copy
            New-RestoreFileRecord $f.original $copy
        })
    $undo = Add-RestoreEntry $Entry.component $Entry.targetVersion $Entry.previousVersion $records 'FileSnapshot'
    Test-ProjectRestoreEntry $Point $Entry
    try {
        foreach ($f in $Entry.files) {
            Copy-Item -LiteralPath $f.backup -Destination $f.original -Force
            if ((Get-FileHash -LiteralPath $f.original).Hash -ne $f.sha256) { throw 'Restored file hash mismatch.' }
        }
        Complete-RestoreEntry $undo -Status 'Restored'
        $RestoreManifest.status = 'Completed'
        Save-RestoreManifest
    }
    catch {
        $failure = $_
        $recovered = $true
        foreach ($f in $records) {
            try {
                if ((Get-FileHash -LiteralPath $f.backup).Hash -ne $f.sha256) { throw 'Undo backup invalid.' }
                Copy-Item -LiteralPath $f.backup -Destination $f.original -Force
                if ((Get-FileHash -LiteralPath $f.original).Hash -ne $f.sha256) { throw 'Undo verification failed.' }
            }
            catch { $recovered = $false; Write-Warning $_ }
        }
        $undo.status = if ($recovered) { 'Recovered' } else { 'RecoveryFailed' }
        $RestoreManifest.status = 'FailedOrPartial'
        try { Save-RestoreManifest } catch { Write-Warning $_ }
        throw $failure
    }
    Write-Host 'Project configuration restored and hashes verified.' -ForegroundColor Green
    Write-Host "Undo restore point: $BackupRoot"
    Write-Warning 'Build not verified. Restore and build the project separately; the original SDK/feed combination may not be buildable.'
    Write-Host 'No deployment command was executed.'
}
function Get-RestoreCliVersion {
    param([string]$VersionText)
    $v = $VersionText -replace '^kiln\s+', ''
    if ($v -notmatch '^\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.+-]+)?$') { throw "Invalid CLI snapshot version: $VersionText" }
    return $v
}
function Test-CliRestoreEntry {
    param($Point, $Entry)
    if (-not $ComponentEnabled.cli) { throw 'Enable the CLI component before restoring it.' }
    if ($Point.Status -ne 'Completed' -or $Entry.component -ne 'cli' -or $Entry.status -notin @('Updated', 'Restored') -or $Entry.recovery -ne 'FileSnapshot') { throw 'Only completed CLI snapshots are supported.' }
    $files = @($Entry.files)
    if ($files.Count -ne 1 -or $files[0].existed -ne $true) { throw 'CLI rollback requires a previously installed executable.' }
    $f = $files[0]
    $expected = [IO.Path]::GetFullPath((Join-Path $CliDirectory 'kiln.exe'))
    Assert-RecoveryPath $f.original
    Assert-RecoveryPath $f.backup
    if ([IO.Path]::GetFullPath($f.original) -ne $expected) { throw 'CLI snapshot does not match the configured executable path.' }
    $prefix = [IO.Path]::GetFullPath($Point.Root).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if (-not ([IO.Path]::GetFullPath($f.backup)).StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($f.backup) -ne 'kiln.exe') { throw 'Invalid CLI backup location.' }
    if ($f.sha256 -notmatch '^[0-9a-f]{64}$' -or $f.afterSha256 -notmatch '^[0-9a-f]{64}$') { throw 'Incomplete CLI file snapshot.' }
    if ((Get-FileHash -LiteralPath $f.backup).Hash -ne $f.sha256) { throw 'Backup integrity failure.' }
    if ((Get-FileHash -LiteralPath $f.original).Hash -ne $f.afterSha256) { throw 'Current CLI file has changed.' }
    $previous = Get-RestoreCliVersion $Entry.previousVersion
    $current = Get-RestoreCliVersion $Entry.targetVersion
    if ((Get-LocalVersionOutput $expected @('--version')) -ne "kiln $current") { throw 'Current CLI version verification failed.' }
    # An exclusive open detects common file locks before creating a restore point.
    $stream = [IO.File]::Open($expected, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    $stream.Dispose()
}
function Invoke-CliRollback {
    param($Point, $Entry)
    try { Test-CliRestoreEntry $Point $Entry } catch { Write-Warning "Rollback blocked: $($_.Exception.Message)"; return }
    $f = @($Entry.files)[0]
    $previous = Get-RestoreCliVersion $Entry.previousVersion
    $current = Get-RestoreCliVersion $Entry.targetVersion
    Write-Host "Restore standalone CLI to $previous?" -ForegroundColor Yellow
    Write-Host "  $($f.original)"
    if ((Read-Host 'Confirm rollback [y/N]') -ne 'y') { Show-RollbackCancelled; return }
    $stage = Join-Path $CliDirectory ('.kiln-rollback-' + [guid]::NewGuid().ToString('N') + '.exe')
    $undo = $null
    $replaced = $false
    try {
        Test-CliRestoreEntry $Point $Entry
        Assert-RecoveryPath $BackupDirectory
        $BackupRoot = Join-Path $BackupDirectory ((Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
        $RestoreManifest = [ordered]@{schemaVersion = 1; updaterVersion = $UpdaterVersion; id = (Split-Path $BackupRoot -Leaf); createdUtc = [DateTime]::UtcNow.ToString('o'); targetVersion = $previous; status = 'InProgress'; operation = 'Rollback'; sourceRestorePoint = $Point.Id; entries = @() }
        New-Item -ItemType Directory -Path $BackupRoot | Out-Null
        $copy = Join-Path $BackupRoot 'kiln.exe'
        Copy-Item -LiteralPath $f.original -Destination $copy
        $record = New-RestoreFileRecord $f.original $copy
        if ($record.sha256 -ne $f.afterSha256) { throw 'CLI changed during backup.' }
        $undo = Add-RestoreEntry 'cli' $current $previous @($record) 'FileSnapshot'
        Copy-Item -LiteralPath $f.backup -Destination $stage
        if ((Get-FileHash -LiteralPath $stage).Hash -ne $f.sha256) { throw 'Staged CLI hash mismatch.' }
        Test-CliRestoreEntry $Point $Entry
        [IO.File]::Replace($stage, $f.original, [NullString]::Value)
        $replaced = $true
        if ((Get-FileHash -LiteralPath $f.original).Hash -ne $f.sha256 -or (Get-LocalVersionOutput $f.original @('--version')) -ne "kiln $previous") { throw 'Restored CLI verification failed.' }
        Complete-RestoreEntry $undo -Status 'Restored'
        $RestoreManifest.status = 'Completed'
        Save-RestoreManifest
        Write-Host "Standalone CLI restored to $previous; hash and version verified." -ForegroundColor Green
        Write-Host "Undo restore point: $BackupRoot"
        Write-Host 'Projects, templates and extensions were not changed. No deployment command was executed.'
    }
    catch {
        $failure = $_.Exception.Message
        if ($null -ne $undo) {
            $undo.status = 'Failed'
            if ($replaced) {
                try {
                    if ((Get-FileHash -LiteralPath $copy).Hash -ne $record.sha256) { throw 'Undo backup integrity failure.' }
                    Copy-Item -LiteralPath $copy -Destination $stage -Force
                    if ((Get-FileHash -LiteralPath $stage).Hash -ne $record.sha256) { throw 'Undo staging hash mismatch.' }
                    [IO.File]::Replace($stage, $f.original, [NullString]::Value)
                    if ((Get-FileHash -LiteralPath $f.original).Hash -ne $record.sha256 -or (Get-LocalVersionOutput $f.original @('--version')) -ne "kiln $current") { throw 'Undo verification failed.' }
                    $undo.status = 'Recovered'
                    Write-Warning 'Original CLI recovered and verified.'
                }
                catch { $undo.status = 'RecoveryFailed'; Write-Warning "Automatic recovery failed: $($_.Exception.Message). Preserve backup: $copy" }
            }
            $RestoreManifest.status = 'FailedOrPartial'
            try { Save-RestoreManifest } catch { Write-Warning $_ }
        }
        Write-Warning "CLI rollback failed: $failure"
    }
    finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Force -ErrorAction SilentlyContinue }
    }
}
function Show-RecoveryMenu {
    $points = @(Get-RestoreHistory)
    Show-RestoreHistory $points
    if (-not $points.Count) { return }
    $choice = Read-Host 'Restore point number (0 cancels)'
    $n = 0
    if (-not [int]::TryParse($choice, [ref]$n) -or $n -lt 1 -or $n -gt $points.Count) { Show-RollbackCancelled; return }
    $point = $points[$n - 1]
    if ($point.Status -ne 'Completed') { Write-Warning 'Incomplete or unreadable restore point; restoration blocked.'; return }
    $entries = @($point.Manifest.entries | Where-Object { ($_.component -like 'project:*' -or $_.component -eq 'cli') -and $_.status -in @('Updated', 'Restored') -and $_.recovery -eq 'FileSnapshot' })
    if (-not $entries.Count) { Write-Warning 'No supported project or CLI snapshots.'; return }
    for ($i = 0; $i -lt $entries.Count; $i++) { Show-MenuOption ($i + 1) $entries[$i].component }
    $choice = Read-Host 'Component number (0 cancels)'
    if (-not [int]::TryParse($choice, [ref]$n) -or $n -lt 1 -or $n -gt $entries.Count) { Show-RollbackCancelled; return }
    if ($entries[$n - 1].component -eq 'cli') {
        Invoke-CliRollback $point $entries[$n - 1]
    }
    else {
        Invoke-ProjectRollback $point $entries[$n - 1]
    }
}

if ($History) { Show-RestoreHistory @(Get-RestoreHistory); return }
if ($Rollback) { Show-RecoveryMenu; return }
if ($VerifyRestorePoint) { Show-RestoreVerification; return }

if (-not $CheckOnly -and -not $Update) {

    while ($true) {

        Clear-Host

        Show-Header 'Main Menu'
        $currentSettings = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $count = @($currentSettings.projects.registered | Where-Object { $null -ne $_ }).Count
        $installed = 'Not detected'
        $exe = Join-Path $CliDirectory 'kiln.exe'
        if (Test-Path -LiteralPath $exe -PathType Leaf) {
            $probe = Get-LocalVersionOutput $exe @('--version')
            $installed = if ($probe) { $probe } else { 'Version unavailable' }
        }
        $displayVersion = $installed -replace '^kiln\s+', ''

        Write-Host "Installed Kiln:       " -ForegroundColor White -NoNewline
        Write-Host $displayVersion -ForegroundColor $(if ($displayVersion -match '^\d+\.\d+\.\d+') { 'Green' } else { 'Yellow' })

        Write-Host "Registered projects:  " -ForegroundColor White -NoNewline
        Write-Host $count -ForegroundColor White
        Show-Separator
        Show-MenuSection 'Updates'
        Show-MenuOption 1 'Check for updates'
        Show-MenuOption 2 'Update to latest release'
        Show-MenuOption 3 'Update to a specific version'
        Show-MenuOption 4 'Check a specific version'
        Show-MenuSection 'Configuration'
        Show-MenuOption 5 'View current configuration'
        Show-MenuOption 6 'Manage mod projects'
        Show-MenuSection 'Recovery'
        Show-MenuOption 8 'Update history and rollback'
        Show-MenuOption 9 'Verify restore point integrity'
        Show-Separator
        Show-MenuOption 0 'Exit updater'
        Write-Host ''

        $choice = Read-Host "Select an option"

        $RunParams = @{
            ConfigPath = $ConfigPath
        }

        if ($PSBoundParameters.ContainsKey("ModRoot")) { $RunParams.ModRoot = $ModRoot }
        if ($PSBoundParameters.ContainsKey("CliDirectory")) { $RunParams.CliDirectory = $CliDirectory }

        switch ($choice) {
            "1" {
                $RunParams.CheckOnly = $true
            }
            "2" {
                $RunParams.Update = $true
            }
            "3" {
                $selectedVersion = Read-Host "Enter Kiln version"

                if ([string]::IsNullOrWhiteSpace($selectedVersion)) {
                    continue
                }

                $RunParams.Update = $true
                $RunParams.Version = $selectedVersion.Trim()
            }
            "4" {
                $selectedVersion = Read-Host "Enter Kiln version"

                if ([string]::IsNullOrWhiteSpace($selectedVersion)) {
                    continue
                }

                $RunParams.CheckOnly = $true
                $RunParams.Version = $selectedVersion.Trim()
            }
            "5" {
                & $PSCommandPath @RunParams -ViewConfiguration
                Read-Host "Press Enter to return to the menu" | Out-Null
                continue
            }
            "6" {
                Show-ProjectManager
                continue
            }
            "8" {
                try { & $PSCommandPath @RunParams -Rollback } catch { Write-Warning $_ }
                Wait-ForContinue
                continue
            }
            "9" {
                & $PSCommandPath @RunParams -VerifyRestorePoint
                Wait-ForContinue
                continue
            }
            "0" {
                return
            }
            default {
                Write-Host "Invalid option." -ForegroundColor Yellow
                Start-Sleep -Seconds 1
                continue
            }
        }

        if (-not ($RunParams.CheckOnly -or $RunParams.Update)) {
            continue
        }

        try {
            & $PSCommandPath @RunParams
        }
        catch {
            Write-Host ""
            Write-Host "Operation failed:" -ForegroundColor Red
            Write-Host $_.Exception.Message -ForegroundColor Red
        }

        Write-Host ""
        Read-Host "Press Enter to return to the menu" | Out-Null
    }
}

$Repository = "Kiln-Team/kiln"

function Write-Section {
    param([string]$Message)

    Write-Host ""
    Show-Separator
    Write-Host $Message -ForegroundColor Cyan
}

function Confirm-Update {
    param([string]$Message)

    $answer = Read-Host "$Message [y/N]"
    return ($answer -match '^(y|yes)$')
}

function Invoke-Checked {
    param(
        [string]$Command,
        [string[]]$Arguments
    )

    & $Command @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "$Command failed with exit code $LASTEXITCODE"
    }
}

Write-Host ""
Write-Host "Kiln Development Updater - v$UpdaterVersion" -ForegroundColor Cyan
Write-Host "========================"

# Check prerequisites

foreach ($command in @("gh", "dotnet")) {
    if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
        throw "Required command not found: $command"
    }
}

# Find latest release, including prereleases

Write-Section "Checking available releases"

if (-not $Version) {
    $releaseJson = & gh release list `
        -R $Repository `
        --limit 30 `
        --json tagName, isDraft, isPrerelease, publishedAt

    if ($LASTEXITCODE -ne 0) {
        throw "Could not retrieve Kiln releases."
    }

    $releases = $releaseJson | ConvertFrom-Json

    $latest = $releases |
    Where-Object {
        -not $_.isDraft -and
        $_.tagName -match '^v?\d+\.\d+\.\d+'
    } |
    Sort-Object publishedAt -Descending |
    Select-Object -First 1

    if (-not $latest) {
        throw "No suitable Kiln release found."
    }

    $Version = $latest.tagName -replace '^v', ''
}

$Version = $Version -replace '^v', ''

if ($Version -notmatch '^\d+\.\d+\.\d+(?:-[A-Za-z0-9.-]+)?$') {
    throw "Invalid version: $Version"
}

$Tag = "v$Version"
$Feed = "https://frostdev.io/kiln/downloads/$Version/sdk/feed/index.json"

Write-Host "Target version: $Version" -ForegroundColor Green
Write-Host "NuGet feed: $Feed"

# Check installed CLI

Write-Section "Standalone CLI"

$CliPath = Join-Path $CliDirectory "kiln.exe"
$InstalledCli = "Not installed"

if (Test-Path $CliPath) {
    $InstalledCli = (& $CliPath --version | Out-String).Trim()

    if ($LASTEXITCODE -ne 0) {
        throw "Unable to check installed CLI version."
    }
}

Write-Host "Installed: $InstalledCli"
Write-Host "Target:    $Version"

# Check installed templates

Write-Section "Installed templates"

$templateOutput = & dotnet new uninstall | Out-String

if ($LASTEXITCODE -ne 0) {
    throw "Unable to inspect installed templates."
}

$InstalledTemplates = "Not detected"

if ($templateOutput -match 'Kiln\.Templates\s+Version:\s+([^\s]+)') {
    $InstalledTemplates = $Matches[1]
}

Write-Host "Installed: $InstalledTemplates"
Write-Host "Target:    $Version"


# Check VS Code extension

Write-Section "VS Code extension"

$VsCodeAvailable = [bool](
    Get-Command code -ErrorAction SilentlyContinue
)

$InstalledExtension = "Not installed"
$AvailableExtension = "Unknown"
$ExtensionAsset = $null

if ($VsCodeAvailable) {

    $extensionList = & code --list-extensions --show-versions

    if ($LASTEXITCODE -ne 0) {
        throw "Unable to inspect VS Code extensions."
    }

    foreach ($extension in $extensionList) {
        if ($extension -match '^kiln\.kiln-vscode@(.+)$') {
            $InstalledExtension = $Matches[1]
            break
        }
    }

    $assetJson = & gh release view $Tag `
        -R $Repository `
        --json assets

    if ($LASTEXITCODE -ne 0) {
        throw "Unable to inspect Kiln release assets."
    }

    $releaseAssets = $assetJson | ConvertFrom-Json

    $extensionAssets = @(
        $releaseAssets.assets |
        Where-Object {
            $_.name -match '^kiln-vscode-.+\.vsix$'
        }
    )

    if ($extensionAssets.Count -eq 1) {
        $ExtensionAsset = $extensionAssets[0].name

        if ($ExtensionAsset -match '^kiln-vscode-(.+)\.vsix$') {
            $AvailableExtension = $Matches[1]
        }
    }
    elseif ($extensionAssets.Count -gt 1) {
        Write-Warning "Multiple VS Code extension assets found."
    }

    Write-Host "Installed: $InstalledExtension"
    Write-Host "Available: $AvailableExtension"

    if ($InstalledExtension -eq $AvailableExtension) {
        Write-Host "Extension is already up to date." `
            -ForegroundColor Green
    }
    elseif ($ExtensionAsset) {
        Write-Host "Different extension version available." `
            -ForegroundColor Yellow
    }
    else {
        Write-Host "No unambiguous extension asset found."
    }
}
else {
    Write-Host "VS Code command not available. Skipping."
}


# Discover mod projects

Write-Section "Discovering mod projects"

$Candidates = @{}
if ($AutoDiscover) {
    foreach ($root in $SearchRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { Write-Warning "Search directory not found: $root"; continue }
        Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.csproj' |
        Where-Object {
            $_.FullName -notmatch '[\\/](bin|obj|\.git|node_modules|kiln-sdk|SDK|SDK Downloads|Tools|AutoUpdate|\.kiln-updater-backups)[\\/]' -and
            $_.FullName -notmatch '[\\/][^\\/]*( - Copy| - Backup|\.backup)[^\\/]*[\\/]'
        } | ForEach-Object { $Candidates[$_.FullName] = $_ }
    }
}
foreach ($path in $Registered.Keys) {
    if (-not $Registered[$path].enabled) { $Candidates.Remove($path); continue }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Write-Warning "Registered project not found; skipping: $path"; $Candidates.Remove($path); continue }
    $Candidates[$path] = Get-Item -LiteralPath $path
}
$Projects = @(
    foreach ($file in ($Candidates.Values | Sort-Object FullName)) {
        $content = Get-Content -LiteralPath $file.FullName -Raw
        if ($content -match 'Sdk\s*=\s*"Kiln\.Sdk/([^"]+)"') {
            $projectVersion = $Matches[1]
            $entry = $Registered[$file.FullName]
            $automatic = ($null -ne $entry -and $entry.automaticUpdate)
            $mode = if ($automatic) { 'Automatic' } elseif ($null -ne $entry) { 'Ask first' } else { 'Unregistered / ask' }
            [PSCustomObject]@{
                Name            = $file.BaseName
                Path            = $file.FullName
                Folder          = $file.DirectoryName
                Version         = $projectVersion
                Config          = Join-Path $file.DirectoryName 'nuget.config'
                AutomaticUpdate = $automatic
                Mode            = $mode
            }
        }
        elseif ($Registered.ContainsKey($file.FullName)) {
            throw "Registered project does not use Kiln.Sdk: $($file.FullName)"
        }
    }
)

if ($Projects.Count -eq 0) {
    Write-Host "No Kiln projects detected."
}
else {
    $Projects |
    Select-Object Name, Version, Mode, Folder |
    Format-Table -AutoSize
}

# Check-only mode stops here

if ($CheckOnly) {
    Write-Host ""
    Write-Host "Check complete. No changes made." `
        -ForegroundColor Green
    return
}

# Check package feed before making changes

Write-Section "Checking package feed"

try {
    $feedResponse = Invoke-RestMethod -Uri $Feed

    if (-not $feedResponse.resources) {
        throw "Invalid NuGet feed response."
    }

    Write-Host "Package feed is accessible." -ForegroundColor Green
}
catch {
    throw "Unable to access the target NuGet feed: $_"
}

# Prepare backups

$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss-fff"
$BackupRoot = Join-Path $BackupDirectory ($Timestamp + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$RestoreManifest = [ordered]@{
    schemaVersion  = 1
    updaterVersion = $UpdaterVersion
    id             = Split-Path $BackupRoot -Leaf
    createdUtc     = [DateTime]::UtcNow.ToString('o')
    targetVersion  = $Version
    operation      = 'Update'
    status         = 'InProgress'
    entries        = @()
}

# A pending entry is persisted before each mutation. An interrupted run remains InProgress.
try {

    # Update CLI

    Write-Section "Update standalone CLI"

    if (-not $ComponentEnabled.cli) { Write-Host "CLI updates disabled in configuration." }
    elseif ($InstalledCli -eq "kiln $Version") {
        Write-Host "CLI is already up to date." -ForegroundColor Green
    }
    elseif (Confirm-Update "Update standalone CLI to ${Version}?") {

        $DownloadDirectory = Join-Path `
        ([System.IO.Path]::GetTempPath()) `
        ("kiln-update-" + [guid]::NewGuid())

        New-Item -ItemType Directory `
            -Path $DownloadDirectory -Force | Out-Null

        $CliBackup = Join-Path $BackupRoot "kiln.exe"
        $HadExistingCli = Test-Path $CliPath
        $ReplacementStarted = $false

        try {
            Invoke-Checked "gh" @(
                "release", "download", $Tag,
                "-R", $Repository,
                "-D", $DownloadDirectory,
                "-p", "kiln-0*.exe"
            )

            $DownloadedFiles = @(
                Get-ChildItem $DownloadDirectory `
                    -File -Filter "*windows-x86_64.exe"
            )

            if ($DownloadedFiles.Count -ne 1) {
                throw "Expected exactly one Windows x86_64 CLI executable."
            }

            $DownloadedCli = $DownloadedFiles[0]

            $DownloadedVersion = (
                & $DownloadedCli.FullName --version |
                Out-String
            ).Trim()

            if (
                $LASTEXITCODE -ne 0 -or
                $DownloadedVersion -ne "kiln $Version"
            ) {
                throw "Downloaded CLI version verification failed."
            }

            New-Item -ItemType Directory `
                -Path $CliDirectory -Force | Out-Null

            if ($HadExistingCli) {
                New-Item -ItemType Directory `
                    -Path $BackupRoot -Force | Out-Null

                Copy-Item $CliPath $CliBackup
            }

            $entry = Add-RestoreEntry 'cli' $InstalledCli $Version @((New-RestoreFileRecord $CliPath $CliBackup)) 'FileSnapshot'
            $ReplacementStarted = $true

            Copy-Item $DownloadedCli.FullName `
                $CliPath -Force

            $NewCliVersion = (
                & $CliPath --version | Out-String
            ).Trim()

            if (
                $LASTEXITCODE -ne 0 -or
                $NewCliVersion -ne "kiln $Version"
            ) {
                throw "Installed CLI verification failed."
            }

            Complete-RestoreEntry $entry
            Write-Host "CLI updated successfully." `
                -ForegroundColor Green
        }
        catch {
            if ($ReplacementStarted) {
                if ($HadExistingCli -and (Test-Path $CliBackup)) {
                    Copy-Item $CliBackup $CliPath -Force
                    Write-Warning "Previous CLI restored."
                }
                elseif (-not $HadExistingCli) {
                    Remove-Item $CliPath -Force `
                        -ErrorAction SilentlyContinue
                }
            }

            throw
        }
        finally {
            Remove-Item $DownloadDirectory `
                -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    # Update templates

    Write-Section "Update templates"

    if (-not $ComponentEnabled.templates) { Write-Host "Template updates disabled in configuration." }
    elseif ($InstalledTemplates -eq $Version) {
        Write-Host "Templates are already up to date." `
            -ForegroundColor Green
    }
    elseif (Confirm-Update "Update Kiln templates to ${Version}?") {

        Write-Warning 'Template package recovery is not yet implemented; only version metadata will be recorded.'
        if (Confirm-Update 'Proceed without a verified template backup?') {
            $entry = Add-RestoreEntry 'templates' $InstalledTemplates $Version @() 'VersionOnly'
            Invoke-Checked "dotnet" @(
                "new",
                "install",
                "Kiln.Templates@$Version",
                "--add-source",
                $Feed
            )

            Complete-RestoreEntry $entry
            Write-Host "Templates updated successfully." `
                -ForegroundColor Green
        }
    }


    # Update VS Code extension

    Write-Section "Update VS Code extension"

    if (-not $ComponentEnabled.vscodeExtension) { Write-Host "Extension updates disabled in configuration." }
    elseif (-not $VsCodeAvailable) {
        Write-Host "VS Code not available. Skipping."
    }
    elseif (-not $ExtensionAsset) {
        Write-Host "No suitable extension asset found. Skipping."
    }
    elseif ($InstalledExtension -eq $AvailableExtension) {
        Write-Host "Extension is already up to date." `
            -ForegroundColor Green
    }
    elseif (Confirm-Update "Install VS Code extension $AvailableExtension?") {

        $ExtensionDownloadDirectory = Join-Path `
        ([System.IO.Path]::GetTempPath()) `
        ("kiln-vscode-" + [guid]::NewGuid())

        New-Item -ItemType Directory `
            -Path $ExtensionDownloadDirectory -Force | Out-Null

        try {
            Invoke-Checked "gh" @(
                "release", "download", $Tag,
                "-R", $Repository,
                "-D", $ExtensionDownloadDirectory,
                "-p", $ExtensionAsset
            )

            $VsixPath = Join-Path `
                $ExtensionDownloadDirectory $ExtensionAsset

            if (-not (Test-Path $VsixPath)) {
                throw "Downloaded extension file not found."
            }

            Write-Warning 'Extension package recovery is not yet implemented; only version metadata will be recorded.'
            if (-not (Confirm-Update 'Proceed without a verified extension backup?')) {
                Write-Host 'Extension update skipped.'
            }
            else {
                $entry = Add-RestoreEntry 'vscodeExtension' $InstalledExtension $AvailableExtension @() 'VersionOnly'
                Invoke-Checked "code" @(
                    "--install-extension",
                    $VsixPath,
                    "--force"
                )

                # Verify installed extension version

                $extensionList = & code --list-extensions --show-versions

                if ($LASTEXITCODE -ne 0) {
                    throw "Unable to verify installed extension."
                }

                $ExpectedExtension = "kiln.kiln-vscode@$AvailableExtension"

                if ($extensionList -notcontains $ExpectedExtension) {
                    throw "Extension version verification failed."
                }

                Write-Host "VS Code extension updated successfully." `
                    -ForegroundColor Green

                Complete-RestoreEntry $entry
                Write-Host "Reload VS Code if it is currently open."
            }
        }
        finally {
            Remove-Item $ExtensionDownloadDirectory `
                -Recurse -Force -ErrorAction SilentlyContinue
        }
    }


    # Update individual projects

    Write-Section "Update mod projects"

    $ProjectNumber = 0

    foreach ($Project in $Projects) {

        $ProjectNumber++

        Write-Host ""
        Write-Host $Project.Name -ForegroundColor Cyan
        Write-Host "Location: $($Project.Folder)"
        Write-Host "Current:  $($Project.Version)"
        Write-Host "Target:   $Version"

        if (-not (Test-Path $Project.Config)) {
            Write-Warning "No project-local nuget.config found. Skipping."
            continue
        }

        # Validate existing package configuration

        [xml]$NugetXml = Get-Content $Project.Config -Raw

        $Source = $NugetXml.SelectSingleNode(
            "/configuration/packageSources/add[@key='kiln-local']"
        )

        $Mapping = $NugetXml.SelectSingleNode(
            "/configuration/packageSourceMapping/packageSource[@key='kiln-local']/package[@pattern='Kiln.*']"
        )

        if (-not $Source -or -not $Mapping) {
            Write-Warning "Unexpected NuGet configuration. Skipping."
            continue
        }

        if (
            $Project.Version -eq $Version -and
            $Source.GetAttribute("value") -eq $Feed
        ) {
            Write-Host "Project already configured for $Version." `
                -ForegroundColor Green
            continue
        }

        if ($Project.AutomaticUpdate) {
            Write-Host "Automatic update enabled for this project."
        }
        elseif (-not (Confirm-Update "Update $($Project.Name)?")) {
            continue
        }

        $ProjectBackup = Join-Path $BackupRoot `
            "$ProjectNumber-$($Project.Name)"

        New-Item -ItemType Directory `
            -Path $ProjectBackup -Force | Out-Null

        $CsprojBackup = Join-Path $ProjectBackup `
        (Split-Path $Project.Path -Leaf)

        $ConfigBackup = Join-Path $ProjectBackup "nuget.config"

        Copy-Item $Project.Path $CsprojBackup
        Copy-Item $Project.Config $ConfigBackup
        $entry = Add-RestoreEntry "project:$($Project.Name)" $Project.Version $Version @(
            (New-RestoreFileRecord $Project.Path $CsprojBackup)
            (New-RestoreFileRecord $Project.Config $ConfigBackup)
        ) 'FileSnapshot'

        try {
            # Update the existing package source.
            # Preserve the original package source mapping.

            $Source.SetAttribute("value", $Feed)

            $NugetXml.Save($Project.Config)

            # Update the SDK version.

            $ProjectContent = Get-Content $Project.Path -Raw

            $ProjectContent = $ProjectContent -replace `
                'Sdk\s*=\s*"Kiln\.Sdk/[^"]+"', `
                "Sdk=`"Kiln.Sdk/$Version`""

            Set-Content -Path $Project.Path `
                -Value $ProjectContent `
                -Encoding UTF8 -NoNewline

            # Restore and verify compilation.

            Push-Location $Project.Folder

            try {
                Invoke-Checked "dotnet" @(
                    "restore",
                    $Project.Path
                )

                Invoke-Checked "dotnet" @(
                    "build",
                    $Project.Path,
                    "--no-restore"
                )
            }
            finally {
                Pop-Location
            }

            Complete-RestoreEntry $entry
            Write-Host "$($Project.Name) updated successfully." `
                -ForegroundColor Green
        }
        catch {
            Copy-Item $CsprojBackup $Project.Path -Force
            Copy-Item $ConfigBackup $Project.Config -Force

            Write-Warning "Project update failed."
            Write-Warning "Original configuration files restored."
            Write-Warning "Generated build files may require rebuilding."

            throw
        }
    }

    if ($RestoreManifest.entries.Count -gt 0) {
        $RestoreManifest.status = 'Completed'
        Save-RestoreManifest
    }
    else {
        Write-Host 'No restore point needed: no component changes attempted.'
    }
}
catch {
    if ($RestoreManifest.entries.Count -gt 0) {
        $RestoreManifest.status = 'FailedOrPartial'
        try { Save-RestoreManifest } catch { Write-Warning "Unable to save failure status: $_" }
    }
    throw
}

Write-Section "Update complete"

Write-Host "Target version: $Version"

if (Test-Path $BackupRoot) {
    Write-Host "Backups: $BackupRoot"
}

Write-Host "No deployment command was executed."
Write-Host "Check the game runtime separately in Kiln Launcher."
Write-Host "Finished." -ForegroundColor Green
