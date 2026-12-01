<#
.SYNOPSIS
  Installs Coverglass, a Spicetify theme for Spotify: your album art behind Windows 11 style frosted glass.

.DESCRIPTION
  1. Finds the Spotify desktop app (the spotify.com installer; the Microsoft Store build can't be themed).
  2. Finds a recent Spicetify, or downloads the latest release per-user to %LOCALAPPDATA%\spicetify (no admin).
  3. Copies the theme into Spicetify's Themes folder, selects it, and applies it (Spotify restarts).

  Re-run it any time, e.g. after Spotify updates itself and the theme disappears.

.PARAMETER Spicetify
  Path to a spicetify.exe to use instead of auto-detecting / downloading one.

.PARAMETER NoRestart
  Apply without restarting Spotify.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1
#>
[CmdletBinding()]
param(
  [string]$Spicetify,
  [switch]$NoRestart
)

$ErrorActionPreference = 'Stop'
$ThemeName = 'Coverglass'
$MinSpicetify = [version]'2.36.0'   # older releases can't patch Spotify 1.2.x/1.3.x
$ThemeSource = Join-Path $PSScriptRoot "theme\$ThemeName"

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Fail($msg) { Write-Host "error: $msg" -ForegroundColor Red; exit 1 }

if (-not (Test-Path (Join-Path $ThemeSource 'user.css'))) { Fail "theme files not found in $ThemeSource" }

# ---------------------------------------------------------------- Spotify
Write-Step 'Locating Spotify'
$spotifyExe = Join-Path $env:APPDATA 'Spotify\Spotify.exe'
if (-not (Test-Path $spotifyExe)) {
  if (Get-AppxPackage -Name '*SpotifyMusic*' -ErrorAction SilentlyContinue) {
    Fail 'Spotify is installed from the Microsoft Store, which Spicetify cannot modify. Uninstall it and install the desktop app from https://www.spotify.com/download/windows/ instead.'
  }
  Fail "Spotify desktop app not found at $spotifyExe. Install it from https://www.spotify.com/download/windows/ and run it once."
}
$spotifyVersion = (Get-Item $spotifyExe).VersionInfo.ProductVersion
Write-Host "    $spotifyExe ($spotifyVersion)"

# ---------------------------------------------------------------- Spicetify
function Get-SpicetifyVersion($exe) {
  try { [version](((& $exe -v) | Select-Object -Last 1).Trim()) } catch { $null }
}

function Install-Spicetify {
  $dest = Join-Path $env:LOCALAPPDATA 'spicetify'
  Write-Step "Downloading the latest Spicetify to $dest"
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $release = Invoke-RestMethod 'https://api.github.com/repos/spicetify/cli/releases/latest' -Headers @{ 'User-Agent' = 'coverglass-installer' }
  $arch = switch ($env:PROCESSOR_ARCHITECTURE) { 'ARM64' { 'arm64' } 'x86' { 'x32' } default { 'x64' } }
  $asset = $release.assets | Where-Object { $_.name -like "spicetify-*-windows-$arch.zip" } | Select-Object -First 1
  if (-not $asset) { Fail "no Windows $arch build in Spicetify $($release.tag_name)" }

  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("spicetify-" + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tmp | Out-Null
  try {
    $zip = Join-Path $tmp $asset.name
    Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Expand-Archive $zip -DestinationPath $dest -Force
  } finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
  }
  Write-Host "    installed Spicetify $($release.tag_name)"
  return (Join-Path $dest 'spicetify.exe')
}

Write-Step 'Locating Spicetify'
if ($Spicetify) {
  if (-not (Test-Path $Spicetify)) { Fail "spicetify not found at $Spicetify" }
} else {
  # Prefer the per-user install; a package-manager copy on PATH may be stale.
  $candidates = @((Join-Path $env:LOCALAPPDATA 'spicetify\spicetify.exe'))
  $onPath = Get-Command spicetify -ErrorAction SilentlyContinue
  if ($onPath) { $candidates += $onPath.Source }
  foreach ($c in $candidates) {
    if ((Test-Path $c) -and ((Get-SpicetifyVersion $c) -ge $MinSpicetify)) { $Spicetify = $c; break }
  }
  if (-not $Spicetify) {
    if ($onPath) { Write-Host "    $($onPath.Source) is too old (need $MinSpicetify+)" -ForegroundColor Yellow }
    $Spicetify = Install-Spicetify
  }
}
$sv = Get-SpicetifyVersion $Spicetify
if ($sv -lt $MinSpicetify) { Fail "Spicetify $sv is too old (need $MinSpicetify+): $Spicetify" }
Write-Host "    $Spicetify ($sv)"

function Invoke-Spicetify {
  # PowerShell 5.1 turns native stderr into terminating errors under 'Stop'; spicetify logs to stderr.
  $ErrorActionPreference = 'Continue'
  & $Spicetify @args 2>&1 |
    ForEach-Object { ("$_" -replace '\x1b\[[0-9;]*m', '') } |
    Where-Object { $_.Trim() -and $_ -ne 'System.Management.Automation.RemoteException' -and $_ -notmatch '^\s*[-\\|/] ' -and $_ -notmatch 'Run "spicetify apply"' } |
    ForEach-Object { Write-Host "    $_" }
  if ($LASTEXITCODE -ne 0) { Fail "spicetify $($args -join ' ') failed (exit $LASTEXITCODE)" }
}

# ---------------------------------------------------------------- Theme files
& $Spicetify -c | Out-Null                       # creates the config if missing
$configPath = ((& $Spicetify -c) | Select-Object -Last 1).Trim()
$userData = Split-Path $configPath -Parent
$themeDest = Join-Path $userData "Themes\$ThemeName"

Write-Step "Copying theme to $themeDest"
New-Item -ItemType Directory -Force -Path $themeDest | Out-Null
Copy-Item (Join-Path $ThemeSource '*') $themeDest -Recurse -Force

# ---------------------------------------------------------------- Configure
Write-Step 'Configuring Spicetify'
# sidebar_config is incompatible with Spotify's global nav bar and pops up a warning.
Invoke-Spicetify config current_theme $ThemeName color_scheme Dark `
  inject_css 1 replace_colors 1 inject_theme_js 1 overwrite_assets 0 sidebar_config 0

# ---------------------------------------------------------------- Backup + apply
$backupVersion = ''
$m = Select-String -Path $configPath -Pattern '^\s*version\s*=\s*(\S*)' | Select-Object -Last 1
if ($m) { $backupVersion = $m.Matches[0].Groups[1].Value }

$restart = @(); if ($NoRestart) { $restart = @('-n') }
if (-not $backupVersion -or -not $backupVersion.StartsWith($spotifyVersion)) {
  if ($backupVersion) { Write-Host "    Spotify changed ($backupVersion -> $spotifyVersion); taking a fresh backup" }
  Write-Step 'Backing up Spotify and applying theme'
  Invoke-Spicetify backup apply @restart
} else {
  Write-Step 'Applying theme'
  Invoke-Spicetify apply @restart
}

Write-Host ''
Write-Host "Coverglass installed. Tweak $themeDest\user.css (variables at the top), then run:" -ForegroundColor Green
Write-Host "    & '$Spicetify' apply"
