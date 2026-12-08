function Get-FolderSize {
    param([string]$Ruta)
    if (-not (Test-Path -LiteralPath $Ruta)) { return [int64]0 }
    $m = Get-ChildItem -LiteralPath $Ruta -Recurse -Force -File -ErrorAction SilentlyContinue |
         Measure-Object -Property Length -Sum
    return [int64]($m.Sum)
}

function Clear-FolderContents {
    param([string]$Ruta)
    if (-not (Test-Path -LiteralPath $Ruta)) { return }
    $limite = (Get-Date).AddHours(-24)
    $raizGonix = [IO.Path]::GetFullPath($script:GonixRoot).TrimEnd('\')
    $prefijoGonix = $raizGonix + '\'
    $archivos = @(Get-ChildItem -LiteralPath $Ruta -Recurse -Force -File -ErrorAction SilentlyContinue)
    foreach ($archivo in $archivos) {
        $rutaArchivo = [IO.Path]::GetFullPath($archivo.FullName)
        if ($archivo.LastWriteTime -ge $limite -or $archivo.Name -like 'gonix_*' -or
            $rutaArchivo.Equals($raizGonix, [StringComparison]::OrdinalIgnoreCase) -or
            $rutaArchivo.StartsWith($prefijoGonix, [StringComparison]::OrdinalIgnoreCase)) { continue }
        Remove-Item -LiteralPath $archivo.FullName -Force -ErrorAction SilentlyContinue
    }

    $directorios = @(Get-ChildItem -LiteralPath $Ruta -Recurse -Force -Directory -ErrorAction SilentlyContinue |
        Sort-Object { $_.FullName.Length } -Descending)
    foreach ($directorio in $directorios) {
        $rutaDirectorio = [IO.Path]::GetFullPath($directorio.FullName)
        $esRaizGonix = $raizGonix.Equals($rutaDirectorio, [StringComparison]::OrdinalIgnoreCase)
        $contieneGonix = $raizGonix.StartsWith($rutaDirectorio.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)
        if ($directorio.LastWriteTime -ge $limite -or $directorio.Name -like 'gonix_*' -or
            $esRaizGonix -or $contieneGonix -or
            @(Get-ChildItem -LiteralPath $directorio.FullName -Force -ErrorAction SilentlyContinue).Count -gt 0) { continue }
        Remove-Item -LiteralPath $directorio.FullName -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-Cleanup {
    Write-Banner
    Write-Host (T '   --- Limpieza de archivos temporales ---') -ForegroundColor Magenta
    Write-Host ''
    Write-Info 'Calculando tamaño...'
    $objetivos = @(
        [pscustomobject]@{ Nombre = 'Temporales del usuario'; Ruta = $env:TEMP }
        [pscustomobject]@{ Nombre = 'Temporales de Windows';  Ruta = (Join-Path $env:windir 'Temp') }
    )
    $total = [int64]0
    foreach ($o in $objetivos) {
        $o | Add-Member -NotePropertyName Bytes -NotePropertyValue (Get-FolderSize $o.Ruta)
        $total += $o.Bytes
        Write-Host (TF '   - {0,-26} {1,8:N1} MB' @((T $o.Nombre), ($o.Bytes / 1MB))) -ForegroundColor White
    }
    Write-Host (T '   - Papelera de reciclaje') -ForegroundColor White
    Write-Host ''
    Write-Info 'Los archivos en uso se omiten. Esta limpieza no se puede deshacer.'
    if (-not (Confirm-Gonix '¿Limpiar ahora?')) { Write-Warn 'Cancelado.'; return }

    foreach ($o in $objetivos) { Clear-FolderContents $o.Ruta }
    try { Clear-RecycleBin -Force -ErrorAction SilentlyContinue } catch {}

    $despues = [int64]0
    foreach ($o in $objetivos) { $despues += (Get-FolderSize $o.Ruta) }
    $liberado = [math]::Max(0, ($total - $despues)) / 1MB
    Write-Ok (TF 'Listo. Se liberaron aproximadamente {0:N1} MB.' @($liberado))
    Write-Log ('LIMPIEZA: {0:N1} MB liberados' -f $liberado)
}

function Invoke-GonixNetworkCommand {
    param([string]$Executable, [string[]]$Arguments)

    & $Executable @Arguments | Out-Null
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        $message = "$Executable $($Arguments -join ' ') (código $code)"
        Write-Log "RED FALLO: $message"
        throw $message
    }
}

function Repair-NetworkSoft {
    Write-Info 'Limpiando caché DNS y renovando IP...'
    try {
        Invoke-GonixNetworkCommand ipconfig.exe @('/flushdns')
        Invoke-GonixNetworkCommand ipconfig.exe @('/registerdns')
        Invoke-GonixNetworkCommand ipconfig.exe @('/release')
        Invoke-GonixNetworkCommand ipconfig.exe @('/renew')
        Write-Ok 'Listo. Si seguís sin conexión, probá el reinicio completo de red.'
    }
    catch { Write-Fail $_.Exception.Message }
}

function Repair-NetworkFull {
    Write-Warn 'Esto reinicia Winsock y la pila TCP/IP. BORRA las IP estáticas configuradas'
    Write-Warn 'y puede requerir reconfigurar VPNs. Hace falta reiniciar después.'
    if (-not (Confirm-Gonix '¿Continuar?')) { Write-Warn 'Cancelado.'; return }
    try {
        Invoke-GonixNetworkCommand netsh.exe @('winsock', 'reset')
        Invoke-GonixNetworkCommand netsh.exe @('int', 'ip', 'reset')
        Invoke-GonixNetworkCommand ipconfig.exe @('/flushdns')
        Write-Ok 'Red reiniciada. Reiniciá la PC.'
        Write-Log 'RED: reset completo de Winsock/TCP-IP'
    }
    catch {
        Write-Fail $_.Exception.Message
        Write-Warn 'El restablecimiento quedó incompleto. Es posible que algunos cambios requieran reiniciar.'
    }
}

function Get-GonixWindowsUpdateServices {
    'wuauserv', 'cryptSvc', 'bits', 'msiserver'
}

function Save-GonixWindowsUpdateRecovery {
    param([string]$Path, [object[]]$Services)
    if ($Services.Count) {
        Write-GonixProtectedJson -Path $Path -Data @{ Version = 1; Servicios = $Services }
    }
    else { Remove-Item -LiteralPath $Path -Force -ErrorAction Stop }
}

function Resolve-GonixWindowsUpdateRepair {
    $path = Get-GonixPendingWindowsUpdatePath
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
    Invoke-WithHistoryLock {
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
        if (-not (Test-GonixTrustedHistoryOwner -Path $path)) { throw 'El registro de recuperación no es de confianza.' }
        $pending = Read-JsonObject -Ruta $path
        if ($pending.Version -ne 1 -or $pending.Servicios -isnot [array] -or -not $pending.Servicios.Count) {
            throw 'El registro de recuperación de Windows Update tiene un formato inválido.'
        }
        $services = @(Get-GonixWindowsUpdateServices)
        $remaining = @($pending.Servicios)
        $seen = @{}
        foreach ($saved in $remaining) {
            if ($saved.Nombre -isnot [string] -or $saved.Nombre -cnotin $services -or $seen.ContainsKey($saved.Nombre) -or
                $saved.Estado -cnotin 'Running', 'Paused' -or $saved.RestaurandoPausa -isnot [bool] -or
                ($saved.RestaurandoPausa -and $saved.Estado -cne 'Paused')) {
                throw 'El registro de recuperación de Windows Update contiene un servicio o estado inválido.'
            }
            $seen[$saved.Nombre] = $true
        }

        $errors = @(foreach ($name in 'cryptSvc', 'bits', 'wuauserv', 'msiserver') {
            $saved = $remaining | Where-Object Nombre -CEQ $name
            if (-not $saved) { continue }
            try {
                $state = [string](Get-Service -Name $name -ErrorAction Stop).Status
                if ($state -eq 'Stopped') {
                    if ($saved.Estado -eq 'Paused' -and -not $saved.RestaurandoPausa) {
                        $next = @($remaining | Where-Object Nombre -CNE $name) + @(
                            [pscustomobject]@{ Nombre = $name; Estado = 'Paused'; RestaurandoPausa = $true }
                        )
                        Save-GonixWindowsUpdateRecovery -Path $path -Services $next
                        $remaining = $next
                        $saved = $remaining[-1]
                    }
                    Start-Service -Name $name -ErrorAction Stop
                    $state = [string](Get-Service -Name $name -ErrorAction Stop).Status
                }
                if ($state -eq 'Running' -and $saved.RestaurandoPausa) {
                    Suspend-Service -Name $name -ErrorAction Stop
                    $state = [string](Get-Service -Name $name -ErrorAction Stop).Status
                }
                if ($state -ne $saved.Estado) {
                    if ($state -notin 'Running', 'Paused' -or $saved.RestaurandoPausa) {
                        throw "Windows no confirmó el estado '$($saved.Estado)' (estado actual: '$state')."
                    }
                    Write-Warn (TF "El servicio '{0}' cambió fuera de la reparación. Se conservó su estado actual." @($name))
                }
                $next = @($remaining | Where-Object Nombre -CNE $name)
                Save-GonixWindowsUpdateRecovery -Path $path -Services $next
                $remaining = $next
            }
            catch { "No se pudo restaurar el servicio '$name': $($_.Exception.Message)" }
        })
        if ($errors.Count) { throw ($errors -join [Environment]::NewLine) }
        return $true
    }
}

function Reset-WindowsUpdateComponents {
    Invoke-WithHistoryLock {
        $failures = [Collections.Generic.List[string]]::new()
        $attempted = @()
        try {
            if (Resolve-GonixWindowsUpdateRepair) {
                Write-Info 'Se recuperaron los servicios de una reparación interrumpida de Windows Update.'
            }
            $services = @(foreach ($name in Get-GonixWindowsUpdateServices) {
                $state = [string](Get-Service -Name $name -ErrorAction Stop).Status
                if ($state -notin 'Stopped', 'Running', 'Paused') { throw "El servicio '$name' está en estado '$state'." }
                [pscustomobject]@{ Nombre = $name; Estado = $state; RestaurandoPausa = $false }
            })
            $stamp = (Get-Date -Format 'yyyyMMddHHmmssfff') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
            $folders = @(foreach ($relative in 'SoftwareDistribution', 'System32\catroot2') {
                $directory = Join-Path $env:windir $relative
                if (Test-Path -LiteralPath $directory -PathType Container -ErrorAction Stop) {
                    [pscustomobject]@{ Ruta = $directory; Nuevo = (Split-Path $directory -Leaf) + ".old-$stamp" }
                }
            })
            Write-Info 'Esto renombra SoftwareDistribution y catroot2 para que Windows los regenere.'
            foreach ($service in $services) {
                if ($service.Estado -ne 'Stopped') {
                    Write-Info (TF "Detener y restaurar el servicio '{0}' (estado actual: {1})." @($service.Nombre, $service.Estado))
                }
            }
            foreach ($folder in $folders) {
                Write-Info (TF "Renombrar '{0}' a '{1}'." @($folder.Ruta, $folder.Nuevo))
            }
            if (-not $folders.Count) {
                Write-Info 'No hay carpetas de Windows Update para renombrar.'
                return
            }
            if (-not (Confirm-Gonix '¿Continuar?')) { Write-Warn 'Cancelado.'; return }

            $journalPath = Get-GonixPendingWindowsUpdatePath
            foreach ($service in $services) {
                if ([string](Get-Service -Name $service.Nombre -ErrorAction Stop).Status -ne $service.Estado) {
                    throw "El servicio '$($service.Nombre)' cambió de estado después de la vista previa."
                }
                if ($service.Estado -eq 'Stopped') { continue }
                $attempted += $service
                Save-GonixWindowsUpdateRecovery -Path $journalPath -Services $attempted
                Stop-Service -Name $service.Nombre -ErrorAction Stop
                if ((Get-Service -Name $service.Nombre -ErrorAction Stop).Status -ne 'Stopped') {
                    throw "Windows no confirmó la detención de '$($service.Nombre)'."
                }
            }
            foreach ($service in $services) {
                if ((Get-Service -Name $service.Nombre -ErrorAction Stop).Status -ne 'Stopped') {
                    throw "El servicio '$($service.Nombre)' volvió a iniciarse antes de que se renombraran las carpetas."
                }
            }
            foreach ($folder in $folders) {
                try {
                    Rename-Item -LiteralPath $folder.Ruta -NewName $folder.Nuevo -ErrorAction Stop
                    Write-Ok (TF '{0} renombrada.' @((Split-Path $folder.Ruta -Leaf)))
                }
                catch { $failures.Add((TF 'No se pudo renombrar {0}: {1}' @((Split-Path $folder.Ruta -Leaf), $_.Exception.Message))) }
            }
        }
        catch { $failures.Add($_.Exception.Message) }
        finally {
            if ($attempted.Count) {
                try { [void](Resolve-GonixWindowsUpdateRepair) }
                catch { $failures.Add($_.Exception.Message) }
            }
        }
        if ($failures.Count) {
            foreach ($failure in $failures) {
                Write-Fail $failure
                Write-Log "WU FALLO: $failure"
            }
            return
        }
        Write-Ok 'Componentes de Windows Update reiniciados.'
        Write-Log 'WU: componentes reiniciados'
    }
}

function Get-GonixOptionalFeatureDefinitions {
    @(
        [pscustomobject]@{
            FeatureName = 'Microsoft-Windows-Subsystem-Linux'
            Nombre = T 'Subsistema de Windows para Linux (WSL)'
            Descripcion = T 'Habilita el componente WSL; no instala una distribución. WSL 2 también requiere Plataforma de máquina virtual.'
        }
        [pscustomobject]@{
            FeatureName = 'VirtualMachinePlatform'
            Nombre = T 'Plataforma de máquina virtual'
            Descripcion = T 'Componente usado por WSL 2 y algunas herramientas de virtualización. La virtualización debe estar habilitada en UEFI/BIOS.'
        }
        [pscustomobject]@{
            FeatureName = 'Microsoft-Hyper-V-All'
            Nombre = T 'Hyper-V'
            Descripcion = T 'Hipervisor de Microsoft. Cambiarlo puede afectar máquinas virtuales, WSL 2, Docker u otros hipervisores.'
        }
        [pscustomobject]@{
            FeatureName = 'Containers-DisposableClientVM'
            Nombre = T 'Windows Sandbox'
            Descripcion = T 'Entorno temporal aislado; requiere edición compatible y virtualización de hardware.'
        }
        [pscustomobject]@{
            FeatureName = 'NetFx3'
            Nombre = T '.NET Framework 3.5'
            Descripcion = T 'Compatibilidad para aplicaciones antiguas. Si faltan archivos, Windows puede descargarlos desde Windows Update.'
        }
    )
}

function Get-GonixOptionalFeatures {
    if (-not (Test-Admin)) { throw 'Abrí Gonix como administrador para consultar las funciones opcionales.' }
    if (-not (Get-Command Get-WindowsOptionalFeature -ErrorAction SilentlyContinue)) {
        throw 'No está disponible el módulo DISM de Windows para consultar funciones opcionales.'
    }

    $resultados = New-Object System.Collections.ArrayList
    foreach ($definicion in Get-GonixOptionalFeatureDefinitions) {
        try {
            $feature = Get-WindowsOptionalFeature -Online -FeatureName $definicion.FeatureName -ErrorAction Stop
            if (-not $feature) { throw 'DISM no devolvió el estado de la función.' }
            [void]$resultados.Add([pscustomobject]@{
                FeatureName = $definicion.FeatureName
                Nombre = $definicion.Nombre
                Descripcion = $definicion.Descripcion
                Estado = [string]$feature.State
            })
        }
        catch {
            Write-Warn (TF "Se omitió '{0}': {1}" @($definicion.Nombre, $_.Exception.Message))
        }
    }
    return @($resultados.ToArray())
}

function Set-GonixOptionalFeatureState {
    param(
        [Parameter(Mandatory = $true)][string]$FeatureName,
        [Parameter(Mandatory = $true)][string]$State
    )

    switch ($State) {
        'Enabled' {
            return Enable-WindowsOptionalFeature -Online -FeatureName $FeatureName -All -NoRestart -ErrorAction Stop
        }
        'Disabled' {
            return Disable-WindowsOptionalFeature -Online -FeatureName $FeatureName -NoRestart -ErrorAction Stop
        }
        'DisabledWithPayloadRemoved' {
            return Disable-WindowsOptionalFeature -Online -FeatureName $FeatureName -NoRestart -Remove -ErrorAction Stop
        }
        default { throw "No se puede restaurar el estado de función '$State'." }
    }
}

function Invoke-GonixOptionalFeatureChange {
    param(
        [Parameter(Mandatory = $true)][string]$FeatureName,
        [Parameter(Mandatory = $true)][string]$Nombre
    )

    if (-not (Test-Admin)) { throw 'Abrí Gonix como administrador para cambiar funciones opcionales.' }
    $feature = Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction Stop
    if (-not $feature) { throw "No se encontró la función opcional '$Nombre'." }
    $estadoAnterior = [string]$feature.State
    if ($estadoAnterior -in @('EnablePending', 'DisablePending')) {
        throw "'$Nombre' tiene un cambio pendiente; reiniciá Windows antes de modificarlo."
    }
    if ($estadoAnterior -notin @('Enabled', 'Disabled', 'DisabledWithPayloadRemoved')) {
        throw "El estado '$estadoAnterior' de '$Nombre' no se puede cambiar de forma segura."
    }

    $estadoNuevo = if ($estadoAnterior -eq 'Enabled') { 'Disabled' } else { 'Enabled' }
    $verbo = if ($estadoNuevo -eq 'Enabled') { 'habilitar' } else { 'deshabilitar' }
    if (-not (Confirm-Gonix "¿Querés $verbo '$Nombre'? El cambio puede requerir reiniciar Windows.")) {
        Write-Warn 'Operación cancelada.'
        return [pscustomobject]@{ Changed = $false; RestartNeeded = $false }
    }

    $reinicio = Invoke-WithHistoryLock {
        Start-Lote
        $actual = [string](Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction Stop).State
        if ($actual -ne $estadoAnterior) { throw "El estado de '$Nombre' cambió después de la confirmación." }
        $entry = @{
            Tipo = 'windows-feature'
            OperacionId = [guid]::NewGuid().ToString('N')
            Lote = $script:LoteActual
            Fecha = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
            TweakId = "windows-feature:$FeatureName"
            Nombre = $Nombre
            FeatureName = $FeatureName
            EstadoAnterior = $estadoAnterior
            EstadoNuevo = $estadoNuevo
        }
        Test-HistoryEntryMatchesCatalog -Entrada $entry
        $path = Get-GonixPendingFeaturePath
        Write-GonixProtectedJson -Path $path -Data @{ Version = 1; Entrada = $entry }
        $operation = Set-GonixOptionalFeatureState -FeatureName $FeatureName -State $estadoNuevo
        Add-History $entry
        try { Save-History }
        catch {
            $historyError = $_.Exception.Message
            # The journal owns this entry even when the rollback cannot complete.
            $script:Pendientes.Clear()
            $script:HistorySaveFailed = $false
            try {
                $current = [string](Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction Stop).State
                $scheduled = if ($estadoNuevo -eq 'Enabled') { 'EnablePending' } else { 'DisablePending' }
                if ($current -in $estadoNuevo, $scheduled) {
                    [void](Set-GonixOptionalFeatureState -FeatureName $FeatureName -State $estadoAnterior)
                    $current = [string](Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction Stop).State
                }
                if ($current -ne $estadoAnterior) { throw "Estado actual: '$current'." }
                Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            }
            catch {
                throw "No se pudo guardar el historial ($historyError). Se conservó la recuperación pendiente de '$Nombre': $($_.Exception.Message)"
            }
            throw "No se pudo guardar el historial ($historyError); '$Nombre' quedó en su estado anterior."
        }
        try {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        }
        catch {
            Write-Log ('FUNCION WINDOWS {0}: el historial se guardó y queda pendiente retirar el registro de recuperación.' -f $FeatureName)
        }
        [bool]$operation.RestartNeeded
    }
    Write-Log ('FUNCION WINDOWS {0}: {1} -> {2}' -f $FeatureName, $estadoAnterior, $estadoNuevo)
    Write-Ok (TF "Se solicitó {0} '{1}'." @($verbo, $Nombre))
    if ($reinicio) { Write-Warn 'Windows indicó que hace falta reiniciar para completar el cambio.' }
    return [pscustomobject]@{ Changed = $true; RestartNeeded = $reinicio }
}

function Restore-GonixOptionalFeatureState {
    param(
        [Parameter(Mandatory = $true)][string]$FeatureName,
        [Parameter(Mandatory = $true)][string]$State
    )

    if (-not (Test-Admin)) { throw 'Abrí Gonix como administrador para restaurar funciones opcionales.' }
    $feature = Get-WindowsOptionalFeature -Online -FeatureName $FeatureName -ErrorAction Stop
    if (-not $feature) { throw "No se encontró la función opcional '$FeatureName'." }
    if ([string]$feature.State -eq $State) { return }
    if ([string]$feature.State -in @('EnablePending', 'DisablePending')) {
        throw "'$FeatureName' tiene un cambio pendiente; reiniciá Windows antes de revertirlo."
    }

    $operacion = Set-GonixOptionalFeatureState -FeatureName $FeatureName -State $State
    if ($operacion -and $operacion.PSObject.Properties['RestartNeeded'] -and $operacion.RestartNeeded) {
        Write-Warn (TF "La reversión de '{0}' requiere reiniciar Windows." @($FeatureName))
    }
    Write-Log "RESTAURAR FUNCION WINDOWS $FeatureName -> $State"
}

function Get-GonixOptionalFeatureStateLabel {
    param([string]$State)
    switch ($State) {
        'Enabled' { 'Activada' }
        'Disabled' { 'Desactivada' }
        'DisabledWithPayloadRemoved' { 'Desactivada (archivos quitados)' }
        'EnablePending' { 'Activación pendiente (reinicio)' }
        'DisablePending' { 'Desactivación pendiente (reinicio)' }
        default { $State }
    }
}

function Show-OptionalFeatureManager {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Funciones opcionales de Windows ---') -ForegroundColor Magenta
        Write-Warn 'No son ajustes de rendimiento. Cambiarlas puede afectar WSL, máquinas virtuales y apps que dependan de ellas.'
        Write-Host ''

        try { $features = @(Get-GonixOptionalFeatures) }
        catch {
            Write-Fail (TF 'No se pudieron consultar las funciones opcionales: {0}' @($_.Exception.Message))
            Write-Host ''; Wait-Enter
            return
        }
        if ($features.Count -eq 0) {
            Write-Info 'No se encontró ninguna función compatible para mostrar.'
            Write-Host ''; Wait-Enter
            return
        }

        for ($i = 0; $i -lt $features.Count; $i++) {
            $state = Get-GonixOptionalFeatureStateLabel $features[$i].Estado
            Write-Host (TF '   {0,2}. [{1}] {2}' @(($i + 1), (T $state), (T $features[$i].Nombre))) -ForegroundColor White
        }
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí una función para cambiar'
        if ([string]::IsNullOrWhiteSpace($op) -or $op -eq '0') { return }
        $n = 0
        if (-not [int]::TryParse($op, [ref]$n) -or $n -lt 1 -or $n -gt $features.Count) {
            Write-Warn 'Opción inválida.'; Start-Sleep 1; continue
        }

        $feature = $features[$n - 1]
        Write-Host ''
        Write-Info $feature.Descripcion
        try {
            [void](Invoke-GonixOptionalFeatureChange -FeatureName $feature.FeatureName -Nombre $feature.Nombre)
        }
        catch {
            Write-Fail (TF "No se pudo cambiar '{0}': {1}" @($feature.Nombre, $_.Exception.Message))
            Write-Log "FUNCION WINDOWS $($feature.FeatureName): $($_.Exception.Message)"
        }
        Write-Host ''
        Wait-Enter
    }
}

function Show-MaintenanceMenu {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Limpieza y reparación ---') -ForegroundColor Magenta
        Write-Host ''
        Write-MenuItem '1' 'Limpiar archivos temporales y papelera'
        Write-MenuItem '2' 'Verificar archivos del sistema (SFC)'
        Write-MenuItem '3' 'Reparar la imagen de Windows (DISM)'
        Write-MenuItem '4' 'Red: limpiar DNS y renovar IP (suave)'
        Write-MenuItem '5' 'Red: reinicio completo de Winsock/TCP-IP'
        Write-MenuItem '6' 'Reiniciar componentes de Windows Update'
        Write-MenuItem '7' 'Administrar funciones opcionales de Windows'
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí una opción'
        $valida = $true
        switch ($op) {
            '0' { return }
            '1' { Invoke-Cleanup }
            '2' { Write-Info 'Puede tardar varios minutos. No cierres la ventana.'; & sfc.exe /scannow }
            '3' { Write-Info 'Puede tardar varios minutos. No cierres la ventana.'; & DISM.exe /Online /Cleanup-Image /RestoreHealth }
            '4' { Repair-NetworkSoft }
            '5' { Repair-NetworkFull }
            '6' { Reset-WindowsUpdateComponents }
            '7' { Show-OptionalFeatureManager }
            default { Write-Warn 'Opción inválida.'; Start-Sleep 1; $valida = $false }
        }
        if ($valida) { Write-Host ''; Wait-Enter }
    }
}

