#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RepositoryRoot,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string]$Version,

    [Parameter(Mandatory = $true)]
    [string]$LauncherPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $RepositoryRoot).Path
$launcher = (Resolve-Path -LiteralPath $LauncherPath).Path
if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) {
    throw "No se encontró el lanzador: $LauncherPath"
}

$requiredItems = @('Gonix.ps1', 'README.md', 'LICENSE', 'lib', 'locales', 'profiles', 'tweaks')
foreach ($item in $requiredItems) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $item))) {
        throw "Falta un archivo requerido para el paquete WinGet: $item"
    }
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$staging = Join-Path ([System.IO.Path]::GetTempPath()) ("Gonix-WinGet-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $staging -Force | Out-Null

try {
    foreach ($item in $requiredItems) {
        Copy-Item -LiteralPath (Join-Path $root $item) -Destination $staging -Recurse -Force
    }
    Copy-Item -LiteralPath $launcher -Destination $staging -Force
    Set-Content -LiteralPath (Join-Path $staging 'VERSION') -Value $Version -Encoding ASCII

    $zipPath = Join-Path $OutputDirectory 'gonix-winget.zip'
    $manifestPath = Join-Path $OutputDirectory 'Gonix.Gonix.yaml'
    foreach ($outputPath in @($zipPath, $manifestPath)) {
        if (Test-Path -LiteralPath $outputPath) {
            Remove-Item -LiteralPath $outputPath -Force
        }
    }
    Compress-Archive -Path (Join-Path $staging '*') -DestinationPath $zipPath -CompressionLevel Optimal
    $hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $installerUrl = "https://github.com/ggonn-arg/gonix/releases/download/v$Version/gonix-winget.zip"
    $manifest = @'
# yaml-language-server: $schema=https://aka.ms/winget-manifest.singleton.1.12.0.schema.json
PackageIdentifier: Gonix.Gonix
PackageVersion: __VERSION__
PackageLocale: en-US
Publisher: Gonix (ggonn-arg)
PublisherUrl: https://github.com/ggonn-arg
PackageName: Gonix
PackageUrl: https://github.com/ggonn-arg/gonix
License: MIT
LicenseUrl: https://github.com/ggonn-arg/gonix/blob/main/LICENSE
ShortDescription: Windows privacy and performance settings manager.
Tags:
  - PowerShell
  - Windows
  - Privacy
  - Utility
Installers:
  - Architecture: neutral
    InstallerType: zip
    NestedInstallerType: portable
    NestedInstallerFiles:
      - RelativeFilePath: GonixLauncher.exe
        PortableCommandAlias: gonix
    InstallerUrl: __INSTALLER_URL__
    InstallerSha256: __INSTALLER_SHA256__
    UpgradeBehavior: install
ManifestType: singleton
ManifestVersion: 1.12.0
'@
    $manifest = $manifest.Replace('__VERSION__', $Version)
    $manifest = $manifest.Replace('__INSTALLER_URL__', $installerUrl)
    $manifest = $manifest.Replace('__INSTALLER_SHA256__', $hash)
    Set-Content -LiteralPath $manifestPath -Value $manifest -Encoding ASCII

    [pscustomobject]@{
        ArchivePath = $zipPath
        ManifestPath = $manifestPath
        Sha256 = $hash
    }
}
finally {
    Remove-Item -LiteralPath $staging -Recurse -Force
}
