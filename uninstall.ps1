<#
.SYNOPSIS
  Removes the Coverglass theme and restores vanilla Spotify. Spicetify itself is left installed.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
#>
[CmdletBinding()]
param([string]$Spicetify)

$ErrorActionPreference = 'Stop'

if (-not $Spicetify) {
  $local = Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'
  if (Test-Path $local) { $Spicetify = $local }
  elseif (Get-Command spicetify -ErrorAction SilentlyContinue) { $Spicetify = (Get-Command spicetify).Source }
  else { Write-Host 'Spicetify not found; nothing to undo.'; exit 0 }
}

$configPath = ((& $Spicetify -c) | Select-Object -Last 1).Trim()
$themeDir = Join-Path (Split-Path $configPath -Parent) 'Themes\Coverglass'

$ErrorActionPreference = 'Continue'   # spicetify logs to stderr; don't let PS 5.1 treat that as fatal

Write-Host '==> Restoring vanilla Spotify' -ForegroundColor Cyan
& $Spicetify restore 2>&1 |
  ForEach-Object { ("$_" -replace '\x1b\[[0-9;]*m', '') } |
  Where-Object { $_.Trim() -and $_ -ne 'System.Management.Automation.RemoteException' -and $_ -notmatch '^\s*[-\\|/] ' } |
  ForEach-Object { Write-Host "    $_" }

# Clear the theme selection so a later "spicetify apply" doesn't look for it.
& $Spicetify config current_theme '' inject_theme_js 0 2>&1 | Out-Null

if (Test-Path $themeDir) {
  Remove-Item $themeDir -Recurse -Force
  Write-Host "==> Removed $themeDir" -ForegroundColor Cyan
}
Write-Host 'Done.' -ForegroundColor Green