$script:WuKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
$script:WuValores = 'PauseUpdatesStartTime', 'PauseUpdatesExpiryTime',
                    'PauseFeatureUpdatesStartTime', 'PauseFeatureUpdatesEndTime',
                    'PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime'

function Get-UpdatePauseEnd {
    $r = Get-RegState $script:WuKey 'PauseUpdatesExpiryTime'
    if ($r.Existe -and $r.Valor) {
        try {
            $d = [datetime]::Parse([string]$r.Valor, [Globalization.CultureInfo]::InvariantCulture,
                                   [Globalization.DateTimeStyles]'AssumeUniversal,AdjustToUniversal')
            if ($d -gt (Get-Date).ToUniversalTime()) { return $d.ToLocalTime() }
        } catch {}
    }
    return $null
}

function Suspend-WindowsUpdates {
    param([int]$Dias)
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $fmt = "yyyy-MM-dd'T'HH:mm:ss'Z'"
    $ahora = (Get-Date).ToUniversalTime()
    $inicio = $ahora.ToString($fmt, $inv)
    $fin = $ahora.AddDays($Dias).ToString($fmt, $inv)
    Set-RegValue $script:WuKey 'PauseUpdatesStartTime' $inicio 'String'
    Set-RegValue $script:WuKey 'PauseUpdatesExpiryTime' $fin 'String'
    Set-RegValue $script:WuKey 'PauseFeatureUpdatesStartTime' $inicio 'String'
    Set-RegValue $script:WuKey 'PauseFeatureUpdatesEndTime' $fin 'String'
    Set-RegValue $script:WuKey 'PauseQualityUpdatesStartTime' $inicio 'String'
    Set-RegValue $script:WuKey 'PauseQualityUpdatesEndTime' $fin 'String'
    Write-Log "WU: pausadas $Dias dias"
}

