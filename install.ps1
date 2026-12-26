<#
  Installs the chatgpt-images skill globally (for every project) on Windows.
    irm https://raw.githubusercontent.com/danielwork696/chatgpt-images-skill/main/install.ps1 | iex
  From a downloaded copy:  .\install.ps1 [-Target codex|claude|both]
  Run it again to update. No administrator rights, no keys, nothing else is changed.
#>
param([ValidateSet('codex', 'claude', 'both')][string]$Target = 'codex')

& {
    param($Target, $Here)
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $name = 'chatgpt-images'
    $tmp = $null
    try {
        $src = if ($Here) { Join-Path $Here "skills\$name" } else { $null }
        if (-not $src -or -not (Test-Path -LiteralPath (Join-Path $src 'SKILL.md'))) {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $tmp = Join-Path ([IO.Path]::GetTempPath()) ("$name-" + [guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory -Path $tmp | Out-Null
            Write-Host 'Descarc skill-ul de pe GitHub...'
            Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/danielwork696/chatgpt-images-skill/archive/refs/heads/main.zip' -OutFile "$tmp\s.zip"
            Expand-Archive -LiteralPath "$tmp\s.zip" -DestinationPath "$tmp\x"
            $src = Join-Path $tmp "x\chatgpt-images-skill-main\skills\$name"
        }
        if (-not (Test-Path -LiteralPath (Join-Path $src 'SKILL.md'))) { throw 'SKILL.md lipseste din pachet.' }

        $dests = @()
        if ($Target -in 'codex', 'both') {
            # an older copy made by Codex's $skill-installer lives in CODEX_HOME: update that one, no duplicates
            $codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $env:USERPROFILE '.codex' }
            $old = Join-Path $codexHome "skills\$name"
            $dests += if (Test-Path -LiteralPath $old) { $old } else { Join-Path $env:USERPROFILE ".agents\skills\$name" }
        }
        if ($Target -in 'claude', 'both') { $dests += Join-Path $env:USERPROFILE ".claude\skills\$name" }

        foreach ($d in $dests) {
            if (Test-Path -LiteralPath $d) {
                # keep the previous version outside the skills folder, so it is not loaded as a second skill
                $bak = Join-Path $env:LOCALAPPDATA ("$name\backup\" + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bak) | Out-Null
                Copy-Item -LiteralPath $d -Destination $bak -Recurse
                Write-Host "Versiunea veche a fost salvata in: $bak"
            }
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            Copy-Item -Path (Join-Path $src '*') -Destination $d -Recurse -Force
            Write-Host "Instalat in: $d" -ForegroundColor Green
        }
        $ask = 'Fa-mi un banner pentru magazin cu textul "Reduceri -30%"'
        Write-Host 'Gata. Deschide un chat nou si scrie:'
        if ($Target -in 'claude', 'both') { Write-Host "  in Claude Code: /chatgpt-images $ask" }
        if ($Target -in 'codex', 'both') { Write-Host ('  in Codex: $chatgpt-images ' + $ask) }
    } finally {
        if ($tmp -and (Test-Path -LiteralPath $tmp)) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
} $Target $PSScriptRoot
