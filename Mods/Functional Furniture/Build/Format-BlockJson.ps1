function Format-BlockJson([string]$Json) {
    $tokens = [regex]::Matches($Json, '"(?:\\.|[^"\\])*"|[{}\[\],:]|[^\s{}\[\],:"]+')
    $builder = New-Object System.Text.StringBuilder
    $depth = 0
    $newline = [Environment]::NewLine
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        $token = $tokens[$i].Value
        $previous = if ($i -gt 0) { $tokens[$i - 1].Value } else { '' }
        $next = if ($i + 1 -lt $tokens.Count) { $tokens[$i + 1].Value } else { '' }
        switch -CaseSensitive ($token) {
            { $_ -eq '{' -or $_ -eq '[' } {
                [void]$builder.Append($token)
                $depth++
                if ($next -ne '}' -and $next -ne ']') {
                    [void]$builder.Append($newline + ('  ' * $depth))
                }
            }
            { $_ -eq '}' -or $_ -eq ']' } {
                $depth--
                if ($previous -ne '{' -and $previous -ne '[') {
                    [void]$builder.Append($newline + ('  ' * $depth))
                }
                [void]$builder.Append($token)
            }
            ',' { [void]$builder.Append(',' + $newline + ('  ' * $depth)) }
            ':' { [void]$builder.Append(': ') }
            default { [void]$builder.Append($token) }
        }
    }
    return $builder.ToString()
}