function Resume-WindowsUpdates {
    foreach ($v in $script:WuValores) { Remove-RegValue $script:WuKey $v }
    Write-Log 'WU: reanudadas'
}

function Show-UpdateMenu {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Windows Update ---') -ForegroundColor Magenta
        Write-Host ''
        $fin = Get-UpdatePauseEnd
        if ($fin) { Write-Host (TF '   Estado: PAUSADO hasta el {0:dd/MM/yyyy HH:mm}' @($fin)) -ForegroundColor Yellow }
        else { Write-Host (T '   Estado: activo') -ForegroundColor Green }
        Write-Host ''
        Write-Info 'La pausa tiene fecha de vencimiento: Windows retoma solo las actualizaciones.'
        Write-Info 'No la dejes pasar de largo: las de seguridad se instalan recién al reanudar.'
        Write-Host ''
        Write-MenuItem '1' 'Pausar 7 días'
        Write-MenuItem '2' 'Pausar 14 días'
        Write-MenuItem '3' 'Pausar 35 días (máximo de Windows)'
        Write-MenuItem '4' 'Reanudar ahora'
        Write-MenuItem '5' 'Abrir Windows Update'
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí una opción'
        try {
            switch ($op) {
                '0' { return }
                '1' { Suspend-WindowsUpdates 7;  Write-Ok 'Actualizaciones pausadas 7 días.' }
                '2' { Suspend-WindowsUpdates 14; Write-Ok 'Actualizaciones pausadas 14 días.' }
                '3' { Suspend-WindowsUpdates 35; Write-Ok 'Actualizaciones pausadas 35 días.' }
                '4' { Resume-WindowsUpdates;     Write-Ok 'Actualizaciones reanudadas.' }
                '5' { Start-Process 'ms-settings:windowsupdate' }
                default { Write-Warn 'Opción inválida.'; Start-Sleep 1 }
            }
        }
        catch { Write-Fail $_.Exception.Message }
        Start-Sleep -Milliseconds 600
    }
}

