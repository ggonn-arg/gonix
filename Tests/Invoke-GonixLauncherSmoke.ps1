#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$PackagePath,
    [Parameter(Mandatory)]
    [string]$ExpectedReleaseTag,
    [switch]$RequireDefender
)

$ErrorActionPreference = 'Stop'
$sourcePackage = (Resolve-Path -LiteralPath $PackagePath).ProviderPath
$launcher = Join-Path (Split-Path -Parent $PSScriptRoot) 'Lanzador.ps1'
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
$testRoot = Join-Path $tempRoot ('gonix-launcher-smoke-' + [guid]::NewGuid().ToString('N'))
$payload = Join-Path $testRoot 'payload'
$fixture = Join-Path $testRoot 'gonix.zip'
$previousResult = $env:GONIX_CI_LAUNCHER_RESULT
$env:GONIX_CI_LAUNCHER_RESULT = Join-Path $testRoot 'result.json'
$latestAsset = 'https://github.com/ggonn-arg/gonix/releases/latest/download/gonix.zip'
$releaseAssets = "https://github.com/ggonn-arg/gonix/releases/download/$expectedReleaseTag"
$download = @{ Directory = $null }

function Invoke-RestMethod {
    param([string]$Uri)
    if ($Uri -cne 'https://ggonn-arg.github.io/gonix/win.txt') { throw "Unexpected launcher URL: $Uri" }
    # GitHub Pages publishes the launcher without a UTF-8 BOM.
    [IO.File]::ReadAllText($launcher, [Text.Encoding]::UTF8)
}

# Substitute just the release metadata and byte transfer. The launcher creates and
# deletes its real protected workspace, checks the hash and starts Windows PowerShell.
function Invoke-WebRequest {
    [CmdletBinding()]
    param(
        [string]$Uri, [string]$OutFile, [switch]$UseBasicParsing, [string]$Method,
        [int]$MaximumRedirection, [int]$TimeoutSec
    )
    if ($Uri -ceq $latestAsset -and $Method -eq 'Head' -and $MaximumRedirection -eq 0) {
        @{ Headers = @{ Location = "$releaseAssets/gonix.zip" } }
    }
    elseif ($Uri -ceq "$releaseAssets/gonix.zip") {
        $download.Directory = Split-Path -Parent $OutFile
        Copy-Item -LiteralPath $fixture -Destination $OutFile
    }
    elseif ($Uri -ceq "$releaseAssets/gonix.zip.sha256") {
        Copy-Item -LiteralPath "$fixture.sha256" -Destination $OutFile
    }
    else { throw "Unexpected release download URL: $Uri" }
}

function Read-Host {
    param([string]$Prompt)
    throw "Unexpected launcher prompt: $Prompt"
}

