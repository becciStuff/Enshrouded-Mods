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

Export-ModuleMember -Function @(
    'Format-ConfigurationJson'
    'Get-ConfiguredSearchRoots'
)