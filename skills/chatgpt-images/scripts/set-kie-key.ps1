<#
.SYNOPSIS
  Save the kie.ai API key for the chatgpt-images skill (fallback provider), without showing it on screen.

.DESCRIPTION
  Run this yourself in a PowerShell window:
      powershell -ExecutionPolicy Bypass -File "<skill folder>\scripts\set-kie-key.ps1"
  Paste the key when asked (input is hidden). The key is checked against kie.ai and stored as the
  user environment variable KIE_API_KEY (HKCU\Environment), readable only by your Windows account.
  To remove it later:  & "...\set-kie-key.ps1" -Remove
#>
[CmdletBinding()]
param([switch]$Remove)

if ($Remove) {
    [Environment]::SetEnvironmentVariable('KIE_API_KEY', $null, 'User')
    Remove-Item Env:KIE_API_KEY -ErrorAction SilentlyContinue
    Write-Host 'KIE_API_KEY removed.'
    return
}

$sec = Read-Host -AsSecureString 'Paste your kie.ai API key (https://kie.ai/api-key) and press Enter'
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
try { $key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr).Trim() }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
if (-not $key) { Write-Host 'No key entered. Nothing saved.'; return }

# Validate: ask kie.ai for the remaining credits.
try {
    $r = Invoke-RestMethod -Method Get -Uri 'https://api.kie.ai/api/v1/chat/credit' -Headers @{ Authorization = "Bearer $key" } -TimeoutSec 30
    if ($r.code -ne 200) { Write-Host "kie.ai rejected the key (code $($r.code): $($r.msg)). Nothing saved."; return }
    $credits = $r.data
} catch {
    Write-Host "Could not verify the key: $($_.Exception.Message)"
    $ans = Read-Host 'Save it anyway? (y/N)'
    if ($ans -notmatch '^(y|yes|d|da)$') { Write-Host 'Nothing saved.'; return }
    $credits = '?'
}

[Environment]::SetEnvironmentVariable('KIE_API_KEY', $key, 'User')
$env:KIE_API_KEY = $key
$masked = if ($key.Length -gt 8) { $key.Substring(0, 4) + '…' + $key.Substring($key.Length - 4) } else { '****' }
Write-Host "Saved KIE_API_KEY ($masked). Remaining kie.ai credits: $credits"
Write-Host 'The chatgpt-images skill will now fall back to kie.ai when ChatGPT hits its usage limit.'
