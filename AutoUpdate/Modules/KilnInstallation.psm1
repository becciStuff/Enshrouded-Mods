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

function Show-KilnLocalInstallation {
    param(
        [string]$Component,
        [string]$CliDirectory,
        [bool]$CommandAvailable
    )

    switch ($Component) {
        'cli' {
            $exe = Join-Path $CliDirectory 'kiln.exe'
            Write-Host "  Executable: $exe"

            if (Test-Path -LiteralPath $exe -PathType Leaf) {
                $v = Get-LocalVersionOutput $exe @('--version')

                if ($v) {
                    Write-Host "  Installed: $v"
                }
                else {
                    Write-Host '  Executable exists; version check failed.' -ForegroundColor Yellow
                }
            }
            else {
                Write-Host '  Not found at configured path.' -ForegroundColor Yellow
            }
        }

        'templates' {
            if (-not $CommandAvailable) {
                Write-Host '  Unknown: dotnet unavailable.'
                return
            }

            $v = Get-LocalVersionOutput 'dotnet' @('new', 'uninstall')

            if (-not $v) {
                Write-Host '  Unknown: template inspection failed.'
            }
            elseif ($v -match 'Kiln\.Templates\s+Version:\s+([^\s]+)') {
                Write-Host "  Installed: $($Matches[1])"
            }
            elseif ($v -match 'Kiln\.Templates') {
                Write-Host '  Package detected; version not recognised.'
            }
            else {
                Write-Host '  Not detected in template listing.'
            }
        }

        'vscodeExtension' {
            if (-not $CommandAvailable) {
                Write-Host '  Unknown: VS Code CLI unavailable.'
                return
            }

            $v = Get-LocalVersionOutput 'code' @('--list-extensions', '--show-versions')

            if ($null -eq $v) {
                Write-Host '  Unknown: extension inspection failed.'
            }
            elseif ($v -match '(?m)^kiln\.kiln-vscode@([^\r\n]+)') {
                Write-Host "  Installed: $($Matches[1])"
            }
            else {
                Write-Host '  Not detected in VS Code extension listing.'
            }
        }
    }
}

Export-ModuleMember -Function @(
    'Get-LocalVersionOutput'
    'Show-KilnLocalInstallation'
)