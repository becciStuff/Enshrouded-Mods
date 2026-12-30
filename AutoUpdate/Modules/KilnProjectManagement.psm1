Import-Module (
    Join-Path $PSScriptRoot 'KilnConfiguration.psm1'
) -ErrorAction Stop
Import-Module (
    Join-Path $PSScriptRoot 'KilnConsole.psm1'
) -ErrorAction Stop

function Resolve-ProjectManagementPath {
    param(
        [string]$Value,
        [string]$ConfigDirectory
    )

    Resolve-KilnConfigPath -Value $Value -ConfigDirectory $ConfigDirectory
}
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
                if ($next -ne '}' -and $next -ne ']') {
                    [void]$result.Append("`n" + ('  ' * $depth))
                }
            }
            { $_ -eq '}' -or $_ -eq ']' } {
                $depth--
                if ($previous -ne '{' -and $previous -ne '[') {
                    [void]$result.Append("`n" + ('  ' * $depth))
                }
                [void]$result.Append($token)
            }
            ',' {
                [void]$result.Append(",`n" + ('  ' * $depth))
            }
            ':' {
                [void]$result.Append(': ')
            }
            default {
                [void]$result.Append($token)
            }
        }
    }

    return ($result.ToString() + "`n")
}
function Get-ConfiguredSearchRoots {
    param(
        $Draft,
        [bool]$HasModRootOverride,
        [string]$ModRoot,
        [string]$ConfigDirectory
    )

    if ($HasModRootOverride) {
        return $ModRoot
    }

    if ($null -eq $Draft.projects.searchDirectories) {
        return $ModRoot
    }

    foreach ($directory in $Draft.projects.searchDirectories) {
        Resolve-KilnConfigPath `
            -Value $directory `
            -ConfigDirectory $ConfigDirectory
    }
}
function Test-NewProjectPath {
    param(
        [string]$InputPath,
        $Entries,
        [int]$IgnoreIndex = -1,
        [string]$ConfigDirectory
    )

    $path = Resolve-KilnConfigPath `
        -Value ($InputPath.Trim().Trim('"')) `
        -ConfigDirectory $ConfigDirectory

    if ([IO.Path]::GetExtension($path) -ne '.csproj' -or
        -not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw 'Select an existing .csproj file.'
    }

    if ((Get-Content -LiteralPath $path -Raw) -notmatch 'Sdk\s*=\s*"Kiln\.Sdk/([^"]+)"') {
        throw 'Project does not contain a supported Kiln SDK reference.'
    }

    for ($i = 0; $i -lt $Entries.Count; $i++) {
        if ($i -ne $IgnoreIndex -and
            (Resolve-KilnConfigPath `
                -Value $Entries[$i].path `
                -ConfigDirectory $ConfigDirectory) -eq $path) {
            throw 'Project is already registered.'
        }
    }

    return $path
}
function Request-ProjectSearchDirectory {
    param(
        $Draft,
        [string]$ProjectPath,
        [string]$ConfigDirectory,
        [bool]$HasModRootOverride
    )

    $folder = Split-Path -Parent $ProjectPath

    $directories = if ($null -eq $Draft.projects.searchDirectories) {
        @($Draft.paths.modRoot)
    }
    else {
        @($Draft.projects.searchDirectories)
    }

    $directories = @($directories | Where-Object { $null -ne $_ })

    foreach ($directory in $directories) {
        $root = (Resolve-KilnConfigPath `
                -Value $directory `
                -ConfigDirectory $ConfigDirectory).TrimEnd([char[]]@('\', '/'))

        if ($folder.Equals($root, [StringComparison]::OrdinalIgnoreCase) -or
            $folder.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            return
        }
    }

    Write-Host ''
    Write-Host 'This project is outside the configured search directories.' -ForegroundColor Yellow
    Write-Host "  $folder" -ForegroundColor Gray

    if ((Read-Host 'Add this directory to automatic discovery? [y/N]') -match '^(y|yes)$') {
        $Draft.projects | Add-Member -NotePropertyName searchDirectories -NotePropertyValue @($directories + $folder) -Force

        Write-Host 'Search directory selected; will be saved with the project.' -ForegroundColor Green

        if ($HasModRootOverride) {
            Write-Warning 'The current ModRoot override takes precedence over saved search directories.'
        }
    }
}
function Save-ProjectSettings {
    param(
        $Draft,
        [Parameter(Mandatory)]
        [string]$ConfigPath,
        [Parameter(Mandatory)]
        [string]$ConfigDirectory
    )

    $temp = Join-Path $ConfigDirectory (
        '.kiln-config-' + [guid]::NewGuid() + '.tmp'
    )

    $backup = "$ConfigPath.$([guid]::NewGuid()).backup"

    try {
        $original = $Draft | ConvertTo-Json -Depth 20 -Compress
        $json = Format-ConfigurationJson $original

        $roundTrip = $json |
        ConvertFrom-Json |
        ConvertTo-Json -Depth 20 -Compress

        if ($roundTrip -cne $original) {
            throw "Configuration formatting validation failed; original file retained."
        }

        [IO.File]::WriteAllText(
            $temp,
            $json,
            [Text.UTF8Encoding]::new($false)
        )

        Invoke-ConfigurationFileReplace `
            -Source $temp `
            -Destination $ConfigPath `
            -Backup $backup

        Write-Host "Configuration saved. Backup: $backup" -ForegroundColor Green
    }
    finally {
        if (Test-Path -LiteralPath $temp) {
            Remove-Item -LiteralPath $temp -Force
        }
    }
}
function Invoke-ConfigurationFileReplace {
    param(
        [string]$Source,
        [string]$Destination,
        [string]$Backup
    )

    [IO.File]::Replace($Source, $Destination, $Backup)
}


function Show-SearchDirectoryManager {
    param(
        $Draft,
        [Parameter(Mandatory)][string]$ConfigPath,
        [Parameter(Mandatory)][string]$ConfigDirectory,
        [bool]$HasModRootOverride,
        [string]$ModRoot,
        [string]$UpdaterVersion
    )
    while ($true) {
        $directories = if ($null -eq $Draft.projects.searchDirectories) { @($Draft.paths.modRoot) } else { @($Draft.projects.searchDirectories) }
        $directories = @($directories | Where-Object { $null -ne $_ })
        Clear-Host
        Show-KilnHeader -Screen 'Search Directories' -UpdaterVersion $UpdaterVersion
        Show-MenuSection "Configured search directories ($($directories.Count))"

        if ($HasModRootOverride) {
            Write-Warning "Current session uses ModRoot override: $ModRoot. Saved changes apply when no override is supplied."
        }

        if ($directories.Count -eq 0) {
            Write-Host '  No search directories configured.' -ForegroundColor Gray
        }

        for ($i = 0; $i -lt $directories.Count; $i++) {
            $resolved = Resolve-ProjectManagementPath $directories[$i]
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
                $resolved = Resolve-ProjectManagementPath $value
                if (-not (Test-Path -LiteralPath $resolved -PathType Container)) { throw 'Select an existing directory.' }
                if (@($directories | ForEach-Object { (Resolve-ProjectManagementPath $_).TrimEnd([char[]]@('\', '/')) }) -contains $resolved.TrimEnd([char[]]@('\', '/'))) { throw 'Directory is already configured.' }
                $directories += $value
            }
            elseif ($choice -eq 'R') {
                $pick = Read-Host 'Directory number to remove (0 cancels)'
                if ($pick -eq '0') { continue }
                $n = 0
                if (-not [int]::TryParse($pick, [ref]$n) -or $n -lt 1 -or $n -gt $directories.Count) { throw 'Invalid directory selection.' }
                if ((Read-Host 'Remove search directory? Registered projects and files are not removed. [y/N]') -notmatch '^(y|yes)
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
    'Show-SearchDirectoryManager'
    'Show-ProjectManager'
)) { continue }
                $directories = @(for ($j = 0; $j -lt $directories.Count; $j++) { if ($j -ne ($n - 1)) { $directories[$j] } })
            }
            else { throw 'Invalid selection.' }
            $Draft.projects | Add-Member -NotePropertyName searchDirectories -NotePropertyValue @($directories) -Force
            Save-ProjectSettings `
                -Draft $Draft `
                -ConfigPath $ConfigPath `
                -ConfigDirectory $ConfigDirectory
        }
        catch {
            Write-Host $_.Exception.Message -ForegroundColor Red
            $Draft = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        }
        Wait-ForContinue
    }
}

function Show-ProjectManager {
    param(
        [Parameter(Mandatory)][string]$ConfigPath,
        [Parameter(Mandatory)][string]$ConfigDirectory,
        [bool]$HasModRootOverride,
        [string]$ModRoot,
        [string]$UpdaterVersion
    )
    while ($true) {
        $draft = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $draft.projects) { $draft | Add-Member -NotePropertyName projects -NotePropertyValue ([pscustomobject]@{}) -Force }
        if ($null -eq $draft.projects.autoDiscover) { $draft.projects | Add-Member -NotePropertyName autoDiscover -NotePropertyValue $true -Force }
        $entries = @($draft.projects.registered | Where-Object { $null -ne $_ })
        Clear-Host
        Show-KilnHeader -Screen 'Project Management' -UpdaterVersion $UpdaterVersion
        $missingCount = @($entries | Where-Object { -not (Test-Path -LiteralPath (Resolve-ProjectManagementPath $_.path) -PathType Leaf) }).Count
        Show-MenuSection "Registered projects ($($entries.Count) registered, $missingCount missing)"
        if ($entries.Count -eq 0) { Write-Host '  No registered projects.' -ForegroundColor Gray }
        for ($i = 0; $i -lt $entries.Count; $i++) {
            $e = $entries[$i]
            $mode = if (-not $e.enabled) { 'Disabled' } elseif ($e.automaticUpdate) { 'Automatic' } else { 'Ask first' }
            $exists = Test-Path -LiteralPath (Resolve-ProjectManagementPath $e.path) -PathType Leaf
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
                Show-SearchDirectoryManager `
                    -Draft $draft `
                    -ConfigPath $ConfigPath `
                    -ConfigDirectory $ConfigDirectory `
                    -HasModRootOverride $HasModRootOverride `
                    -ModRoot $ModRoot `
                    -UpdaterVersion $UpdaterVersion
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
                    if ((Read-Host 'Remove registration? [y/N]') -match '^(y|yes)
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
)) {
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
                    $missing = @($entries | Where-Object { -not (Test-Path -LiteralPath (Resolve-ProjectManagementPath $_.path) -PathType Leaf) })
                    Clear-Host
                    Show-KilnHeader -Screen 'Project Scan Results' -UpdaterVersion $UpdaterVersion
                    Write-Host "Available registrations: $($entries.Count - $missing.Count)" -ForegroundColor Green
                    Write-Host "Missing registrations:   $($missing.Count)" -ForegroundColor $(if ($missing.Count) { 'Yellow' } else { 'Green' })
                    if ($missing.Count -gt 0) {
                        Show-MenuSection 'Missing projects'
                        Write-Host "Missing registered projects: $($missing.Count)" -ForegroundColor Yellow
                        foreach ($entry in $missing) { Write-Host "  $($entry.name): $(Resolve-ProjectManagementPath $entry.path)" }
                        Show-MenuOption 1 'Remove all missing registrations'
                        Show-MenuOption 2 'Review missing projects individually'
                        Show-MenuOption 0 'Keep existing registrations'
                        $review = Read-Host 'Select an option'
                        if ($review -eq '1' -and (Read-Host 'Remove missing registrations only (no files deleted)? [y/N]') -match '^(y|yes)
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
)) {
                            $entries = @($entries | Where-Object { $missing -notcontains $_ })
                            $changed = $true
                        }
                        elseif ($review -eq '2') {
                            foreach ($entry in $missing) {
                                Write-Host "Missing: $($entry.name) - $($entry.path)"
                                $action = Read-Host '[R] Remove registration, [P] Change path, [K] Keep (default)'
                                if ($action -eq 'R' -and (Read-Host 'Remove registration only? [y/N]') -match '^(y|yes)
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
)) {
                                    $entries = @($entries | Where-Object { $_ -ne $entry })
                                    $changed = $true
                                }
                                elseif ($action -eq 'P') {
                                    $newPath = Read-Host 'New .csproj path (blank cancels)'
                                    if (-not [string]::IsNullOrWhiteSpace($newPath)) {
                                        try {
                                            $index = [array]::IndexOf($entries, $entry)
                                            $entry.path = Test-NewProjectPath $newPath $entries $index -ConfigDirectory $ConfigDirectory
                                            Request-ProjectSearchDirectory $draft $entry.path -ConfigDirectory $ConfigDirectory -HasModRootOverride $HasModRootOverride
                                            $changed = $true
                                        }
                                        catch { Write-Warning $_.Exception.Message }
                                    }
                                }
                            }
                        }
                        if ($changed) {
                            $draft.projects | Add-Member -NotePropertyName registered -NotePropertyValue @($entries) -Force
                            Save-ProjectSettings `
                                -Draft $Draft `
                                -ConfigPath $ConfigPath `
                                -ConfigDirectory $ConfigDirectory
                            $changed = $false
                        }
                    }
                    Show-MenuSection "Discovery results"
                    $found = @{}
                    foreach ($root in @(Get-ConfiguredSearchRoots `
                                -Draft $draft `
                                -HasModRootOverride $HasModRootOverride `
                                -ModRoot $ModRoot `
                                -ConfigDirectory $ConfigDirectory)) {
                        Write-Host "Scanning: $root"
                        if (-not (Test-Path -LiteralPath $root -PathType Container)) { Write-Warning "Missing search directory: $root"; continue }
                        foreach ($file in (Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.csproj')) {
                            if ($file.FullName -match '[\\/](bin|obj|\.git|node_modules|kiln-sdk|SDK|SDK Downloads|Tools|AutoUpdate|\.kiln-updater-backups)[\\/]' -or $file.FullName -match '[\\/][^\\/]*( - Copy| - Backup|\.backup)[^\\/]*[\\/]') { continue }
                            try { $p = Test-NewProjectPath $file.FullName $entries -ConfigDirectory $ConfigDirectory; $found[$p] = $true } catch { continue }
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
                    $p = Test-NewProjectPath $inputPath $entries -ConfigDirectory $ConfigDirectory
                    Request-ProjectSearchDirectory $draft $p -ConfigDirectory $ConfigDirectory -HasModRootOverride $HasModRootOverride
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
                Show-KilnHeader -Screen "Manage Project: $($e.name)" -UpdaterVersion $UpdaterVersion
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
                    '2' { if ($e.automaticUpdate -or (Read-Host 'Allow updates without individual confirmation? [y/N]') -match '^(y|yes)
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
)) { $e.automaticUpdate = -not $e.automaticUpdate; $changed = $true } }
                    '3' { $p = Read-Host 'New .csproj path (blank cancels)'; if ($p.Trim()) { $e.path = Test-NewProjectPath $p $entries $index -ConfigDirectory $ConfigDirectory; Request-ProjectSearchDirectory $draft $e.path -ConfigDirectory $ConfigDirectory -HasModRootOverride $HasModRootOverride; $changed = $true } }
                    '4' { $name = Read-Host 'New display name'; if ($name.Trim()) { $e.name = $name.Trim(); $changed = $true } }
                    'R' { Write-Host 'Files will not be deleted. Automatic discovery may find this project again; disable it instead to exclude it.'; if ((Read-Host 'Remove registration? [y/N]') -match '^(y|yes)
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
)) { $entries = @(for ($j = 0; $j -lt $entries.Count; $j++) { if ($j -ne $index) { $entries[$j] } }); $changed = $true } }
                }
            }
            if ($changed) {
                $draft.projects | Add-Member -NotePropertyName registered -NotePropertyValue @($entries) -Force
                Save-ProjectSettings `
                    -Draft $Draft `
                    -ConfigPath $ConfigPath `
                    -ConfigDirectory $ConfigDirectory
            }
        }
        catch { Write-Host $_.Exception.Message -ForegroundColor Red }
        Wait-ForContinue
    }
}

Export-ModuleMember -Function @(
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
)