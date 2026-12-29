Describe 'External command isolation' {

    BeforeEach {
        Mock Get-Command {
            Microsoft.PowerShell.Core\Get-Command `
                -Name $Name `
                -ErrorAction Stop
        }

        Mock Get-Command {
            return
        } -ParameterFilter {
            $Name -in @('dotnet', 'gh', 'code')
        }
    }

    It 'Simulates dotnet being unavailable' {
        Get-Command dotnet -ErrorAction SilentlyContinue |
        Should -BeNullOrEmpty

        Should -Invoke Get-Command -Times 1 -Exactly `
            -ParameterFilter { $Name -eq 'dotnet' }
    }

    It 'Simulates GitHub CLI being unavailable' {
        Get-Command gh -ErrorAction SilentlyContinue |
        Should -BeNullOrEmpty

        Should -Invoke Get-Command -Times 1 -Exactly `
            -ParameterFilter { $Name -eq 'gh' }
    }

    It 'Simulates VS Code CLI being unavailable' {
        Get-Command code -ErrorAction SilentlyContinue |
        Should -BeNullOrEmpty

        Should -Invoke Get-Command -Times 1 -Exactly `
            -ParameterFilter { $Name -eq 'code' }
    }

    It 'Preserves access to unrelated PowerShell commands' {
        $Result = Get-Command Get-Content -ErrorAction Stop

        @($Result).Count | Should -Be 1
        $Result.Name | Should -BeExactly 'Get-Content'
    }

    It 'Intercepts command discovery inside an invoked script' {
        $ProbePath = Join-Path $TestDrive 'CommandProbe.ps1'

        @'
Get-Command dotnet -ErrorAction SilentlyContinue
Get-Command gh -ErrorAction SilentlyContinue
Get-Command code -ErrorAction SilentlyContinue
'@ | Set-Content -LiteralPath $ProbePath -Encoding UTF8

        $Result = & $ProbePath

        $Result | Should -BeNullOrEmpty

        foreach ($Tool in @('dotnet', 'gh', 'code')) {
            Should -Invoke Get-Command -Times 1 -Exactly `
                -ParameterFilter { $Name -eq $Tool }
        }
    }

    It 'Preserves unrelated commands inside an invoked script' {
        $ProbePath = Join-Path $TestDrive 'FallbackProbe.ps1'

        @'
Get-Command Get-Content -ErrorAction Stop
'@ | Set-Content -LiteralPath $ProbePath -Encoding UTF8

        $Result = & $ProbePath

        $Result | Should -Not -BeNullOrEmpty
        $Result.Name | Should -BeExactly 'Get-Content'
    }
}