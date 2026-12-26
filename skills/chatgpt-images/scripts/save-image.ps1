<#
.SYNOPSIS
  Copy a generated image into a project, optionally cropped/resized to exact pixels and converted to JPG.
  Works in Windows PowerShell 5.1 and PowerShell 7. Prints one JSON line.
.EXAMPLE
  save-image.ps1 -In C:\Users\me\.codex\generated_images\...\img.png -Out C:\site\img\hero.jpg -Size 1920x1080
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$In,
    [Parameter(Mandatory = $true)][string]$Out,   # .png, .jpg or .jpeg
    [string]$Size,                                # WxH: cover-crop + resize
    [ValidateRange(1, 100)][int]$Quality = 92,    # JPG quality
    [switch]$Force                                # overwrite; default writes name-v2, name-v3...
)
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}
$src = $null; $bmp = $null
try {
    if (-not (Test-Path -LiteralPath $In -PathType Leaf)) { throw "Image not found: $In" }
    $inFull = (Resolve-Path -LiteralPath $In).ProviderPath
    $outFull = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
    $ext = [System.IO.Path]::GetExtension($outFull).ToLowerInvariant()
    if ($ext -notin @('.png', '.jpg', '.jpeg')) { throw "-Out must end in .png, .jpg or .jpeg" }
    $w = 0; $h = 0
    if ($Size) {
        if ($Size -notmatch '^\s*(\d{1,5})\s*[xX]\s*(\d{1,5})\s*$') { throw '-Size must look like 1200x628' }
        $w = [int]$Matches[1]; $h = [int]$Matches[2]
        if ($w -lt 1 -or $h -lt 1) { throw '-Size must be larger than 0' }
    }
    $dir = Split-Path -Parent $outFull
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $base = [System.IO.Path]::GetFileNameWithoutExtension($outFull)
    $dst = $outFull; $v = 2
    while (-not $Force -and (Test-Path -LiteralPath $dst)) { $dst = Join-Path $dir "$base-v$v$ext"; $v++ }
    if ($dst -eq $inFull) { throw '-In and -Out are the same file' }

    Add-Type -AssemblyName System.Drawing
    $src = [System.Drawing.Image]::FromFile($inFull)
    if ($w -eq 0) { $w = $src.Width; $h = $src.Height }
    $scale = [math]::Max($w / [double]$src.Width, $h / [double]$src.Height)
    $cw = [int][math]::Round($w / $scale); $ch = [int][math]::Round($h / $scale)
    $cx = [int][math]::Floor(($src.Width - $cw) / 2); $cy = [int][math]::Floor(($src.Height - $ch) / 2)

    $jpg = $ext -ne '.png'
    $pf = if ($jpg) { [System.Drawing.Imaging.PixelFormat]::Format24bppRgb } else { [System.Drawing.Imaging.PixelFormat]::Format32bppArgb }
    $bmp = New-Object System.Drawing.Bitmap $w, $h, $pf
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    if ($jpg) { $g.Clear([System.Drawing.Color]::White) }
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $attr = New-Object System.Drawing.Imaging.ImageAttributes
    $attr.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
    $rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
    $g.DrawImage($src, $rect, $cx, $cy, $cw, $ch, [System.Drawing.GraphicsUnit]::Pixel, $attr)
    $g.Dispose()

    $alpha = $false
    if (-not $jpg) {
        $sx = [math]::Max(1, [int]($w / 40)); $sy = [math]::Max(1, [int]($h / 40))
        for ($x = 0; $x -lt $w -and -not $alpha; $x += $sx) {
            for ($y = 0; $y -lt $h; $y += $sy) { if ($bmp.GetPixel($x, $y).A -lt 250) { $alpha = $true; break } }
        }
        $bmp.Save($dst, [System.Drawing.Imaging.ImageFormat]::Png)
    } else {
        $enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
        $ep = New-Object System.Drawing.Imaging.EncoderParameters 1
        $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([long]$Quality)
        $bmp.Save($dst, $enc, $ep)
    }
    $o = [ordered]@{ ok = $true; path = $dst; width = $w; height = $h; bytes = (Get-Item -LiteralPath $dst).Length; has_alpha = $alpha; source = $inFull }
    $code = 0
} catch {
    $o = [ordered]@{ ok = $false; error = $_.Exception.Message }
    $code = 1
} finally {
    if ($bmp) { $bmp.Dispose() }
    if ($src) { $src.Dispose() }
}
$o | ConvertTo-Json -Compress
exit $code