function Remove-AppxCompleto {
    param([string]$Paquete)
    $quitado = $false
    foreach ($p in @(Get-AppxPackage -AllUsers -Name $Paquete -ErrorAction SilentlyContinue)) {
        Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop
        $quitado = $true
    }
    # También del "molde" de Windows, para que no vuelva con usuarios nuevos
    foreach ($p in @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $Paquete })) {
        [void](Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction Stop)
        $quitado = $true
    }
    return $quitado
}

function Show-BloatwareMenu {
    $apps = Read-JsonArray (Join-Path $script:GonixRoot 'tweaks\bloatware.json')
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Desinstalar apps preinstaladas ---') -ForegroundColor Magenta
        Write-Info 'Buscando apps instaladas...'
        $instaladas = @{}
        foreach ($p in @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue)) { $instaladas[$p.Name] = $true }
        Write-Host ''
        for ($i = 0; $i -lt $apps.Count; $i++) {
            $a = $apps[$i]
            if ($instaladas.ContainsKey($a.paquete)) {
                Write-Host (TF '   [{0,2}] {1}' @(($i + 1), (T $a.nombre))) -ForegroundColor White
            }
            else {
                Write-Host (TF '   [{0,2}] {1}  (no instalada)' @(($i + 1), (T $a.nombre))) -ForegroundColor DarkGray
            }
        }
        Write-Host ''
        Write-Info 'Escribí números (ej: 1,3,5-7) o T para todas las instaladas. Enter o 0 para volver.'
        Write-Info 'No se pueden restaurar desde Gonix; se reinstalan desde Microsoft Store.'
        $sel = Read-GonixInput '   Tu elección'
        if ([string]::IsNullOrWhiteSpace($sel) -or $sel -eq '0') { return }

        if ($sel -match '^[Tt]$') {
            $idx = @(0..($apps.Count - 1) | Where-Object { $instaladas.ContainsKey($apps[$_].paquete) })
        }
        else { $idx = @(ConvertTo-Indices -Texto $sel -Max $apps.Count) }
        $idx = @($idx | Where-Object { $instaladas.ContainsKey($apps[$_].paquete) })
        if ($idx.Count -eq 0) { Write-Warn 'No elegiste ninguna app instalada.'; Start-Sleep 1; continue }

        Write-Host ''
        foreach ($n in $idx) {
            Write-Host ("   - " + (T $apps[$n].nombre)) -ForegroundColor Yellow
            if ($apps[$n].aviso) { Write-Host ("     " + (T $apps[$n].aviso)) -ForegroundColor DarkYellow }
        }
        Write-Host ''
        if (-not (Confirm-Gonix '¿Eliminar estas apps?')) { Write-Warn 'Cancelado.'; continue }

        foreach ($n in $idx) {
            $a = $apps[$n]
            try {
                if (Remove-AppxCompleto -Paquete $a.paquete) { Write-Ok (TF '{0} eliminada.' @((T $a.nombre))) }
                else { Write-Warn (TF '{0} no estaba instalada.' @((T $a.nombre))) }
                Write-Log "BLOATWARE: $($a.paquete) eliminada"
            }
            catch { Write-Fail (TF '{0}: {1}' @((T $a.nombre), $_.Exception.Message)) }
        }
        Write-Host ''
        Wait-Enter
    }
}

