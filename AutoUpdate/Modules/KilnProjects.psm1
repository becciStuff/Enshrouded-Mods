function Find-KilnProjects {
    param(
        [bool]$AutoDiscover,
        [string[]]$SearchRoots,
        [hashtable]$Registered
    )

    $ErrorActionPreference = 'Stop'

    $Candidates = @{}

    if ($AutoDiscover) {
        foreach ($root in $SearchRoots) {
            if (-not (Test-Path -LiteralPath $root -PathType Container)) {
                Write-Warning "Search directory not found: $root"
                continue
            }

            Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.csproj' |
            Where-Object {
                $_.FullName -notmatch '[\\/](bin|obj|\.git|node_modules|kiln-sdk|SDK|SDK Downloads|Tools|AutoUpdate|\.kiln-updater-backups)[\\/]' -and
                $_.FullName -notmatch '[\\/][^\\/]*( - Copy| - Backup|\.backup)[^\\/]*[\\/]'
            } | ForEach-Object {
                $Candidates[$_.FullName] = $_
            }
        }
    }

    foreach ($path in $Registered.Keys) {
        if (-not $Registered[$path].enabled) {
            $Candidates.Remove($path)
            continue
        }

        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Write-Warning "Registered project not found; skipping: $path"
            $Candidates.Remove($path)
            continue
        }

        $Candidates[$path] = Get-Item -LiteralPath $path
    }

    foreach ($file in ($Candidates.Values | Sort-Object FullName)) {
        $content = Get-Content -LiteralPath $file.FullName -Raw

        if ($content -match 'Sdk\s*=\s*"Kiln\.Sdk/([^"]+)"') {
            $projectVersion = $Matches[1]
            $entry = $Registered[$file.FullName]
            $automatic = ($null -ne $entry -and $entry.automaticUpdate)

            $mode = if ($automatic) {
                'Automatic'
            }
            elseif ($null -ne $entry) {
                'Ask first'
            }
            else {
                'Unregistered / ask'
            }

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
}

Export-ModuleMember -Function 'Find-KilnProjects'