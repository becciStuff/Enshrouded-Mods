BeforeAll {
    Import-Module (
        Join-Path $PSScriptRoot '../../Modules/KilnProjectManagement.psm1'
    ) -Force -ErrorAction Stop
}

Describe 'Production configuration JSON formatting' {
    It 'Preserves nested configuration values' {
        $Json = '{"projects":{"autoDiscover":true,"registered":[{"name":"Test Mod","enabled":false}]},"version":1}'

        $Formatted = Format-ConfigurationJson $Json

        $Expected = $Json |
        ConvertFrom-Json |
        ConvertTo-Json -Depth 20 -Compress

        $Actual = $Formatted |
        ConvertFrom-Json |
        ConvertTo-Json -Depth 20 -Compress

        $Actual | Should -BeExactly $Expected
    }

    It 'Preserves quoted strings and escaped characters' {
        $Json = '{"path":"C:\\Mods\\Test","name":"A \"quoted\" name","text":"{example}, [test]: value","newline":"first\nsecond"}'

        $Formatted = Format-ConfigurationJson $Json

        $Expected = $Json |
        ConvertFrom-Json |
        ConvertTo-Json -Depth 20 -Compress

        $Actual = $Formatted |
        ConvertFrom-Json |
        ConvertTo-Json -Depth 20 -Compress

        $Actual | Should -BeExactly $Expected
    }

    It 'Preserves indentation and empty collections' {
        $Json = '{"projects":[],"settings":{}}'

        $Expected = @(
            '{'
            '  "projects": [],'
            '  "settings": {}'
            '}'
        ) -join "`n"

        $Expected += "`n"

        Format-ConfigurationJson $Json |
        Should -BeExactly $Expected
    }
}