function Show-AppCategory {
    param($Cat)
    while ($true) {
        Write-Banner
        Write-Host (TF '   --- {0} ---' @((T $Cat.categoria))) -ForegroundColor Magenta
        Write-Host ''
        for ($i = 0; $i -lt $Cat.apps.Count; $i++) {
            Write-Host (TF '   [{0,2}] {1}' @(($i + 1), (T $Cat.apps[$i].nombre))) -ForegroundColor White
        }
        Write-Host ''
        Write-Info 'Escribí números (ej: 1,3,5-7) o T para todas. Enter o 0 para volver.'
        $sel = Read-GonixInput '   Qué instalar'
        if ([string]::IsNullOrWhiteSpace($sel) -or $sel -eq '0') { return }

        if ($sel -match '^[Tt]$') { $idx = @(0..($Cat.apps.Count - 1)) }
        else { $idx = @(ConvertTo-Indices -Texto $sel -Max $Cat.apps.Count) }
        if ($idx.Count -eq 0) { Write-Warn 'Selección inválida.'; Start-Sleep 1; continue }

        Write-Host ''
        foreach ($n in $idx) {
            $app = $Cat.apps[$n]
            Write-Host (TF '   -> {0}...' @((T $app.nombre))) -ForegroundColor DarkGray
            & winget.exe install --id $app.id -e --silent --accept-package-agreements --accept-source-agreements
            $code = $LASTEXITCODE
            if ($code -eq 0) { Write-Ok (TF '{0} instalada.' @((T $app.nombre))) }
            elseif ($code -eq -1978335135 -or $code -eq -1978335189) { Write-Info (TF '{0} ya estaba instalada (o está al día).' @((T $app.nombre))) }
            else { Write-Fail (TF '{0}: winget terminó con el código {1}.' @((T $app.nombre), $code)) }
            Write-Log "WINGET $($app.id): código $code"
        }
        Write-Host ''
        Wait-Enter
    }
}

