Import-Module (
    Join-Path $PSScriptRoot 'KilnConfiguration.psm1'
) -ErrorAction Stop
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

Export-ModuleMember -Function @(
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
    'Request-ProjectSearchDirectory'
    'Save-ProjectSettings'
)