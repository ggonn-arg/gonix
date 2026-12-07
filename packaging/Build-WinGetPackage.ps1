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
    $versionManifestPath = Join-Path $OutputDirectory 'Gonix.Gonix.yaml'
    $installerManifestPath = Join-Path $OutputDirectory 'Gonix.Gonix.installer.yaml'
    $localeManifestPath = Join-Path $OutputDirectory 'Gonix.Gonix.locale.en-US.yaml'
    foreach ($outputPath in @($zipPath, $versionManifestPath, $installerManifestPath, $localeManifestPath)) {
        if (Test-Path -LiteralPath $outputPath) {
            Remove-Item -LiteralPath $outputPath -Force
        }
    }
    Compress-Archive -Path (Join-Path $staging '*') -DestinationPath $zipPath -CompressionLevel Optimal
    $hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $installerUrl = "https://github.com/ggonn-arg/gonix/releases/download/v$Version/gonix-winget.zip"
    $versionManifest = @'
# yaml-language-server: $schema=https://aka.ms/winget-manifest.version.1.28.0.schema.json
PackageIdentifier: Gonix.Gonix
PackageVersion: __VERSION__
DefaultLocale: en-US
ManifestType: version
ManifestVersion: 1.28.0
'@
    $installerManifest = @'
# yaml-language-server: $schema=https://aka.ms/winget-manifest.installer.1.28.0.schema.json
PackageIdentifier: Gonix.Gonix
PackageVersion: __VERSION__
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
ManifestType: installer
ManifestVersion: 1.28.0
'@
    $localeManifest = @'
# yaml-language-server: $schema=https://aka.ms/winget-manifest.defaultLocale.1.28.0.schema.json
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
  - powershell
  - windows
  - privacy
  - utility
ManifestType: defaultLocale
ManifestVersion: 1.28.0
'@
    $versionManifest = $versionManifest.Replace('__VERSION__', $Version)
    $installerManifest = $installerManifest.Replace('__VERSION__', $Version)
    $installerManifest = $installerManifest.Replace('__INSTALLER_URL__', $installerUrl)
    $installerManifest = $installerManifest.Replace('__INSTALLER_SHA256__', $hash)
    $localeManifest = $localeManifest.Replace('__VERSION__', $Version)
    Set-Content -LiteralPath $versionManifestPath -Value $versionManifest -Encoding ASCII
    Set-Content -LiteralPath $installerManifestPath -Value $installerManifest -Encoding ASCII
    Set-Content -LiteralPath $localeManifestPath -Value $localeManifest -Encoding ASCII

    [pscustomobject]@{
        ArchivePath = $zipPath
        VersionManifestPath = $versionManifestPath
        InstallerManifestPath = $installerManifestPath
        LocaleManifestPath = $localeManifestPath
        Sha256 = $hash
    }
}
finally {
    Remove-Item -LiteralPath $staging -Recurse -Force
}
