#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)

Install-Module Pester -RequiredVersion 5.7.1 -Scope CurrentUser -Force -SkipPublisherCheck
Install-Module PSScriptAnalyzer -RequiredVersion 1.23.0 -Scope CurrentUser -Force -SkipPublisherCheck
Import-Module Pester -RequiredVersion 5.7.1 -Force
Import-Module PSScriptAnalyzer -RequiredVersion 1.23.0 -Force

$issues = @(Invoke-ScriptAnalyzer -Path . -Recurse -Severity Error)
if ($issues.Count -gt 0) {
    $issues | Format-List | Out-String | Write-Host
    throw "PSScriptAnalyzer found $($issues.Count) error(s)."
}

$config = New-PesterConfiguration
$config.Run.Path = './Tests/Gonix.Tests.ps1'
$config.Run.PassThru = $true
$config.Output.Verbosity = 'Detailed'
$config.CodeCoverage.Enabled = $true
$config.CodeCoverage.Path = @('./lib/*.ps1', './Gonix.ps1', './Lanzador.ps1')
$config.CodeCoverage.OutputPath = './coverage.xml'
$result = Invoke-Pester -Configuration $config
if ($result.Result -ne 'Passed' -or $result.PassedCount -eq 0) { exit 1 }
