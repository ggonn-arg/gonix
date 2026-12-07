#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ArchivePath,
    [Parameter(Mandatory)][string]$Version
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archivePath = (Resolve-Path -LiteralPath $ArchivePath).ProviderPath
$archive = [IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    $components = @(foreach ($entry in $archive.Entries | Sort-Object FullName) {
        if (-not $entry.Name) { continue }
        $stream = $entry.Open()
        try { $digest = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash.ToLowerInvariant() }
        finally { $stream.Dispose() }
        [ordered]@{
            type = 'file'
            name = $entry.FullName.Replace('\', '/')
            hashes = @(@{ alg = 'SHA-256'; content = $digest })
        }
    })
}
finally { $archive.Dispose() }

$bom = [ordered]@{
    bomFormat = 'CycloneDX'
    specVersion = '1.6'
    serialNumber = 'urn:uuid:' + [guid]::NewGuid().ToString()
    version = 1
    metadata = @{
        component = @{
            type = 'application'
            name = [IO.Path]::GetFileName($archivePath)
            version = $Version
            hashes = @(@{ alg = 'SHA-256'; content = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant() })
        }
    }
    components = $components
}
$json = $bom | ConvertTo-Json -Depth 8
[IO.File]::WriteAllText("$archivePath.cdx.json", "$json`n", [Text.UTF8Encoding]::new($false))
