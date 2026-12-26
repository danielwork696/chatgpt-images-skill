<#
.SYNOPSIS
  Generate or edit images with ChatGPT's image model (gpt-image-2) through the locally installed
  Codex / ChatGPT desktop app. Uses the built-in `image_gen` tool with the ChatGPT login:
  no OpenAI API key, no extra service.

.DESCRIPTION
  Runs `codex exec` non-interactively in a throw-away folder with a read-only sandbox, asks the
  agent to call its built-in image_gen tool, then copies the result(s) from
  $CODEX_HOME\generated_images\<thread_id>\ to -Out. Prints one JSON object on stdout.
  When ChatGPT hits its usage limit (or is unavailable), the same brief goes to kie.ai
  (GPT Image 2.6, paid credits, key in env KIE_API_KEY) - see -Provider.

.EXAMPLE
  gen-image.ps1 -PromptFile brief.txt -Out C:\site\img\hero.png -Aspect 16:9
.EXAMPLE
  gen-image.ps1 -PromptFile brief.txt -Out C:\site\img\card.jpg -Aspect 1:1 -Count 3
.EXAMPLE
  gen-image.ps1 -PromptFile edit.txt -Ref C:\in\photo.jpg -Edit -Out C:\out\photo-edited.png
.EXAMPLE
  gen-image.ps1 -PromptFile brief.txt -Out C:\out\fb-ad.jpg -Aspect 16:9 -Size 1200x628
#>
[CmdletBinding()]
param(
    # Image brief. Prefer -PromptFile (UTF-8) for Romanian/Russian text so nothing gets mangled.
    [string]$Prompt,
    [string]$PromptFile,

    # Destination file (.png / .jpg / .jpeg). With -Count > 1 files get -1, -2, ... suffixes.
    [Parameter(Mandatory = $true)][string]$Out,

    # Canvas shape: 1:1, 16:9, 9:16, 4:5, 5:4, 3:2, 2:3, 4:3, 3:4, 21:9, 3:1 ...
    [string]$Aspect,

    # Exact final pixel size, e.g. 1200x628. The generated image is cover-cropped + resized to it.
    # Generate with the closest -Aspect first so almost nothing is cropped.
    [string]$Size,

    # Input images (references, or the edit target when -Edit is set). Order = Image 1, Image 2, ...
    [string[]]$Ref,
    # Optional role per -Ref image, same order (e.g. "style reference", "product to keep identical").
    [string[]]$RefRole,
    # Treat -Ref[0] as the image to edit (keep everything not mentioned unchanged).
    [switch]$Edit,

    # Ask for a genuinely transparent background (PNG with alpha).
    [switch]$Transparent,

    # Number of separate variants (one image_gen call each). Max 6.
    [ValidateRange(1, 6)][int]$Count = 1,

    # Overwrite -Out if it exists (default: write hero-v2.png, hero-v3.png ... instead).
    [switch]$Force,

    # Also save the brief next to the image as <name>.prompt.txt.
    [switch]$SavePrompt,

    [int]$TimeoutSec = 900,

    # Optional override of the Codex *agent* model (not the image model).
    [string]$CodexModel,

    # Load the user's full ~/.codex/config.toml (MCP servers, plugins...). Default is a lean run
    # (--ignore-user-config): ~3x fewer Codex tokens, faster. Lean run falls back to full automatically.
    [switch]$FullConfig,

    # Keep the temp run folder (events.jsonl, stderr) for debugging.
    [switch]$KeepWork,

    # Who generates: auto = ChatGPT (Codex) first, kie.ai automatically when ChatGPT hits its usage
    # limit / is unavailable; chatgpt = ChatGPT only; kie = kie.ai only (paid credits).
    [ValidateSet('auto', 'chatgpt', 'kie')][string]$Provider = 'auto',

    # kie.ai model id override (default: newest GPT Image model, see $KieDefaults below).
    [string]$KieModel,
    # kie.ai quality / resolution option where the model supports it (e.g. medium, high / 1K, 2K, 4K).
    [string]$KieQuality,

    # After ChatGPT reports a usage limit without a reset time, skip it for this many minutes.
    [int]$LimitCooldownMin = 30
)

$ErrorActionPreference = 'Stop'
$utf8 = [System.Text.UTF8Encoding]::new($false)
$OutputEncoding = $utf8
try { [Console]::OutputEncoding = $utf8 } catch {}

function Write-Result($obj, [int]$code) {
    $obj | ConvertTo-Json -Depth 6 -Compress | Write-Output
    exit $code
}
function Fail([string]$msg, $extra = @{}) {
    $o = [ordered]@{ ok = $false; error = $msg }
    foreach ($k in $extra.Keys) { $o[$k] = $extra[$k] }
    Write-Result $o 1
}

# ---------- 1. Brief ----------
if ($PromptFile) {
    if (-not (Test-Path -LiteralPath $PromptFile)) { Fail "PromptFile not found: $PromptFile" }
    $brief = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $PromptFile).Path, [System.Text.Encoding]::UTF8)
} elseif ($Prompt) {
    $brief = $Prompt
} else {
    Fail "Give -Prompt or -PromptFile."
}
$brief = $brief.Trim()
if (-not $brief) { Fail "The brief is empty." }

