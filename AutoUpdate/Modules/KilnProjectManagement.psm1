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

Export-ModuleMember -Function @(
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
    'Test-NewProjectPath'
)