try {
    New-Item -ItemType Directory -Path $testRoot | Out-Null
    Expand-Archive -LiteralPath $sourcePackage -DestinationPath $payload
    Rename-Item -LiteralPath (Join-Path $payload 'Gonix.ps1') -NewName 'Gonix-DryRun.ps1'
    @'
$ErrorActionPreference = 'Stop'
$plan = & (Join-Path $PSScriptRoot 'Gonix-DryRun.ps1') -DryRun -Profile recomendado
if (-not $plan) { throw 'Gonix produced no preview.' }
$plan | Set-Content -LiteralPath $env:GONIX_CI_LAUNCHER_RESULT -Encoding UTF8
'@ | Set-Content -LiteralPath (Join-Path $payload 'Gonix.ps1') -Encoding ASCII
    Compress-Archive -Path (Join-Path $payload '*') -DestinationPath $fixture
    $digest = (Get-FileHash -LiteralPath $fixture -Algorithm SHA256).Hash
    Set-Content -LiteralPath "$fixture.sha256" -Value "$digest  gonix.zip" -Encoding ASCII

    $defenderState = 'unavailable'
    $defender = $null
    try {
        $defender = Get-MpComputerStatus -ErrorAction Stop
        $defenderState = "antivirus=$($defender.AntivirusEnabled), real-time=$($defender.RealTimeProtectionEnabled)"
    }
    catch { Write-Warning 'Microsoft Defender status is unavailable on this runner.' }
    if ($RequireDefender -and (-not $defender.AntivirusEnabled -or -not $defender.RealTimeProtectionEnabled)) {
        throw 'This test requires active Microsoft Defender antivirus and real-time protection.'
    }
    Write-Host "Microsoft Defender: $defenderState"

    $started = Get-Date
    if ($ExpectedReleaseTag.Contains('-')) {
        & $launcher -ReleaseTag $ExpectedReleaseTag
    }
    else {
        irm https://ggonn-arg.github.io/gonix/win.txt | iex
    }
    if ($LASTEXITCODE -ne 0) { throw "Gonix returned exit code $LASTEXITCODE." }
    if (-not $download.Directory -or (Test-Path -LiteralPath $download.Directory)) {
        throw 'The launcher did not clean up its download workspace.'
    }
    $actual = Get-Content -LiteralPath $env:GONIX_CI_LAUNCHER_RESULT -Raw | ConvertFrom-Json
    $expected = Get-Content -LiteralPath (Join-Path $payload 'profiles/recomendado.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if (($actual.Id -join ',') -cne ($expected.tweaks -join ',')) {
        throw 'The launcher returned an unexpected preview.'
    }
    $scanStatus = 'unavailable'
    if ($defender -and $defender.AntivirusEnabled) {
        $scanDirectory = Join-Path $testRoot 'defender-scan'
        New-Item -ItemType Directory -Path $scanDirectory | Out-Null
        Copy-Item -LiteralPath $launcher, $sourcePackage -Destination $scanDirectory
        try {
            Start-MpScan -ScanType CustomScan -ScanPath $scanDirectory -ErrorAction Stop
            $scanStatus = 'completed'
        }
        catch { Write-Warning 'A Defender custom scan could not run on this runner.' }
        if (@(Get-ChildItem -LiteralPath $scanDirectory -File).Count -ne 2) {
            throw 'A file disappeared from the Defender scan folder.'
        }
    }
    Write-Host "Microsoft Defender custom scan: $scanStatus"

    $defenderDetections = 'unavailable'
    if ($defenderState -ne 'unavailable') {
        try {
            $detections = @(Get-MpThreatDetection -ErrorAction Stop | Where-Object {
                $_.InitialDetectionTime -ge $started -and
                @($_.Resources | Where-Object {
                    ([string]$_).IndexOf($download.Directory, [StringComparison]::OrdinalIgnoreCase) -ge 0 -or
                    ([string]$_).IndexOf($launcher, [StringComparison]::OrdinalIgnoreCase) -ge 0 -or
                    ([string]$_).IndexOf($testRoot, [StringComparison]::OrdinalIgnoreCase) -ge 0
                }).Count -gt 0
            })
            $defenderDetections = $detections.Count
        }
        catch { Write-Warning 'Microsoft Defender detection history is unavailable on this runner.' }
        if ($defenderDetections -ne 'unavailable' -and $defenderDetections -gt 0) {
            throw 'Microsoft Defender reported a detection associated with the launcher test.'
        }
    }

    if ($RequireDefender -and ($scanStatus -ne 'completed' -or $defenderDetections -eq 'unavailable')) {
        throw 'The Defender scan or the detection history could not be verified.'
    }
    Write-Host "Windows build: $([Environment]::OSVersion.Version)"
    Write-Host 'Gonix launcher reached the packaged engine and returned the expected preview.'
    Write-Host "Matching Defender detections: $defenderDetections"
    if ($env:GITHUB_STEP_SUMMARY) {
        @(
            '### Gonix launcher smoke test'
            '- The launcher started the packaged engine and previewed the recommended profile.'
            "- Microsoft Defender: $defenderState"
            "- Defender custom scan: $scanStatus"
            "- Matching Defender detections: $defenderDetections"
        ) | Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY -Encoding UTF8
    }
}
finally {
    $env:GONIX_CI_LAUNCHER_RESULT = $previousResult
    if (Test-Path -LiteralPath $testRoot -PathType Container) {
        $resolved = (Resolve-Path -LiteralPath $testRoot).Path
        if ([IO.Path]::GetDirectoryName($resolved) -eq $tempRoot -and
            [IO.Path]::GetFileName($resolved) -match '^gonix-launcher-smoke-[0-9a-f]{32}$') {
            Remove-Item -LiteralPath $resolved -Recurse -Force
        }
    }
}