# ---------- 2. Locate codex.exe ----------
function Find-Codex {
    if ($env:CODEX_EXE -and (Test-Path -LiteralPath $env:CODEX_EXE)) { return $env:CODEX_EXE }
    $cmd = Get-Command codex -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    try {
        $pkgs = Get-AppxPackage -Name 'OpenAI.Codex' -ErrorAction SilentlyContinue |
            Sort-Object { [version]$_.Version } -Descending
        foreach ($p in $pkgs) {
            $c = Join-Path $p.InstallLocation 'app\resources\codex.exe'
            if (Test-Path -LiteralPath $c) { return $c }
        }
    } catch {}
    $run = Get-Process -Name codex -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -like '*OpenAI.Codex*\app\resources\codex.exe' } | Select-Object -First 1
    if ($run) { return $run.Path }
    $fallback = Join-Path $env:USERPROFILE '.codex\.sandbox-bin\codex.exe'
    if (Test-Path -LiteralPath $fallback) { return $fallback }
    return $null
}
$codex = if ($Provider -ne 'kie') { Find-Codex } else { $null }
if (-not $codex -and $Provider -eq 'chatgpt') {
    Fail "codex.exe not found. Install/open the ChatGPT (Codex) desktop app, or set CODEX_EXE to the full path of codex.exe."
}
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $env:USERPROFILE '.codex' }

