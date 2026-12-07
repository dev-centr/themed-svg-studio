# Copies osh-shim.exe into the repo root for staging when not already on disk.
# Prefers local paths, then downloads the binary from dev-centr/ibex-install-builder
# (it is not published as a GitHub Release asset).
[CmdletBinding()]
param(
    [string]$Destination = ''
)

$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
if (-not $Destination) {
    $Destination = Join-Path $root 'osh-shim.exe'
}

$candidates = @(
    $env:OSH_SHIM_STUB
    (Join-Path $root 'osh-shim.exe')
    (Join-Path $root 'ibex-install-builder\osh-shim.exe')
    (Join-Path (Split-Path $root -Parent) 'ibex-install-builder\osh-shim.exe')
    (Join-Path $env:LOCALAPPDATA 'Rundock\engine\osh-shim.exe')
)

$found = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if ($found) {
    $destPath = $Destination
    if (Test-Path -LiteralPath $destPath) {
        $destPath = (Resolve-Path -LiteralPath $destPath).Path
    }
    $srcPath = (Resolve-Path -LiteralPath $found).Path
    if ($srcPath -ne $destPath) {
        Copy-Item -LiteralPath $found -Destination $Destination -Force
    }
    Write-Host "osh-shim ready: $Destination"
    exit 0
}

$destDir = Split-Path -Parent $Destination
if ($destDir) {
    New-Item -ItemType Directory -Force -Path $destDir | Out-Null
}

$urls = @(
    'https://raw.githubusercontent.com/dev-centr/ibex-install-builder/main/osh-shim.exe'
    'https://raw.githubusercontent.com/dev-centr/ibex-install-builder/master/osh-shim.exe'
)

$downloaded = $false
foreach ($url in $urls) {
    try {
        Write-Host "Downloading osh-shim from $url"
        Invoke-WebRequest -Uri $url -OutFile $Destination -UseBasicParsing
        if ((Test-Path -LiteralPath $Destination) -and ((Get-Item -LiteralPath $Destination).Length -gt 0)) {
            $downloaded = $true
            break
        }
    } catch {
        Write-Warning "Download failed from $url : $($_.Exception.Message)"
    }
}

if (-not $downloaded) {
    throw @(
        'osh-shim.exe not found locally and download from ibex-install-builder failed.',
        'Set OSH_SHIM_STUB, place osh-shim.exe beside this repo, or check out',
        'dev-centr/ibex-install-builder next to themed-svg-studio.'
    ) -join ' '
}

Write-Host "Downloaded osh-shim to $Destination"
