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

function Show-KilnHeader {
    param(
        [string]$Screen,
        [string]$UpdaterVersion
    )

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

Export-ModuleMember -Function @(
    'Show-Separator'
    'Show-KilnHeader'
    'Show-MenuSection'
    'Show-MenuOption'
    'Wait-ForContinue'
)