function Show-InstalledApplications {
    Write-Host ''
    & winget.exe list
    $code = $LASTEXITCODE
    if ($code -eq 0) { Write-Ok 'Consulta de aplicaciones instaladas finalizada.' }
    else {
        Write-Fail (TF 'No se pudieron consultar las aplicaciones instaladas (código {0}).' @($code))
        Write-Log "WINGET list: código $code"
    }
    Write-Host ''
    Wait-Enter
}

function Show-AppUpdates {
    Write-Host ''
    & winget.exe upgrade
    $code = $LASTEXITCODE
    if ($code -eq 0) { Write-Ok 'Búsqueda de actualizaciones finalizada.' }
    else {
        Write-Fail (TF 'No se pudieron buscar actualizaciones (código {0}).' @($code))
        Write-Log "WINGET upgrade: código $code"
    }
    Write-Host ''
    Wait-Enter
}

function Invoke-AppUpdates {
    if (-not (Confirm-Gonix '¿Buscar e instalar las actualizaciones disponibles para todas las aplicaciones?')) {
        Write-Warn 'Actualización cancelada.'
        return
    }

    Write-Host ''
    & winget.exe upgrade --all
    $code = $LASTEXITCODE
    if ($code -eq 0) { Write-Ok 'Proceso de actualización finalizado.' }
    else {
        Write-Fail (TF 'WinGet terminó con el código {0}. Algunas aplicaciones podrían no haberse actualizado.' @($code))
        Write-Log "WINGET upgrade --all: código $code"
    }
    Write-Host ''
    Wait-Enter
}