# ---------- 3. Inputs ----------
$refPaths = @()
# powershell -File passes "a.jpg,b.png" as one string: split it (unless that is a real file name)
if ($Ref -and $Ref.Count -eq 1 -and $Ref[0] -like '*,*' -and -not (Test-Path -LiteralPath $Ref[0])) { $Ref = @($Ref[0] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
if ($RefRole -and $RefRole.Count -eq 1 -and $RefRole[0] -like '*|*') { $RefRole = @($RefRole[0] -split '\|' | ForEach-Object { $_.Trim() }) }
if ($Ref) {
    foreach ($r in $Ref) {
        if (-not (Test-Path -LiteralPath $r)) { Fail "Reference image not found: $r" }
        $refPaths += (Resolve-Path -LiteralPath $r).Path
    }
}
if ($refPaths.Count -gt 5) { Fail "At most 5 -Ref images per run (image_gen limit). Combine references or run in steps." }
if ($Edit -and $refPaths.Count -eq 0) { Fail "-Edit needs at least one -Ref image (the image to edit)." }

$sizeW = 0; $sizeH = 0
if ($Size) {
    if ($Size -notmatch '^\s*(\d+)\s*[xX×]\s*(\d+)\s*$') { Fail "-Size must look like 1200x628" }
    $sizeW = [int]$Matches[1]; $sizeH = [int]$Matches[2]
    if (-not $Aspect) {
        # pick the nearest standard aspect for generation
        $r = $sizeW / [double]$sizeH
        $std = @{ '1:1' = 1.0; '16:9' = 16 / 9.0; '9:16' = 9 / 16.0; '4:5' = 0.8; '5:4' = 1.25; '3:2' = 1.5; '2:3' = 2 / 3.0; '4:3' = 4 / 3.0; '3:4' = 0.75; '21:9' = 21 / 9.0; '3:1' = 3.0 }
        $Aspect = ($std.GetEnumerator() | Sort-Object { [math]::Abs([math]::Log($_.Value / $r)) } | Select-Object -First 1).Key
    }
}

# ---------- 4. Instruction wrapper ----------
# Canvas / transparency lines go INSIDE the brief, because the agent forwards the brief verbatim to image_gen
# (image_gen has no size parameter: the shape comes from the prompt; transparency is a tool flag).
$head = New-Object System.Collections.Generic.List[string]
if ($Aspect) {
    $shape = 'square'
    if ($Aspect -match '^\s*(\d+(?:\.\d+)?)\s*:\s*(\d+(?:\.\d+)?)\s*$') {
        $ar = [double]$Matches[1] / [double]$Matches[2]
        if ($ar -gt 1.05) { $shape = 'landscape, wider than tall' } elseif ($ar -lt 0.95) { $shape = 'portrait, taller than wide' }
    }
    $head.Add("Canvas: $Aspect aspect ratio ($shape).")
}
if ($Transparent) { $head.Add('Background: fully transparent (PNG alpha). No backdrop, no floor, no frame, no checkerboard; clean edges, no halo.') }
if ($refPaths.Count -gt 0) {
    for ($i = 0; $i -lt $refPaths.Count; $i++) {
        $role = $null
        if ($RefRole -and $i -lt $RefRole.Count -and $RefRole[$i]) { $role = $RefRole[$i] }
        elseif ($Edit -and $i -eq 0) { $role = 'edit target' }
        else { $role = 'reference' }
        $head.Add("Image $($i + 1): $role.")
    }
    if ($Edit) { $head.Add('Edit Image 1: change only what is requested below; keep everything else unchanged.') }
}
$fullBrief = if ($head.Count -gt 0) { (($head -join "`n") + "`n" + $brief) } else { $brief }

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('You are a non-interactive image-generation runner.')
$lines.Add('Use ONLY your built-in image_gen tool (image_gen.imagegen). Do not run shell commands, do not write code or files, do not use scripts, SDKs or API keys, do not ask questions.')
if ($Count -gt 1) {
    $lines.Add("Generate exactly $Count images: make $Count SEPARATE image_gen calls, each a distinct variant of the same brief (vary composition and details; keep every hard requirement and all quoted text identical).")
} else {
    $lines.Add('Generate exactly ONE image with a single image_gen call.')
}
$lines.Add("Set transparent_background to $(if ($Transparent) { 'true' } else { 'false' }).")
if ($refPaths.Count -gt 0) {
    $lines.Add("$($refPaths.Count) input image(s) are attached, in this order (Image 1 = first). Include ALL of them in every image_gen call (referenced_image_paths with these absolute paths, or num_last_images_to_include = $($refPaths.Count)):")
    foreach ($p in $refPaths) { $lines.Add("  $p") }
}
$lines.Add('Use the brief below as the image_gen prompt, verbatim and complete. Keep every quoted text EXACTLY as written, character for character, including diacritics (ă â î ș ț) and Cyrillic letters. Do not translate, shorten, paraphrase or "improve" it.')
$lines.Add('')
$lines.Add('=== IMAGE BRIEF ===')
$lines.Add($fullBrief)
$lines.Add('=== END BRIEF ===')
$lines.Add('')
$lines.Add('When finished, reply with ONLY the absolute path(s) of the generated image file(s), one per line.')
$lines.Add('If image_gen fails, reply with one line: "ERROR: LIMIT - <exact error>" for a usage/rate limit or quota, "ERROR: POLICY - <exact error>" for a content/safety refusal, otherwise "ERROR: OTHER - <exact error>".')
$instruction = ($lines -join "`n")

# ---------- 5. Run codex exec ----------
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("chatgpt-images\" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
New-Item -ItemType Directory -Force -Path $work | Out-Null
$inFile = Join-Path $work 'instruction.txt'
[System.IO.File]::WriteAllText($inFile, $instruction, $utf8)

function Quote-Arg([string]$a) { if ($a -match '[\s"]') { '"' + ($a -replace '"', '\"') + '"' } else { $a } }

function Invoke-CodexRun([bool]$lean, [string]$tag) {
    $evFile = Join-Path $work "events-$tag.jsonl"
    $errFile = Join-Path $work "stderr-$tag.txt"
    $lastFile = Join-Path $work "last-$tag.txt"
    $argsList = @('exec', '--skip-git-repo-check', '--ephemeral', '-s', 'read-only', '-C', $work, '--json', '-o', $lastFile,
        '-c', 'model_reasoning_effort=low', '--color', 'never')
    if ($lean) { $argsList += '--ignore-user-config' }
    if ($CodexModel) { $argsList += @('-m', $CodexModel) }
    foreach ($p in $refPaths) { $argsList += @('-i', $p) }
    $argsList += '-'
    $argLine = ($argsList | ForEach-Object { Quote-Arg $_ }) -join ' '

    $t0 = Get-Date
    $proc = Start-Process -FilePath $codex -ArgumentList $argLine -WorkingDirectory $work -NoNewWindow -PassThru `
        -RedirectStandardInput $inFile -RedirectStandardOutput $evFile -RedirectStandardError $errFile
    $null = $proc.Handle  # cache handle so ExitCode is available later
    $timedOut = $false
    if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
        $timedOut = $true
        try { & taskkill /T /F /PID $proc.Id 2>$null | Out-Null } catch {}
    } else { $proc.WaitForExit() }

    $r = [ordered]@{ lean = $lean; timed_out = $timedOut; seconds = [int]((Get-Date) - $t0).TotalSeconds; thread_id = $null
        message = ''; errors = @(); usage = $null; images = @(); stderr_tail = '' }
    if (Test-Path -LiteralPath $evFile) {
        foreach ($l in [System.IO.File]::ReadAllLines($evFile, [System.Text.Encoding]::UTF8)) {
            if (-not $l.Trim().StartsWith('{')) { continue }
            try { $e = $l | ConvertFrom-Json } catch { continue }
            if ($e.type -eq 'thread.started' -and $e.thread_id) { $r.thread_id = $e.thread_id }
            if ($e.type -eq 'turn.completed' -and $e.usage) { $r.usage = $e.usage }
            if ($e.type -eq 'item.completed' -and $e.item -and $e.item.type -eq 'error' -and $e.item.message -notmatch 'deprecated') { $r.errors += $e.item.message }
            if ($e.type -eq 'error') { $r.errors += $(if ($e.message) { [string]$e.message } else { ($e | ConvertTo-Json -Compress -Depth 5) }) }
            elseif ($e.type -eq 'turn.failed') { $r.errors += $(if ($e.error -and $e.error.message) { [string]$e.error.message } else { ($e | ConvertTo-Json -Compress -Depth 5) }) }
        }
    }
    if (Test-Path -LiteralPath $lastFile) { $r.message = ([System.IO.File]::ReadAllText($lastFile, [System.Text.Encoding]::UTF8)).Trim() }
    if (Test-Path -LiteralPath $errFile) { $r.stderr_tail = ((Get-Content -LiteralPath $errFile -Tail 8 -Encoding UTF8) -join "`n") }

    $imgs = @()
    if ($r.thread_id) {
        $dir = Join-Path $codexHome "generated_images\$($r.thread_id)"
        if (Test-Path -LiteralPath $dir) {
            $imgs = @(Get-ChildItem -LiteralPath $dir -File | Where-Object { $_.Extension -match '^\.(png|jpe?g|webp)$' } | Sort-Object LastWriteTime)
        }
    }
    if ($imgs.Count -eq 0) {
        foreach ($m in [regex]::Matches($r.message, '[A-Za-z]:\\[^\r\n"<>|*?]+?\.(png|jpe?g|webp)')) {
            if (Test-Path -LiteralPath $m.Value) { $imgs += Get-Item -LiteralPath $m.Value }
        }
    }
    $r.images = $imgs
    return $r
}

# ---------- kie.ai provider ----------
# Docs: https://docs.kie.ai  (market jobs API: createTask + recordInfo; file upload API for references)
$KieApi = 'https://api.kie.ai'
$KieUpload = 'https://kieai.redpandaai.co'
# -KieModel shorthands -> [text-to-image id, image-to-image id]
$KieModels = @{
    sunburst = @('gpt-image-2-6/sunburst-text-to-image', 'gpt-image-2-6/sunburst-image-to-image')  # GPT Image 2.6, best quality (default)
    flare    = @('gpt-image-2-6/flare-text-to-image', 'gpt-image-2-6/flare-image-to-image')        # GPT Image 2.6, faster
    economy  = @('gpt-image-2-6/economy-text-to-image', 'gpt-image-2-6/economy-image-to-image')    # GPT Image 2.6, 1K only, flat 5 credits
}
$KieAspects = @('1:1', '3:2', '2:3', '4:3', '3:4', '5:4', '4:5', '16:9', '9:16', '2:1', '1:2', '21:9', '9:21', '3:1', '1:3')
$KieEconomyAspects = @('1:1', '16:9', '9:16', '3:2', '2:3', '21:9', '4:3')

function Invoke-Kie([string]$method, [string]$url, [string]$key, $body) {
    $h = @{ Authorization = "Bearer $key" }
    $p = @{ Method = $method; Uri = $url; Headers = $h; TimeoutSec = 120 }
    if ($null -ne $body) {
        $p.ContentType = 'application/json; charset=utf-8'
        $p.Body = [System.Text.Encoding]::UTF8.GetBytes(($body | ConvertTo-Json -Depth 8 -Compress))
    }
    try {
        $resp = Invoke-WebRequest @p -UseBasicParsing
        $ms = $resp.RawContentStream; $ms.Position = 0
        $txt = (New-Object System.IO.StreamReader($ms, [System.Text.Encoding]::UTF8)).ReadToEnd()
    } catch {
        $bodyTxt = $_.ErrorDetails.Message
        if ($bodyTxt) { try { return ($bodyTxt | ConvertFrom-Json) } catch {} }
        $sc = 0; try { $sc = [int]$_.Exception.Response.StatusCode } catch {}
        if ($sc) { return [pscustomobject]@{ code = $sc; success = $false; msg = $_.Exception.Message } }
        throw
    }
    return ($txt | ConvertFrom-Json)
}

function Get-KieCredits([string]$key) {
    try { $r = Invoke-Kie 'GET' "$KieApi/api/v1/chat/credit" $key $null; if ($r.code -eq 200) { return $r.data } } catch {}
    return $null
}

function Send-KieFile([string]$key, [string]$path) {
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $ext = [System.IO.Path]::GetExtension($path).ToLowerInvariant().TrimStart('.')
    $mime = switch ($ext) { 'jpg' { 'image/jpeg' } 'jpeg' { 'image/jpeg' } 'webp' { 'image/webp' } default { 'image/png' } }
    $b64 = "data:$mime;base64," + [Convert]::ToBase64String($bytes)
    $name = 'ref-' + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.' + $ext
    $r = Invoke-Kie 'POST' "$KieUpload/api/file-base64-upload" $key @{ base64Data = $b64; uploadPath = 'chatgpt-images'; fileName = $name }
    if (-not $r.success -and $r.code -ne 200) { throw "upload failed for $([System.IO.Path]::GetFileName($path)): $($r.code) $($r.msg)" }
    $u = $r.data.downloadUrl
    if (-not $u) { $u = $r.data.fileUrl }
    if (-not $u) { throw "upload returned no URL for $([System.IO.Path]::GetFileName($path))" }
    return $u
}

function Get-KieUploadable([string]$path) {
    # base64 upload is meant for files <= 10 MB: re-encode big files as JPEG (max 3000 px)
    $fi = Get-Item -LiteralPath $path
    if ($fi.Length -le 9MB) { return $path }
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile($path)
    try {
        $sc = [math]::Min(1.0, 3000.0 / [math]::Max($img.Width, $img.Height))
        $w = [int]($img.Width * $sc); $h = [int]($img.Height * $sc)
        $bmp = New-Object System.Drawing.Bitmap $w, $h
        $g = [System.Drawing.Graphics]::FromImage($bmp); $g.Clear([System.Drawing.Color]::White)
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImage($img, 0, 0, $w, $h); $g.Dispose()
        $dst = Join-Path $work ('upload-' + [guid]::NewGuid().ToString('N').Substring(0, 6) + '.jpg')
        $enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
        $ep = New-Object System.Drawing.Imaging.EncoderParameters 1
        $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([long]90)
        $bmp.Save($dst, $enc, $ep); $bmp.Dispose()
        return $dst
    } finally { $img.Dispose() }
}

function Invoke-KieRun([string]$key) {
    $res = [ordered]@{ ok = $false; model = $null; resolution = $null; quality = $null; task_ids = @(); images = @(); urls = @()
        credits_used = $null; credits_left = $null; seconds = 0; error = $null }
    $t0 = Get-Date
    try {
        # model
        $short = if ($KieModel) { $KieModel.ToLowerInvariant() } else { 'sunburst' }
        $pair = $KieModels[$short]
        $model = if ($pair) { if ($refPaths.Count -gt 0) { $pair[1] } else { $pair[0] } } else { $KieModel }
        $isEconomy = $model -like '*economy*'
        $res.model = $model

        # aspect ratio
        $ar = 'auto'
        if ($Aspect) {
            $allowed = if ($isEconomy) { $KieEconomyAspects } else { $KieAspects }
            if ($allowed -contains $Aspect.Trim()) { $ar = $Aspect.Trim() }
            elseif ($Aspect -match '^\s*(\d+(?:\.\d+)?)\s*:\s*(\d+(?:\.\d+)?)\s*$') {
                $want = [double]$Matches[1] / [double]$Matches[2]
                $ar = ($allowed | Sort-Object { $q = $_ -split ':'; [math]::Abs([math]::Log(([double]$q[0] / [double]$q[1]) / $want)) } | Select-Object -First 1)
            }
        }

        # resolution: enough pixels for the final -Size, else 1K (≈ ChatGPT's own output)
        $resol = '1K'
        if ($sizeW -gt 0) { $long = [math]::Max($sizeW, $sizeH); if ($long -gt 2300) { $resol = '4K' } elseif ($long -gt 1600) { $resol = '2K' } }
        if ($env:KIE_RESOLUTION) { $resol = $env:KIE_RESOLUTION }
        $qual = if ($KieQuality) { $KieQuality } elseif ($env:KIE_QUALITY) { $env:KIE_QUALITY } else { 'high' }
        if ($qual -match '^(1K|2K|4K)$') { $resol = $qual.ToUpper(); $qual = 'high' }

        $kin = [ordered]@{ prompt = $fullBrief; aspect_ratio = $ar }
        if (-not $isEconomy) { $kin.resolution = $resol; $kin.quality = $qual; $kin.output_format = 'png' }
        else { $kin.output_format = 'png'; $resol = '1K'; $qual = $null }
        if ($Transparent) { $kin.background = 'transparent' }
        $res.resolution = $resol; $res.quality = $qual

        # references -> public URLs (kie.ai temp storage, deleted after 24 h)
        if ($refPaths.Count -gt 0) {
            $urls = @()
            foreach ($p in $refPaths) { $urls += (Send-KieFile $key (Get-KieUploadable $p)) }
            $kin.input_urls = $urls
        }

        $before = Get-KieCredits $key

        # one task per image
        $ids = @()
        for ($i = 0; $i -lt $Count; $i++) {
            $r = Invoke-Kie 'POST' "$KieApi/api/v1/jobs/createTask" $key ([ordered]@{ model = $model; input = $kin })
            if ($r.code -ne 200 -or -not $r.data.taskId) {
                $msg = switch ([int]$r.code) {
                    401 { 'kie.ai: invalid API key (401).' } 402 { 'kie.ai: not enough credits (402). Top up at https://kie.ai.' }
                    429 { 'kie.ai: rate limited (429).' } 422 { "kie.ai: request rejected (422): $($r.msg)" }
                    default { "kie.ai createTask failed ($($r.code)): $($r.msg)" } }
                if ($ids.Count -eq 0) { throw $msg } else { $res.error = $msg; break }
            }
            $ids += $r.data.taskId
        }
        $res.task_ids = $ids

        # poll
        $pending = [System.Collections.Generic.List[string]]::new(); $ids | ForEach-Object { $pending.Add($_) }
        $files = @(); $fails = @(); $spent = 0.0
        $deadline = (Get-Date).AddSeconds([math]::Max(120, $TimeoutSec))
        $delay = 3
        while ($pending.Count -gt 0 -and (Get-Date) -lt $deadline) {
            Start-Sleep -Seconds $delay
            if ($delay -lt 8) { $delay++ }
            foreach ($id in @($pending)) {
                $q = $null
                try { $q = Invoke-Kie 'GET' "$KieApi/api/v1/jobs/recordInfo?taskId=$id" $key $null } catch { continue }
                if ($q.code -ne 200 -or -not $q.data) { continue }
                $d = $q.data
                if ($d.state -eq 'success') {
                    $null = $pending.Remove($id)
                    if ($d.creditsConsumed) { $spent += [double]$d.creditsConsumed }
                    $rj = $d.resultJson
                    if ($rj -is [string]) { try { $rj = $rj | ConvertFrom-Json } catch { $rj = $null } }
                    $urls = @(); if ($rj -and $rj.resultUrls) { $urls = @($rj.resultUrls) }
                    if ($urls.Count -eq 0 -and $d.response -and $d.response.resultUrls) { $urls = @($d.response.resultUrls) }
                    if ($urls.Count -eq 0) { $fails += "task ${id}: success without result URL"; continue }
                    $dst = Join-Path $work ("kie-$($files.Count + 1)" + $(if ($urls[0] -match '\.(jpe?g|webp)(\?|$)') { '.' + $Matches[1] } else { '.png' }))
                    Invoke-WebRequest -Uri $urls[0] -OutFile $dst -TimeoutSec 180 -UseBasicParsing | Out-Null
                    $files += Get-Item -LiteralPath $dst
                    $res.urls += [string]$urls[0]
                } elseif ($d.state -eq 'fail') {
                    $null = $pending.Remove($id)
                    $fails += "task ${id}: $($d.failCode) $($d.failMsg)"
                }
            }
        }
        if ($pending.Count -gt 0) { $fails += "timed out waiting for task(s): $($pending -join ', ')" }

        $res.images = $files
        $after = Get-KieCredits $key
        $res.credits_left = $after
        if ($null -ne $before -and $null -ne $after) { $res.credits_used = [math]::Round([double]$before - [double]$after, 2) }
        elseif ($spent -gt 0) { $res.credits_used = $spent }
        if ($files.Count -gt 0) { $res.ok = $true; if ($fails.Count) { $res.error = ($fails -join ' | ') } }
        else { $res.error = if ($fails.Count) { $fails -join ' | ' } else { 'no result' } }
    } catch {
        $res.error = $_.Exception.Message
    }
    $res.seconds = [int]((Get-Date) - $t0).TotalSeconds
    return $res
}

# ---------- 6. Providers ----------
$stateDir = Join-Path $env:LOCALAPPDATA 'chatgpt-images'
$stateFile = Join-Path $stateDir 'state.json'
function Get-State { if (Test-Path -LiteralPath $stateFile) { try { return (Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {} }; return $null }
function Set-State($obj) { New-Item -ItemType Directory -Force -Path $stateDir | Out-Null; [System.IO.File]::WriteAllText($stateFile, ($obj | ConvertTo-Json -Compress), $utf8) }

function Get-FailClass($r) {
    if ($r.timed_out) { return 'timeout' }
    $main = ($r.message + "`n" + ($r.errors -join "`n"))
    $errLines = (($r.stderr_tail -split "`n") | Where-Object { $_ -match '(?i)\berror\b' -and $_ -notmatch '(?i)mcp|deprecated' }) -join "`n"
    if ($main -match '(?i)ERROR:\s*POLICY') { return 'policy' }
    if (($main + "`n" + $errLines) -match '(?i)ERROR:\s*LIMIT|usage limit|rate.?limit|out of credits|credit limit|quota|too many requests|\b429\b|limit reached|try again (at|in)') { return 'limit' }
    if ($main -match '(?i)content policy|safety system|moderation|violat|not allowed to|can.?t (help|create|generate) (with )?th') { return 'policy' }
    if (($main + "`n" + $errLines) -match '(?i)not logged in|log ?in required|unauthori[sz]ed|\b401\b|authentication (failed|required)|token (expired|invalid)') { return 'auth' }
    return 'other'
}

function Get-ResetTime([string]$txt) {
    # "try again at 3:05 PM" / "try again in 2 hours" / "in 45 minutes"
    if ($txt -match '(?i)try again at\s+(\d{1,2}:\d{2}\s*(?:[AP]M)?)') {
        try { $t = [datetime]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture); if ($t -lt (Get-Date)) { $t = $t.AddDays(1) }; return $t } catch {}
    }
    if ($txt -match '(?i)in\s+(\d+)\s*(minute|min|hour|hr|day)s?') {
        $n = [int]$Matches[1]
        switch -regex ($Matches[2]) { '^min' { return (Get-Date).AddMinutes($n) } '^h' { return (Get-Date).AddHours($n) } '^d' { return (Get-Date).AddDays($n) } }
    }
    return $null
}

function Get-KieKey {
    if ($env:KIE_API_KEY) { return $env:KIE_API_KEY }
    $k = [Environment]::GetEnvironmentVariable('KIE_API_KEY', 'User')   # set after this process started
    if ($k) { return $k }
    return $null
}

$start = Get-Date
$attempts = @()
$images = @()
$usedProvider = $null
$chatgptOutcome = $null   # null = not tried
$run = $null
$warn = @()

# --- ChatGPT (Codex) ---
$tryChatgpt = $Provider -in @('auto', 'chatgpt')
if ($tryChatgpt -and $Provider -eq 'auto') {
    $st = Get-State
    if ($st -and $st.blocked_until_unix) {
        $nowU = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        if ([long]$st.blocked_until_unix -gt $nowU) {
            $tryChatgpt = $false
            $untilLocal = [DateTimeOffset]::FromUnixTimeSeconds([long]$st.blocked_until_unix).LocalDateTime
            $chatgptOutcome = "skipped: usage limit until $($untilLocal.ToString('yyyy-MM-dd HH:mm'))"
        }
    }
}
if ($tryChatgpt -and -not $codex) { $tryChatgpt = $false; $chatgptOutcome = 'unavailable: codex.exe not found' }

if ($tryChatgpt) {
    $run = Invoke-CodexRun (-not $FullConfig) 'a'
    $attempts += $run
    $cls = if ($run.images.Count -gt 0) { 'ok' } else { Get-FailClass $run }
    if ($cls -eq 'other' -and -not $FullConfig) {
        # lean mode found no image tool / failed silently -> retry once with the user's full Codex config
        $run = Invoke-CodexRun $false 'b'
        $attempts += $run
        $cls = if ($run.images.Count -gt 0) { 'ok' } else { Get-FailClass $run }
    }
    if ($cls -eq 'ok') {
        $images = $run.images; $usedProvider = 'chatgpt'; $chatgptOutcome = 'ok'
        $st = Get-State
        if ($st -and $st.blocked_until_unix) { Set-State @{ blocked_until_unix = 0; last_ok = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') } }
    } else {
        $chatgptOutcome = $cls
        if ($cls -eq 'limit') {
            $txt = $run.message + "`n" + ($run.errors -join "`n") + "`n" + $run.stderr_tail
            $reset = Get-ResetTime $txt
            if (-not $reset) { $reset = (Get-Date).AddMinutes($LimitCooldownMin) }
            Set-State @{ blocked_until_unix = ([DateTimeOffset]$reset).ToUnixTimeSeconds(); blocked_until = $reset.ToString('yyyy-MM-dd HH:mm'); reason = (($txt -split "`n") | Where-Object { $_.Trim() } | Select-Object -First 1); set_at = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') }
        }
    }
}

# --- kie.ai fallback ---
$kieResult = $null
$fallbackAllowed = $Provider -eq 'kie' -or ($Provider -eq 'auto' -and $images.Count -eq 0 -and $chatgptOutcome -ne 'policy')
if ($images.Count -eq 0 -and $fallbackAllowed) {
    $kieKey = Get-KieKey
    if (-not $kieKey) {
        $why = if ($Provider -eq 'kie') { 'kie.ai selected but KIE_API_KEY is not set.' } else { "ChatGPT could not generate ($chatgptOutcome) and no kie.ai key is set for the fallback." }
        Fail $why @{ chatgpt = $chatgptOutcome; codex_message = $(if ($run) { $run.message } else { $null }); hint = 'Run scripts\set-kie-key.ps1 in a PowerShell window to store the kie.ai key.'; seconds = [int]((Get-Date) - $start).TotalSeconds }
    }
    $kieResult = Invoke-KieRun $kieKey
    if ($kieResult.images.Count -gt 0) { $images = $kieResult.images; $usedProvider = 'kie' }
}

$secs = [int]((Get-Date) - $start).TotalSeconds
$threadId = if ($run) { $run.thread_id } else { $null }
$lastMsg = if ($run) { $run.message } else { $null }

if ($images.Count -eq 0) {
    $why = if ($chatgptOutcome -eq 'policy') { 'ChatGPT refused the brief on content-policy grounds (no fallback for refusals). Rephrase it.' }
    elseif ($kieResult) { "kie.ai failed: $($kieResult.error)" }
    elseif ($run -and $run.timed_out) { "Timed out after $TimeoutSec s." }
    else { "No image was produced (ChatGPT: $chatgptOutcome)." }
    Fail $why @{ chatgpt = $chatgptOutcome; codex_message = $lastMsg; codex_errors = $(if ($run) { $run.errors } else { @() }); stderr_tail = $(if ($run) { $run.stderr_tail } else { $null }); kie = $kieResult; seconds = $secs; work = $work }
}

# ---------- 7. Save to -Out ----------
Add-Type -AssemblyName System.Drawing
$outFull = [System.IO.Path]::GetFullPath($Out)
$outDir = Split-Path -Parent $outFull
if (-not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
$ext = [System.IO.Path]::GetExtension($outFull).ToLowerInvariant()
$base = [System.IO.Path]::GetFileNameWithoutExtension($outFull)
if (-not $warn) { $warn = @() }
if ($ext -notin @('.png', '.jpg', '.jpeg')) {
    $warn += "Extension '$ext' not supported; saved as .png"
    $ext = '.png'
}
if ($Transparent -and $ext -ne '.png') { $warn += 'Transparent output needs PNG; saved as .png'; $ext = '.png' }

function Get-FreePath([string]$dir, [string]$name, [string]$ext) {
    $p = Join-Path $dir ($name + $ext)
    if ($Force -or -not (Test-Path -LiteralPath $p)) { return $p }
    $v = 2
    while (Test-Path -LiteralPath (Join-Path $dir ("$name-v$v" + $ext))) { $v++ }
    return (Join-Path $dir ("$name-v$v" + $ext))
}

function Save-Image([string]$src, [string]$dst) {
    $img = [System.Drawing.Image]::FromFile($src)
    try {
        $bmp = $null
        if ($sizeW -gt 0) {
            # cover-crop to exact size
            $scale = [math]::Max($sizeW / [double]$img.Width, $sizeH / [double]$img.Height)
            $cw = [int][math]::Round($sizeW / $scale); $ch = [int][math]::Round($sizeH / $scale)
            $cx = [int](($img.Width - $cw) / 2); $cy = [int](($img.Height - $ch) / 2)
            $pf = if ([System.Drawing.Image]::IsAlphaPixelFormat($img.PixelFormat)) { [System.Drawing.Imaging.PixelFormat]::Format32bppArgb } else { [System.Drawing.Imaging.PixelFormat]::Format24bppRgb }
            $bmp = New-Object System.Drawing.Bitmap $sizeW, $sizeH, $pf
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
            $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
            $attr = New-Object System.Drawing.Imaging.ImageAttributes
            $attr.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
            $g.DrawImage($img, (New-Object System.Drawing.Rectangle 0, 0, $sizeW, $sizeH), $cx, $cy, $cw, $ch, [System.Drawing.GraphicsUnit]::Pixel, $attr)
            $g.Dispose()
        }
        $srcImg = if ($bmp) { $bmp } else { $img }
        if ($ext -eq '.png') {
            if ($bmp) { $bmp.Save($dst, [System.Drawing.Imaging.ImageFormat]::Png) }
            else { $img.Dispose(); $img = $null; Copy-Item -LiteralPath $src -Destination $dst -Force }
        } else {
            # JPEG: flatten onto white, quality 92
            $flat = New-Object System.Drawing.Bitmap $srcImg.Width, $srcImg.Height
            $g2 = [System.Drawing.Graphics]::FromImage($flat)
            $g2.Clear([System.Drawing.Color]::White)
            $g2.DrawImage($srcImg, 0, 0, $srcImg.Width, $srcImg.Height)
            $g2.Dispose()
            $enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
            $ep = New-Object System.Drawing.Imaging.EncoderParameters 1
            $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([long]92)
            $flat.Save($dst, $enc, $ep)
            $flat.Dispose()
        }
        if ($bmp) { $bmp.Dispose() }
    } finally { if ($img) { $img.Dispose() } }
}

$files = @()
for ($i = 0; $i -lt $images.Count; $i++) {
    $name = if ($images.Count -gt 1) { "$base-$($i + 1)" } else { $base }
    $dst = Get-FreePath $outDir $name $ext
    Save-Image $images[$i].FullName $dst
    $im = [System.Drawing.Bitmap]::FromFile($dst)
    $alpha = $false
    if ([System.Drawing.Image]::IsAlphaPixelFormat($im.PixelFormat)) {
        # real transparency check: sample a grid of pixels
        $stepX = [math]::Max(1, [int]($im.Width / 40)); $stepY = [math]::Max(1, [int]($im.Height / 40))
        for ($x = 0; $x -lt $im.Width -and -not $alpha; $x += $stepX) {
            for ($y = 0; $y -lt $im.Height; $y += $stepY) { if ($im.GetPixel($x, $y).A -lt 250) { $alpha = $true; break } }
        }
    }
    $srcRef = if ($usedProvider -eq 'kie' -and $kieResult -and $i -lt $kieResult.urls.Count) { $kieResult.urls[$i] } else { $images[$i].FullName }
    $files += [ordered]@{ path = $dst; width = $im.Width; height = $im.Height; bytes = (Get-Item -LiteralPath $dst).Length; has_alpha = $alpha; source = $srcRef }
    $im.Dispose()
    if ($SavePrompt) {
        [System.IO.File]::WriteAllText(([System.IO.Path]::ChangeExtension($dst, '.prompt.txt')), $fullBrief, $utf8)
    }
}
if ($Count -gt 1 -and $images.Count -lt $Count) { $warn += "Asked for $Count images, got $($images.Count)." }

if (-not $KeepWork) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }

Write-Result ([ordered]@{
        ok            = $true
        files         = $files
        seconds       = $secs
        provider      = $usedProvider
        chatgpt       = $chatgptOutcome
        thread_id     = $threadId
        aspect        = $Aspect
        mode          = $(if ($run) { if ($run.lean) { 'lean' } else { 'full-config' } } else { $null })
        attempts      = $attempts.Count
        codex_tokens  = $(if ($run -and $run.usage) { $run.usage.input_tokens + $run.usage.output_tokens } else { $null })
        kie           = $(if ($kieResult) { [ordered]@{ model = $kieResult.model; resolution = $kieResult.resolution; quality = $kieResult.quality; credits_used = $kieResult.credits_used; credits_left = $kieResult.credits_left; usd_approx = $(if ($null -ne $kieResult.credits_used) { [math]::Round([double]$kieResult.credits_used * 0.005, 3) } else { $null }); task_ids = $kieResult.task_ids; note = $kieResult.error } } else { $null })
        codex_message = $lastMsg
        warnings      = $warn
        work          = $(if ($KeepWork) { $work } else { $null })
    }) 0
