# Builds release binaries, stages a portable tree, compiles the Inno Setup installer.
# Usage: packaging/windows/build-installer.ps1 [-Version 0.1.1] [-SkipBuild] [-OutputDirectory dist]
[CmdletBinding()]
param(
    [string]$Version = '',
    [ValidateSet('x64')][string]$Arch = 'x64',
    [switch]$SkipBuild,
    [string]$OutputDirectory = 'dist'
)

$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Push-Location $root
try {
    if (-not $Version) {
        $Version = (Get-Content VERSION -Raw).Trim()
    }

    $portableArgs = @{
        OutputDirectory = $OutputDirectory
        Build           = 'release'
    }
    if ($SkipBuild) { $portableArgs['SkipBuild'] = $true }
  ./packaging/windows/package-portable.ps1 @portableArgs
    if ($LASTEXITCODE -ne 0) { throw 'package-portable.ps1 failed.' }

    $stage = Join-Path $OutputDirectory "themed-svg-studio-$Version-windows-x64"
    if (-not (Test-Path (Join-Path $stage 'themed-svg-studio.exe'))) {
        throw "Staged GUI binary missing under $stage"
    }
    if (-not (Test-Path (Join-Path $stage 'osh-shim.exe'))) {
        throw @(
            'osh-shim.exe not staged (required for CLI shim registration).',
            'Set OSH_SHIM_STUB or place osh-shim.exe next to ibex-install-builder,',
            'or download osh-shim-windows-amd64.exe from dev-centr/ibex-install-builder releases.'
        ) -join ' '
    }

    $iscc = @(
        (Get-Command iscc.exe -ErrorAction SilentlyContinue).Source
        foreach ($v in 7, 6) {
            "${env:ProgramFiles(x86)}\Inno Setup $v\ISCC.exe"
            "$env:ProgramFiles\Inno Setup $v\ISCC.exe"
            "$env:LOCALAPPDATA\Programs\Inno Setup $v\ISCC.exe"
        }
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
    if (-not $iscc) {
        throw 'Inno Setup (ISCC.exe) not found. Install: winget install JRSoftware.InnoSetup'
    }

    $outDir = Join-Path $root $OutputDirectory
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    $stageFull = (Resolve-Path $stage).Path
    $outFull = (Resolve-Path $outDir).Path

    & $iscc "/DAppVersion=$Version" "/DArch=$Arch" "/DSourceDir=$stageFull" "/DOutputDir=$outFull" `
        (Join-Path $PSScriptRoot 'themed-svg-studio.iss')
    if ($LASTEXITCODE -ne 0) { throw 'ISCC failed.' }

    $setup = Join-Path $outDir "themed-svg-studio-$Version-windows-$Arch-setup.exe"
    if (-not (Test-Path $setup)) { throw "Installer not found: $setup" }
    $hash = (Get-FileHash $setup -Algorithm SHA256).Hash.ToLowerInvariant()
    [System.IO.File]::WriteAllText(
        "$setup.sha256",
        "$hash  $(Split-Path $setup -Leaf)`n",
        [System.Text.UTF8Encoding]::new($false)
    )
    Write-Host "Created installer: $setup"
    Get-Item $setup, "$setup.sha256"
}
finally {
    Pop-Location
}