function Update-WinGetSources {
    Write-Host ''
    & winget.exe source update
    $code = $LASTEXITCODE
    if ($code -eq 0) { Write-Ok 'Fuentes de WinGet actualizadas.' }
    else {
        Write-Fail (TF 'No se pudieron actualizar las fuentes de WinGet (código {0}).' @($code))
        Write-Log "WINGET source update: código $code"
    }
    Write-Host ''
    Wait-Enter
}

function Show-WinGetRecoveryGuide {
    Write-Banner
    Write-Host (T '   --- Recuperar WinGet ---') -ForegroundColor Magenta
    Write-Info 'WinGet forma parte de Instalador de aplicación (App Installer) de Microsoft.'
    Write-Info 'En Microsoft Store, abrí Biblioteca > Obtener actualizaciones y actualizá App Installer.'
    Write-Info 'Si WinGet abre pero no encuentra paquetes, elegí primero "Actualizar fuentes".'
    Write-Host ''
    if (Confirm-Gonix '¿Abrir la página de App Installer en Microsoft Store?') {
        try {
            Start-Process -FilePath 'ms-windows-store://pdp/?productid=9NBLGGH4NNS1' -ErrorAction Stop
            Write-Ok 'Se abrió la página de App Installer.'
        }
        catch {
            Write-Fail (TF 'No se pudo abrir Microsoft Store: {0}' @($_.Exception.Message))
            Write-Info 'Abrí Microsoft Store manualmente y buscá "Instalador de aplicación".'
            Write-Log "WINGET abrir Microsoft Store: $($_.Exception.Message)"
        }
    }
    Write-Host ''
    Wait-Enter
}

