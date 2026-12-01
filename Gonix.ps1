#Requires -Version 5.1
[CmdletBinding()]
param(
    [string]$ExportConfig,
    [string]$ImportConfig
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8


<#
.SYNOPSIS
    Gonix - Optimizador de Windows 11 en PowerShell.
.DESCRIPTION
    Interfaz de consola para aplicar ajustes de privacidad y rendimiento
    con historial y deshacer. Los tweaks estan definidos en tweaks\*.json.
.NOTES
    Autor: Gonzalo (ggonn-arg) - Licencia MIT
#>

# --- Requisitos: Windows PowerShell 5.1 + administrador ---------------------
if ($ExportConfig -and $ImportConfig) {
    Write-Error 'Usá -ExportConfig o -ImportConfig, no ambos.'
    exit 2
}

$esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if ($PSVersionTable.PSEdition -eq 'Core' -or -not $esAdmin) {
    if (-not $esAdmin) { Write-Host '  Gonix necesita permisos de administrador. Relanzando...' -ForegroundColor Yellow }
    $argumentos = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($ExportConfig) { $argumentos += " -ExportConfig `"$ExportConfig`"" }
    if ($ImportConfig) { $argumentos += " -ImportConfig `"$ImportConfig`"" }
    try {
        if ($esAdmin) { Start-Process powershell.exe -ArgumentList $argumentos -Wait }
        else          { Start-Process powershell.exe -ArgumentList $argumentos -Verb RunAs -Wait }
    }
    catch {
        Write-Host '  [X] No se pudo abrir con permisos de administrador (cancelaste el aviso de UAC?).' -ForegroundColor Red
        Read-Host '  Enter para salir' | Out-Null
    }
    exit
}

# --- Carga de modulos -------------------------------------------------------
$script:GonixRoot = $PSScriptRoot
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { [Console]::InputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { $Host.UI.RawUI.WindowTitle = 'Gonix' } catch {}

. (Join-Path $PSScriptRoot 'lib\Helpers.ps1')
. (Join-Path $PSScriptRoot 'lib\Backup.ps1')
. (Join-Path $PSScriptRoot 'lib\Core.ps1')
. (Join-Path $PSScriptRoot 'lib\Mantenimiento.ps1')
. (Join-Path $PSScriptRoot 'lib\UI.ps1')

# --- Arranque ---------------------------------------------------------------
try {
    Initialize-Gonix
    if ($ExportConfig) {
        $result = Export-GonixConfig -Path $ExportConfig
        Write-Ok (TF 'Configuración exportada: {0} ({1} ajustes).' @($result.Path, $result.Tweaks))
    }
    elseif ($ImportConfig) {
        [void](Invoke-GonixConfigImport -Path $ImportConfig)
    }
    else {
        Show-MainMenu
    }
}
catch {
    Write-Fail (TF 'Error inesperado: {0}' @($_.Exception.Message))
    Write-Log "FATAL: $($_.Exception.Message)"
    if ($ExportConfig -or $ImportConfig) { exit 1 }
    Read-GonixInput '  Enter para salir' | Out-Null
}
