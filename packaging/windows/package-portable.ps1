[CmdletBinding()]
param(
    [ValidateSet("debug", "release")]
    [string]$Build = "release",
    [string]$OutputDirectory = "dist",
    [string]$StubExe = "",
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"
$root = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $root
try {
    $version = (Get-Content VERSION -Raw).Trim()
    if (-not $SkipBuild) {
        dub build -c cli --build=$Build
        if ($LASTEXITCODE -ne 0) { throw "CLI build failed." }
        dub build -c gui --build=$Build
        if ($LASTEXITCODE -ne 0) { throw "GUI build failed." }
    }
    foreach ($bin in @('themed-svg-studio-cli.exe', 'themed-svg-studio.exe')) {
        if (-not (Test-Path -LiteralPath (Join-Path $root $bin))) {
            throw "Missing $bin — run without -SkipBuild or build first."
        }
    }

    $stage = Join-Path $OutputDirectory "themed-svg-studio-$version-windows-x64"
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
    New-Item $stage -ItemType Directory -Force | Out-Null
    Copy-Item themed-svg-studio.exe,themed-svg-studio-cli.exe,README.adoc,CHANGELOG.adoc,LICENSE,VERSION $stage

    # Bundle OpenShellOrg CLI Shims (SH-n) registration helpers so users can expose the CLI without bloating PATH.
    $regSrc = Join-Path $PSScriptRoot "register-osh-shim.ps1"
    if (Test-Path -LiteralPath $regSrc) {
        Copy-Item -LiteralPath $regSrc -Destination (Join-Path $stage "register-osh-shim.ps1") -Force
    }
    $stubCandidates = @(
        $StubExe,
        $env:OSH_SHIM_STUB,
        (Join-Path (Split-Path $root -Parent) "ibex-install-builder\osh-shim.exe"),
        (Join-Path $env:LOCALAPPDATA "Rundock\engine\osh-shim.exe")
    )
    $stubFound = $stubCandidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
    if ($stubFound) {
        Copy-Item -LiteralPath $stubFound -Destination (Join-Path $stage "osh-shim.exe") -Force
    }

    $installShim = @(
        '# Register themed-svg-studio-cli via OpenShellOrg CLI Shims (SH-n)',
        '$ErrorActionPreference = "Stop"',
        "& (Join-Path `$PSScriptRoot 'register-osh-shim.ps1') -Action Register -Command 'themed-svg-studio-cli' -TargetExe (Join-Path `$PSScriptRoot 'themed-svg-studio-cli.exe') -StubExe (Join-Path `$PSScriptRoot 'osh-shim.exe') -Owner 'themed-svg-studio' -Package 'org.devcentr.themed-svg-studio' -PackageVersion '$version' -Scope User"
    ) -join "`n"
    [System.IO.File]::WriteAllText((Join-Path $stage "install-shim.ps1"), $installShim + "`n", [System.Text.UTF8Encoding]::new($false))

    $uninstallShim = @(
        '# Unregister themed-svg-studio-cli via OpenShellOrg CLI Shims (SH-n)',
        '$ErrorActionPreference = "Stop"',
        "& (Join-Path `$PSScriptRoot 'register-osh-shim.ps1') -Action Unregister -Command 'themed-svg-studio-cli' -Owner 'themed-svg-studio' -Scope User"
    ) -join "`n"
    [System.IO.File]::WriteAllText((Join-Path $stage "uninstall-shim.ps1"), $uninstallShim + "`n", [System.Text.UTF8Encoding]::new($false))

    $zip = "$stage.zip"
    Remove-Item $zip -Force -ErrorAction SilentlyContinue
    Compress-Archive -Path "$stage\*" -DestinationPath $zip
    $hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLowerInvariant()
    [System.IO.File]::WriteAllText(
        "$zip.sha256",
        "$hash  $(Split-Path $zip -Leaf)`n",
        [System.Text.UTF8Encoding]::new($false)
    )
    Write-Host "Created portable archive: $zip"
    Write-Host "Run .\install-shim.ps1 after extracting to register themed-svg-studio-cli in %USERPROFILE%\.local\bin (no per-app PATH edit)."
    Write-Warning "This is not a signed installer."
}
finally {
    Pop-Location
}