function Show-AppInstaller {
    $cats = Read-JsonArray (Join-Path $script:GonixRoot 'tweaks\apps.json')
    $wingetAvailable = [bool](Get-Command winget.exe -ErrorAction SilentlyContinue)
    $actions = @(
        'Ver aplicaciones instaladas'
        'Buscar actualizaciones'
        'Actualizar todas las aplicaciones'
        'Actualizar fuentes de WinGet'
        'Ayuda para recuperar WinGet'
    )
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Aplicaciones y actualizaciones (WinGet) ---') -ForegroundColor Magenta
        Write-Host ''
        for ($i = 0; $i -lt $cats.Count; $i++) { Write-MenuItem ($i + 1) $cats[$i].categoria }
        for ($i = 0; $i -lt $actions.Count; $i++) {
            Write-MenuItem ($cats.Count + $i + 1) $actions[$i]
        }
        if (-not $wingetAvailable) {
            Write-Host ''
            Write-Fail 'No se encontró WinGet. Usá la opción de recuperación para actualizar App Installer.'
        }
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí una opción'
        if ([string]::IsNullOrWhiteSpace($op) -or $op -eq '0') { return }
        $n = 0
        if (-not [int]::TryParse($op, [ref]$n) -or $n -lt 1 -or $n -gt ($cats.Count + $actions.Count)) {
            Write-Warn 'Opción inválida.'; Start-Sleep 1; continue
        }

        if ($n -le $cats.Count) {
            if ($wingetAvailable) { Show-AppCategory $cats[$n - 1] }
            else { Write-Fail 'Instalá o actualizá App Installer para usar WinGet.'; Wait-Enter }
            continue
        }

        switch ($n - $cats.Count) {
            1 { if ($wingetAvailable) { Show-InstalledApplications } else { Show-WinGetRecoveryGuide } }
            2 { if ($wingetAvailable) { Show-AppUpdates } else { Show-WinGetRecoveryGuide } }
            3 { if ($wingetAvailable) { Invoke-AppUpdates } else { Show-WinGetRecoveryGuide } }
            4 { if ($wingetAvailable) { Update-WinGetSources } else { Show-WinGetRecoveryGuide } }
            5 { Show-WinGetRecoveryGuide }
        }
    }
}
