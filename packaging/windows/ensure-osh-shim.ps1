# Copies osh-shim.exe into the repo root for staging when not already on disk.
# CI and local builds: set OSH_SHIM_STUB or run this after downloading ibex's osh-shim artifact.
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

$staging = Join-Path $env:RUNNER_TEMP 'osh-shim'
New-Item -ItemType Directory -Force -Path $staging | Out-Null
$artifact = Join-Path $staging 'osh-shim-windows-amd64.exe'
if (-not (Test-Path $artifact)) {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        throw 'osh-shim.exe not found locally and gh CLI unavailable to download from ibex-install-builder releases.'
    }
    gh release download --repo dev-centr/ibex-install-builder --pattern 'osh-shim-windows-amd64.exe' --dir $staging --clobber
}
Copy-Item -LiteralPath $artifact -Destination $Destination -Force
Write-Host "Downloaded osh-shim to $Destination"