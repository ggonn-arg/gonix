#Requires -Version 5.1
[CmdletBinding(DefaultParameterSetName = 'Import')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Export')][string]$ExportConfig,
    [Parameter(ParameterSetName = 'Import')]
    [Parameter(Mandatory, ParameterSetName = 'PreviewImport')]
    [ValidateNotNullOrEmpty()][string]$ImportConfig,
    [Parameter(ParameterSetName = 'Import')][switch]$NonInteractive,
    [Parameter(Mandatory, ParameterSetName = 'PreviewProfile')][string]$Profile,
    [Parameter(Mandatory, ParameterSetName = 'PreviewProfile')]
    [Parameter(Mandatory, ParameterSetName = 'PreviewImport')][switch]$DryRun,
    [Parameter(Mandatory, ParameterSetName = 'Diagnostics')][switch]$Diagnostics,
    [Parameter(ParameterSetName = 'Diagnostics')][string]$Baseline,
    [Parameter(Mandatory, ParameterSetName = 'Restore')][switch]$RestoreAll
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
$readOnly = $PSCmdlet.ParameterSetName -in @('PreviewImport', 'PreviewProfile', 'Diagnostics')
if ($NonInteractive -and -not $ImportConfig) {
    Write-Error '-NonInteractive requiere -ImportConfig.'
    exit 2
}
if (-not $readOnly) {
    $esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
               ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($NonInteractive -and -not $esAdmin) {
        Write-Error 'La importación no interactiva debe iniciarse con permisos de administrador.'
        exit 1
    }
}

if (-not $readOnly -and ($PSVersionTable.PSEdition -eq 'Core' -or -not $esAdmin)) {
    if (-not $esAdmin) { Write-Host '  Gonix necesita permisos de administrador. Relanzando...' -ForegroundColor Yellow }
    try {
        $argumentos = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        if ($ExportConfig) {
            $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ExportConfig)
            $argumentos += " -ExportConfig `"$path`""
        }
        if ($ImportConfig) {
            $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ImportConfig)
            $argumentos += " -ImportConfig `"$path`""
        }
        if ($RestoreAll) { $argumentos += ' -RestoreAll' }
        if ($NonInteractive) { $argumentos += ' -NonInteractive' }
        $powershellExe = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
        $inicio = @{ FilePath = $powershellExe; ArgumentList = $argumentos; Wait = $true; PassThru = $true; ErrorAction = 'Stop' }
        if (-not $esAdmin) { $inicio.Verb = 'RunAs' }
        $proceso = Start-Process @inicio
        exit $proceso.ExitCode
    }
    catch {
        Write-Host "  [X] No se pudo iniciar Gonix: $($_.Exception.Message)" -ForegroundColor Red
        if (-not ($ExportConfig -or $ImportConfig)) { Read-Host '  Enter para salir' | Out-Null }
        exit 1
    }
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
$instance = $null
$ownsInstance = $false
try {
    if (-not $readOnly) {
        $instance = [Threading.Mutex]::new($false, 'Global\Gonix.Interactive')
        try { $ownsInstance = $instance.WaitOne(0) }
        catch [Threading.AbandonedMutexException] { $ownsInstance = $true }
        if (-not $ownsInstance) { throw 'Ya hay otra instancia de Gonix abierta.' }
    }
    Initialize-Gonix
    if (-not $readOnly -and -not $ExportConfig) {
        if (Resolve-GonixWindowsUpdateRepair) { Write-Info 'Se recuperaron los servicios de una reparación interrumpida de Windows Update.' }
        $recovery = Resolve-GonixRegistryChange -ConfirmarDescarte:(-not ($ImportConfig -or $RestoreAll))
        if ($recovery -eq 'registrado') { Write-Info 'Se recuperó un ajuste interrumpido y se guardó en el historial.' }
        $featureRecovery = Resolve-GonixOptionalFeatureChange -ConfirmarDescarte:(-not ($ImportConfig -or $RestoreAll))
        if ($featureRecovery -eq 'registrado') { Write-Info 'Se recuperó una función opcional interrumpida y se guardó en el historial.' }
        $serviceRecovery = Resolve-GonixManualServiceChange -ConfirmarDescarte:(-not ($ImportConfig -or $RestoreAll))
        if ($serviceRecovery -eq 'registrado') { Write-Info 'Se recuperó un cambio de servicio interrumpido y se guardó en el historial.' }
        if ((Resolve-GonixUltimatePowerPlan) -eq 'registrado') {
            Write-Info 'Se recuperó un plan de energía interrumpido y se guardó en el historial.'
        }
        if ((Resolve-GonixCoreParkingChange -ConfirmarDescarte:(-not ($ImportConfig -or $RestoreAll))) -eq 'registrado') {
            Write-Info 'Se recuperó un cambio de Core Parking y se guardó en el historial.'
        }
        if ((Resolve-GonixDnsChange -ConfirmarDescarte:(-not ($ImportConfig -or $RestoreAll))) -eq 'registrado') {
            Write-Info 'Se recuperaron los cambios de DNS aplicados y se guardaron en el historial.'
        }
    }
    if ($PSCmdlet.ParameterSetName -eq 'Diagnostics') {
        Get-GonixSystemReport -Baseline $Baseline | ConvertTo-Json -Depth 6
    }
    elseif ($readOnly) {
        $ids = if ($ImportConfig) { (Read-GonixConfig -Path $ImportConfig).Tweaks }
        else {
            $selected = $script:Perfiles | Where-Object GonixId -eq $Profile | Select-Object -First 1
            if (-not $selected) { throw "Perfil desconocido: '$Profile'." }
            $selected.tweaks
        }
        ConvertTo-Json -InputObject @(Get-GonixTweakPlan -Ids $ids) -Depth 8
    }
    elseif ($ExportConfig) {
        $result = Export-GonixConfig -Path $ExportConfig
        Write-Ok (TF 'Configuración exportada: {0} ({1} ajustes).' @($result.Path, $result.Tweaks))
    }
    elseif ($RestoreAll) {
        if (-not (Confirm-Gonix '¿Revertir todos los cambios registrados por Gonix?')) { exit 1 }
        $result = Undo-Lote -All
        Write-Info ("Revertidos: {0} de {1} cambios registrados." -f $result.Ok, $result.Total)
        if ($result.Fallos -gt 0) { exit 1 }
    }
    elseif ($ImportConfig) {
        if (-not (Invoke-GonixConfigImport -Path $ImportConfig -NonInteractive:$NonInteractive)) { exit 1 }
    }
    else {
        Show-MainMenu
    }
}
catch {
    if ($readOnly) { Write-Error $_; exit 1 }
    Write-Fail (TF 'Error inesperado: {0}' @($_.Exception.Message))
    if ($ownsInstance) { Write-Log "FATAL: $($_.Exception.Message)" }
    if (-not $ownsInstance) { exit 1 }
    if ($ExportConfig -or $ImportConfig -or $RestoreAll) { exit 1 }
    Read-GonixInput '  Enter para salir' | Out-Null
}
finally {
    if ($ownsInstance) { $instance.ReleaseMutex() }
    if ($instance) { $instance.Dispose() }
}
