# ============================================================
#  Core.ps1 - Motor de tweaks, perfiles y acciones internas
# ============================================================
#  Los tweaks viven en tweaks\*.json (única fuente de verdad):
#   - tipo "registro": lista de cambios {ruta, nombre, valor, tipoValor}
#                      o {ruta, nombre, eliminar:true}
#   - tipo "accion"  : nombre de un manejador de $script:Acciones
#  Los menús se generan solos a partir del campo "categoria".
# ============================================================

. (Join-Path $PSScriptRoot 'Diagnostics.ps1')
. (Join-Path $PSScriptRoot 'Startup.ps1')
. (Join-Path $PSScriptRoot 'Network.ps1')
. (Join-Path $PSScriptRoot 'Services.ps1')
. (Join-Path $PSScriptRoot 'Power.ps1')

$script:Tweaks         = @()
$script:TweakIndex     = @{}
$script:Perfiles       = @()
$script:InfoSistema    = ''
$script:InfoGPU        = ''
$script:InfoPlaca      = ''
$script:InfoAlmacenamiento = ''
$script:BuildWindows   = 0
$script:PuntoOfrecido  = $false
$script:ProtegeRyzenX3DDualCcd = $false
$script:EsPortatil = $false

# ------------------------------------------------------------
#  Carga inicial
# ------------------------------------------------------------
function Initialize-Gonix {
    Initialize-GonixLocalization
    $script:Tweaks = @()
    $script:TweakIndex = @{}
    $script:ProtegeRyzenX3DDualCcd = $false
    $script:EsPortatil = $false

    foreach ($f in 'privacidad', 'sistema', 'rendimiento', 'avanzado') {
        $p = Join-Path $script:GonixRoot "tweaks\$f.json"
        if (-not (Test-Path -LiteralPath $p)) { Write-Warn (TF 'Falta tweaks\{0}.json' @($f)); continue }
        try {
            $items = @(Read-JsonArray $p)
        }
        catch {
            Write-Fail (TF 'Error al leer tweaks\{0}.json: {1}' @($f, $_.Exception.Message))
            continue
        }
        foreach ($t in $items) {
            if (-not $t.id) { Write-Warn (TF "Tweak sin 'id' en tweaks\{0}.json" @($f)); continue }
            if ($script:TweakIndex.ContainsKey($t.id)) { Write-Warn (TF 'Id de tweak duplicado: {0}' @($t.id)); continue }
            if ($t.tipo -eq 'accion' -and -not $script:Acciones.ContainsKey($t.accion)) {
                Write-Warn (TF "El tweak '{0}' usa una acción inexistente: {1}" @($t.id, $t.accion)); continue
            }
            $script:TweakIndex[$t.id] = $t
            $script:Tweaks += $t
        }
    }

    # Perfiles (orden fijo para los conocidos, después cualquier otro .json)
    $script:Perfiles = @()
    $orden = 'recomendado', 'gaming', 'gaming-avanzado', 'oficina', 'notebook', 'privacidad-total'
    $archivos = @(Get-ChildItem -LiteralPath (Join-Path $script:GonixRoot 'profiles') -Filter *.json -ErrorAction SilentlyContinue)
    $archivos = @($archivos | Sort-Object { $i = [array]::IndexOf($orden, $_.BaseName); if ($i -lt 0) { 99 } else { $i } }, Name)
    foreach ($a in $archivos) {
        try {
            $pf = Read-JsonObject $a.FullName
            if ($pf.nombre -isnot [string] -or [string]::IsNullOrWhiteSpace($pf.nombre) -or
                $pf.descripcion -isnot [string] -or [string]::IsNullOrWhiteSpace($pf.descripcion) -or
                $pf.tweaks -isnot [array] -or $pf.tweaks.Count -eq 0) {
                throw 'El perfil debe tener nombre, descripción y una lista de ajustes.'
            }
            $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            foreach ($id in $pf.tweaks) {
                if ($id -isnot [string] -or -not $script:TweakIndex.ContainsKey($id) -or -not $seen.Add($id)) {
                    throw "El perfil contiene un ajuste desconocido o duplicado: '$id'."
                }
            }
            $pf | Add-Member -NotePropertyName GonixId -NotePropertyValue $a.BaseName -Force
            $script:Perfiles += $pf
        }
        catch { Write-Warn (TF 'No se pudo leer el perfil {0}: {1}' @($a.Name, $_.Exception.Message)) }
    }
    Apply-GonixCatalogLocalization

    # Info del sistema (se calcula una sola vez)
    try {
        $os  = Get-CimInstance Win32_OperatingSystem
        $cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
        $script:ProtegeRyzenX3DDualCcd = $cpu -match '(?i)\bRyzen\s+9\s+(7900|7950|9900|9950)X3D\b'
        $ram = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
        $script:InfoSistema = TF '{0} (compilación {1}) | CPU: {2} | RAM: {3} GB' @($os.Caption, $os.BuildNumber, $cpu, $ram)
        $script:BuildWindows = [int]$os.BuildNumber
    }
    catch {
        $script:InfoSistema = 'No se pudo leer la información del sistema'
        $script:BuildWindows = 0
    }

    try {
        $gpuNames = @(Get-CimInstance Win32_VideoController -ErrorAction Stop |
            Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_.Name) } |
            ForEach-Object { ([string]$_.Name).Trim() } |
            Select-Object -Unique)
        $script:InfoGPU = if ($gpuNames.Count -gt 0) { $gpuNames -join ', ' } else { T 'No detectada' }
    }
    catch {
        $script:InfoGPU = T 'No disponible'
    }

    try {
        $computerSystem = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop |
            Select-Object -First 1
        $script:EsPortatil = [int]$computerSystem.PCSystemType -eq 2
    }
    catch {
        Write-Warn (TF 'No se pudo leer un dato: {0}' @($_.Exception.Message))
    }

    $componentes = Get-GonixHardwareParts
    $script:InfoPlaca = $componentes.Placa
    $script:InfoAlmacenamiento = $componentes.Almacenamiento
}

function Apply-GonixCatalogLocalization {
    foreach ($tweak in $script:Tweaks) {
        if (-not ($tweak.PSObject.Properties.Name -contains 'GonixNombreOriginal')) {
            $tweak | Add-Member -NotePropertyName GonixNombreOriginal -NotePropertyValue $tweak.nombre
            $tweak | Add-Member -NotePropertyName GonixDescripcionOriginal -NotePropertyValue $tweak.descripcion
        }
        $traduccion = Get-GonixLocalizedCatalogEntry -Kind tweaks -Id $tweak.id
        $tweak.nombre = if ($traduccion -and $traduccion.nombre) { $traduccion.nombre } else { $tweak.GonixNombreOriginal }
        $tweak.descripcion = if ($traduccion -and $traduccion.descripcion) { $traduccion.descripcion } else { $tweak.GonixDescripcionOriginal }
    }

    foreach ($perfil in $script:Perfiles) {
        if (-not ($perfil.PSObject.Properties.Name -contains 'GonixNombreOriginal')) {
            $perfil | Add-Member -NotePropertyName GonixNombreOriginal -NotePropertyValue $perfil.nombre
            $perfil | Add-Member -NotePropertyName GonixDescripcionOriginal -NotePropertyValue $perfil.descripcion
        }
        $traduccion = Get-GonixLocalizedCatalogEntry -Kind profiles -Id $perfil.GonixId
        $perfil.nombre = if ($traduccion -and $traduccion.nombre) { $traduccion.nombre } else { $perfil.GonixNombreOriginal }
        $perfil.descripcion = if ($traduccion -and $traduccion.descripcion) { $traduccion.descripcion } else { $perfil.GonixDescripcionOriginal }
    }
}

function Get-TweakById { param([string]$Id) return $script:TweakIndex[$Id] }

function Get-TweaksByCategory {
    param([string]$Categoria)
    return @($script:Tweaks | Where-Object { $_.categoria -eq $Categoria })
}

function Get-RiskColor {
    param($T)
    switch ($T.riesgo) { 'alto' { 'Red' } 'medio' { 'Yellow' } default { 'White' } }
}

function Get-RiskSuffix {
    param($T)
    $risk = switch ($T.riesgo) {
        'alto' { TF '  (riesgo {0})' @((T 'alto')) }
        'medio' { TF '  (riesgo {0})' @((T 'medio')) }
        default { '' }
    }
    if ($T.experimental) {
        return ($risk + (TF '  ({0})' @((T 'experimental'))))
    }
    return $risk
}

# ------------------------------------------------------------
#  Cambios dinámicos (dependen del equipo)
# ------------------------------------------------------------
function Get-TweakChanges {
    param($Tweak)
    if ($Tweak.cambiosDinamicos -eq 'nagle') { return @(Get-NagleChanges) }
    if ($Tweak.cambios) { return @($Tweak.cambios) }
    return @()
}

# ------------------------------------------------------------
#  Acciones internas (con su "deshacer")
#  Apply devuelve un hashtable con lo necesario para revertir.
# ------------------------------------------------------------
$script:Acciones = @{

    'hibernacion-off' = @{
        Test  = { (Get-RegState 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled').Valor -eq 0 }
        Apply = {
            $prev = (Get-RegState 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled').Valor
            & powercfg.exe -h off
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            return @{ Habilitada = [int]$prev }
        }
        Undo  = {
            param($d)
            if ([int]$d.Habilitada -eq 1) {
                & powercfg.exe -h on
                if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            }
        }
        Reset = {
            & powercfg.exe -h on
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
        }
    }

    'dns-cloudflare' = @{
        Test  = {
            $ads = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
            if ($ads.Count -eq 0) { return $null }
            foreach ($a in $ads) {
                $dns = @((Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4).ServerAddresses)
                if (($dns -join ',') -ne '1.1.1.1,1.0.0.1') { return $false }
            }
            return $true
        }
        Apply = {
            $ads = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
            if ($ads.Count -eq 0) { throw 'No hay adaptadores de red físicos activos.' }
            $guardado = @()
            try {
                foreach ($a in $ads) {
                    $prev = @((Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4).ServerAddresses)
                    $guardado += @{ Alias = $a.Name; Anterior = $prev }
                    Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses @('1.1.1.1', '1.0.0.1') -ErrorAction Stop
                }
                Clear-DnsClientCache -ErrorAction Stop
                return @{ Adaptadores = $guardado }
            }
            catch {
                $errorAplicacion = $_.Exception.Message
                $erroresRestauracion = @()
                for ($i = $guardado.Count - 1; $i -ge 0; $i--) {
                    $adaptador = $guardado[$i]
                    try {
                        if ($adaptador.Anterior.Count -gt 0) {
                            Set-DnsClientServerAddress -InterfaceAlias $adaptador.Alias -ServerAddresses $adaptador.Anterior -ErrorAction Stop
                        }
                        else {
                            Set-DnsClientServerAddress -InterfaceAlias $adaptador.Alias -ResetServerAddresses -ErrorAction Stop
                        }
                    }
                    catch {
                        $erroresRestauracion += "$($adaptador.Alias): $($_.Exception.Message)"
                    }
                }
                try { Clear-DnsClientCache -ErrorAction Stop }
                catch { $erroresRestauracion += "Caché DNS: $($_.Exception.Message)" }

                if ($erroresRestauracion.Count -gt 0) {
                    throw "No se pudo aplicar DNS ($errorAplicacion) y falló parte de la restauración: $($erroresRestauracion -join '; ')"
                }
                throw $errorAplicacion
            }
        }
        Undo  = {
            param($d)
            foreach ($a in @($d.Adaptadores)) {
                $prev = @($a.Anterior)
                if ($prev.Count -gt 0) { Set-DnsClientServerAddress -InterfaceAlias $a.Alias -ServerAddresses $prev -ErrorAction Stop }
                else { Set-DnsClientServerAddress -InterfaceAlias $a.Alias -ResetServerAddresses -ErrorAction Stop }
            }
            Clear-DnsClientCache
        }
        Reset = {
            $adaptadores = @(Get-NetAdapter -Physical -ErrorAction Stop)
            if ($adaptadores.Count -eq 0) { throw 'No hay adaptadores de red físicos para restablecer.' }
            foreach ($a in $adaptadores) {
                Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ResetServerAddresses -ErrorAction Stop
            }
            Clear-DnsClientCache
        }
    }

    'diagtrack-off' = @{
        Test  = { Test-ServiceTweak -Nombre 'DiagTrack' -Start 4 }
        Apply = { Set-ServiceTweak -Nombre 'DiagTrack' -Start 4 }
        Undo  = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = {
            Set-ServiceStartup -Nombre 'DiagTrack' -Start 2 -Delayed $true
            Start-Service -Name 'DiagTrack' -ErrorAction Stop
        }
    }

    'maps-manual' = @{
        Test  = {
            $s = Get-ServiceStartup 'MapsBroker'
            if (-not $s) { return $null }
            if ($s.Start -eq 3) { return $null }
            return $false
        }
        Apply = { Set-ServiceTweak -Nombre 'MapsBroker' -Start 3 }
        Undo  = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = { Set-ServiceStartup -Nombre 'MapsBroker' -Start 3 }
    }

    'spooler-manual-no-printers' = @{
        Test = { Test-GonixManualService -Nombre 'Spooler' -Condition 'no-printers' }
        Apply = {
            Set-GonixManualService -Nombre 'Spooler' -Condition 'no-printers' `
                -SkipMessage 'Se conservó Spooler porque se detectó una impresora.'
        }
        Undo = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = { Set-ServiceStartup -Nombre 'Spooler' -Start 3 }
    }

    'fax-manual' = @{
        Test = { Test-GonixManualService -Nombre 'Fax' -Condition 'always' }
        Apply = {
            Set-GonixManualService -Nombre 'Fax' -Condition 'always' `
                -SkipMessage 'Se conservó Fax porque no se pudo comprobar el servicio.'
        }
        Undo = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = { Set-ServiceStartup -Nombre 'Fax' -Start 3 }
    }

    'retaildemo-manual' = @{
        Test = { Test-GonixManualService -Nombre 'RetailDemo' -Condition 'not-retail-demo-running' }
        Apply = {
            Set-GonixManualService -Nombre 'RetailDemo' -Condition 'not-retail-demo-running' `
                -SkipMessage 'Se conservó RetailDemo porque está en ejecución.'
        }
        Undo = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = { Set-ServiceStartup -Nombre 'RetailDemo' -Start 3 }
    }

    'location-service-manual' = @{
        Test = { Test-GonixManualService -Nombre 'lfsvc' -Condition 'location-blocked' }
        Apply = {
            Set-GonixManualService -Nombre 'lfsvc' -Condition 'location-blocked' `
                -SkipMessage 'Se conservó lfsvc porque la ubicación no está bloqueada.'
        }
        Undo = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = { Set-ServiceStartup -Nombre 'lfsvc' -Start 3 }
    }

    'insider-service-manual' = @{
        Test = { Test-GonixManualService -Nombre 'wisvc' -Condition 'not-insider' }
        Apply = {
            Set-GonixManualService -Nombre 'wisvc' -Condition 'not-insider' `
                -SkipMessage 'Se conservó wisvc porque el equipo está registrado en Windows Insider.'
        }
        Undo = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = { Set-ServiceStartup -Nombre 'wisvc' -Start 3 }
    }

    'sysmain-manual-ssd' = @{
        Test = { Test-GonixManualService -Nombre 'SysMain' -Condition 'ssd-present' }
        Apply = {
            Set-GonixManualService -Nombre 'SysMain' -Condition 'ssd-present' `
                -SkipMessage 'Se conservó SysMain porque no se detectó un SSD.'
        }
        Undo = { param($d) Restore-ServiceTweak -Datos $d }
        Reset = { Set-ServiceStartup -Nombre 'SysMain' -Start 2 }
    }

    # Solo con corriente (AC). El valor por defecto de Windows es 1 (suspensión habilitada).
    'usb-suspend-off' = @{
        Apply = {
            $esquema = Get-ActiveSchemeGuid
            $ruta = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$esquema\2a737441-1930-4402-8d77-b2bebba308a3\48e6b7a6-50f5-4782-a5d4-53bb8f07e226"
            $prev = Get-RegState $ruta 'ACSettingIndex'
            $valorAnterior = 0
            if ($prev.Existe) { $valorAnterior = [int]$prev.Valor }

            & powercfg.exe -setacvalueindex $esquema 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            try {
                & powercfg.exe -setactive $esquema
                if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            }
            catch {
                if ($prev.Existe) {
                    & powercfg.exe -setacvalueindex $esquema 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 $valorAnterior
                    if ($LASTEXITCODE -ne 0) { throw "No se pudo activar el plan ni restaurar el valor anterior del ahorro USB." }
                }
                else {
                    Remove-RegValue -Ruta $ruta -Nombre 'ACSettingIndex'
                }
                throw
            }
            return @{ Esquema = $esquema; Tenia = [bool]$prev.Existe; Anterior = $valorAnterior }
        }
        Undo  = {
            param($d)
            $esquema = if ($d.Esquema) { [string]$d.Esquema } else { Get-ActiveSchemeGuid }
            $teniaValor = if ($d -is [System.Collections.IDictionary]) {
                $d.Contains('Tenia')
            } else {
                [bool]$d.PSObject.Properties['Tenia']
            }
            if ($teniaValor) {
                if ([bool]$d.Tenia) {
                    $anterior = [int]$d.Anterior
                    & powercfg.exe -setacvalueindex $esquema 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 $anterior
                    if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
                }
                else {
                    $ruta = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$esquema\2a737441-1930-4402-8d77-b2bebba308a3\48e6b7a6-50f5-4782-a5d4-53bb8f07e226"
                    Remove-RegValue -Ruta $ruta -Nombre 'ACSettingIndex'
                }
            }
            else {
                & powercfg.exe -setacvalueindex $esquema 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1
                if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            }
            & powercfg.exe -setactive $esquema
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
        }
        Reset = {
            & powercfg.exe -setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            & powercfg.exe -setactive SCHEME_CURRENT
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
        }
    }

    # -duplicatescheme crea un plan NUEVO con GUID propio: hay que leerlo de la salida.
    'plan-ultimate' = @{
        Apply = {
            $anterior = Get-ActiveSchemeGuid
            $salida = (& powercfg.exe -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61) -join ' '
            if ($salida -match '([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})') { $nuevo = $Matches[1] }
            else { throw 'Este equipo no permite el plan Máximo rendimiento (¿Modern Standby?).' }
            & powercfg.exe -setactive $nuevo
            if ($LASTEXITCODE -ne 0) { throw "No se pudo activar el plan nuevo (código $LASTEXITCODE)." }
            return @{ Anterior = $anterior; Nuevo = $nuevo }
        }
        Undo  = {
            param($d)
            $planes = @(Get-PowerSchemeGuids)
            $anterior = [string]$d.Anterior
            if ($planes -notcontains $anterior) {
                $anterior = Get-ActiveSchemeGuid
                Write-Warn (T 'El plan anterior ya no existe; se conserva el plan activo.')
            }
            $activo = Get-ActiveSchemeGuid
            if ($activo -ine $anterior) {
                & powercfg.exe -setactive $anterior
                if ($LASTEXITCODE -ne 0) { throw "No se pudo reactivar el plan anterior (código $LASTEXITCODE)." }
            }
            if ($planes -contains [string]$d.Nuevo -and [string]$d.Nuevo -ine $anterior) {
                & powercfg.exe -delete $d.Nuevo
                if ($LASTEXITCODE -ne 0) { throw "No se pudo borrar el plan duplicado (código $LASTEXITCODE)." }
            }
        }
        Reset = {
            & powercfg.exe -setactive SCHEME_BALANCED
            if ($LASTEXITCODE -ne 0) { throw "No se pudo activar el plan Equilibrado (código $LASTEXITCODE)." }
            Write-Warn 'Se activó Equilibrado; sin historial no se puede identificar ni borrar con seguridad el plan duplicado.'
        }
    }

    'core-parking-off' = @{
        Test  = {
            try {
                $esquema = Get-ActiveSchemeGuid
                if (-not (Get-CoreParkingAvailability $esquema).Disponible) { return $null }
                $s = Get-RegState (Get-CoreParkingPath $esquema) 'ACSettingIndex'
                return ($s.Existe -and [int]$s.Valor -eq 100)
            } catch { return $null }
        }
        Apply = {
            $esq  = Get-ActiveSchemeGuid
            $disponibilidad = Get-CoreParkingAvailability $esq
            if (-not $disponibilidad.Disponible) {
                $detalle = if ($disponibilidad.Mensaje) { " $($disponibilidad.Mensaje)" } else { '' }
                return @{
                    NoAplicable = $true
                    Mensaje = "El plan de energía no expone Core Parking (código $($disponibilidad.Codigo)); se omitió.$detalle"
                }
            }
            $prev = Get-RegState (Get-CoreParkingPath $esq) 'ACSettingIndex'
            & powercfg.exe -setacvalueindex $esq 54533251-82be-4824-96c1-47b62ac9cc27 0cc5b647-c1df-4d3c-a8a1-4a6abb9d02ba 100
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            & powercfg.exe -setactive $esq
            if ($LASTEXITCODE -ne 0) {
                $codigoActivacion = $LASTEXITCODE
                try {
                    if ($prev.Existe) {
                        & powercfg.exe -setacvalueindex $esq 54533251-82be-4824-96c1-47b62ac9cc27 0cc5b647-c1df-4d3c-a8a1-4a6abb9d02ba ([int]$prev.Valor)
                        if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE al restaurar el valor anterior." }
                    }
                    else {
                        Remove-RegValue -Ruta (Get-CoreParkingPath $esq) -Nombre 'ACSettingIndex'
                    }
                }
                catch {
                    throw "No se pudo activar el plan (código $codigoActivacion) ni restaurar Core Parking: $($_.Exception.Message)"
                }
                throw "No se pudo activar el plan de energía (código $codigoActivacion); se restauró Core Parking."
            }
            $valorPrev = 0
            if ($prev.Existe) { $valorPrev = [int]$prev.Valor }
            return @{ Esquema = $esq; Tenia = [bool]$prev.Existe; Anterior = $valorPrev }
        }
        Undo  = {
            param($d)
            if ($d.Tenia) {
                & powercfg.exe -setacvalueindex $d.Esquema 54533251-82be-4824-96c1-47b62ac9cc27 0cc5b647-c1df-4d3c-a8a1-4a6abb9d02ba ([int]$d.Anterior)
                if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
            }
            else {
                # No había valor propio: se borra el override y el plan vuelve a su valor por defecto
                Remove-RegValue -Ruta (Get-CoreParkingPath $d.Esquema) -Nombre 'ACSettingIndex'
            }
            & powercfg.exe -setactive $d.Esquema
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE al reactivar el plan." }
        }
        Reset = {
            $esquema = Get-ActiveSchemeGuid
            $ruta = Get-CoreParkingPath $esquema
            if ((Get-RegState $ruta 'ACSettingIndex').Existe) {
                Remove-ItemProperty -LiteralPath $ruta -Name 'ACSettingIndex' -Force -ErrorAction Stop
            }
            & powercfg.exe -setactive $esquema
            if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE" }
        }
    }
}

# ------------------------------------------------------------
#  Estado, detalle y aplicación
# ------------------------------------------------------------
# Devuelve $true (aplicado), $false (pendiente) o $null (no se puede saber)
function Test-TweakApplied {
    param($Tweak)
    try {
        if ($Tweak.tipo -eq 'accion') {
            $h = $script:Acciones[$Tweak.accion]
            if (-not $h -or -not $h.Test) { return $null }
            $sb = $h.Test
            return (& $sb)
        }
        $cambios = @(Get-TweakChanges $Tweak)
        if ($cambios.Count -eq 0) { return $null }
        $estadoDesconocido = $false
        foreach ($c in $cambios) {
            $s = Get-RegState $c.ruta $c.nombre -Strict
            if ($c.eliminar) {
                if ($s.Existe) { return $false }
                $estadoDesconocido = $true
                continue
            }
            if (-not $s.Existe) { return $false }
            $tipo = if ($c.tipoValor) { $c.tipoValor } else { 'DWord' }
            if ($s.Tipo -ne $tipo) { return $false }
            if (-not (Test-RegValueEqual $s.Valor $c.valor $tipo)) { return $false }
        }
        if ($estadoDesconocido) { return $null }
        return $true
    }
    catch { return $null }
}

function Get-TweakAppliedState {
    param($Tweak)

    $estado = Test-TweakApplied -Tweak $Tweak
    if ($null -eq $estado) {
        $historial = @(Read-History | Where-Object { $_.TweakId -eq $Tweak.id })
        if ($historial.Count -gt 0) { return $true }
    }
    return $estado
}

function Get-GonixRevertedTweaks {
    $history = @(Read-History)
    $ids = @($history | ForEach-Object { [string]$_.TweakId } | Where-Object { $_ } | Select-Object -Unique)
    $reverted = New-Object System.Collections.ArrayList
    foreach ($id in $ids) {
        if (-not $script:TweakIndex.ContainsKey($id)) { continue }
        $tweak = $script:TweakIndex[$id]
        if ((Test-TweakApplied -Tweak $tweak) -ne $false) { continue }
        $lastEntry = $history | Where-Object { $_.TweakId -eq $id } | Select-Object -Last 1
        [void]$reverted.Add([pscustomobject]@{
            Id = $id
            Nombre = $tweak.nombre
            Fecha = if ($lastEntry) { [string]$lastEntry.Fecha } else { '' }
        })
    }
    return @($reverted.ToArray())
}

function Read-GonixConfig {
    param([Parameter(Mandatory = $true)][string]$Path)

    $config = Read-JsonObject $Path
    $allowedProperties = @('schemaVersion', 'exportedAt', 'language', 'tweaks')
    $unknownProperties = @($config.PSObject.Properties.Name | Where-Object { $_ -notin $allowedProperties })
    if ($unknownProperties.Count -gt 0) {
        throw "El archivo contiene campos de configuración desconocidos: $($unknownProperties -join ', ')."
    }
    if (($config.schemaVersion -isnot [int] -and $config.schemaVersion -isnot [long]) -or
        $config.schemaVersion -ne 1 -or
        @($config.PSObject.Properties.Name | Where-Object { $_ -in @('schemaVersion','language','tweaks') }).Count -ne 3) {
        throw 'El esquema de configuración no es compatible.'
    }
    if ($config.language -isnot [string] -or @((Get-GonixLanguages).Code) -notcontains $config.language) {
        throw "El idioma de configuración no está soportado: '$($config.language)'."
    }
    if ($config.tweaks -isnot [array]) { throw 'El campo tweaks debe ser una lista.' }

    $ids = @($config.tweaks | ForEach-Object {
        if ($_ -isnot [string] -or [string]::IsNullOrWhiteSpace($_)) {
            throw 'La configuración contiene un identificador de tweak inválido.'
        }
        [string]$_
    })
    if (@($ids | Select-Object -Unique).Count -ne $ids.Count) {
        throw 'La configuración contiene identificadores de tweak duplicados.'
    }
    foreach ($id in $ids) {
        if (-not $script:TweakIndex.ContainsKey($id)) {
            throw "La configuración menciona un tweak que no está en este catálogo: '$id'."
        }
    }
    return [pscustomobject]@{
        SchemaVersion = 1
        Language = [string]$config.language
        Tweaks = $ids
    }
}

function Export-GonixConfig {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [AllowEmptyCollection()][string[]]$Ids
    )

    $fullPath = [IO.Path]::GetFullPath($Path)
    if (Test-Path -LiteralPath $fullPath) { throw "El archivo ya existe y no se sobrescribió: $fullPath" }
    $directory = [IO.Path]::GetDirectoryName($fullPath)
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        throw "No existe la carpeta de destino: $directory"
    }
    if ($PSBoundParameters.ContainsKey('Ids')) {
        foreach ($id in $Ids) {
            if (-not $id -or -not $script:TweakIndex.ContainsKey($id)) { throw "Ajuste desconocido: '$id'." }
        }
        $configIds = @($Ids | Select-Object -Unique)
    }
    else {
        $configIds = @($script:Tweaks | Where-Object {
            (Test-TweakApplied -Tweak $_) -eq $true
        } | ForEach-Object { [string]$_.id } | Sort-Object -Unique)
    }
    $config = [ordered]@{
        schemaVersion = 1
        exportedAt = (Get-Date).ToString('o')
        language = [string]$script:GonixLanguageCode
        tweaks = $configIds
    }
    $json = ConvertTo-Json -InputObject $config -Depth 4
    $encoding = [System.Text.UTF8Encoding]::new($false)
    $stream = [System.IO.File]::Open($fullPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $writer = [System.IO.StreamWriter]::new($stream, $encoding)
        try { $writer.Write($json); $writer.Flush() }
        finally { $writer.Dispose() }
    }
    catch {
        if (Test-Path -LiteralPath $fullPath) { Remove-Item -LiteralPath $fullPath -Force -ErrorAction SilentlyContinue }
        throw
    }
    return [pscustomobject]@{ Path = $fullPath; Tweaks = $configIds.Count }
}

function Invoke-GonixConfigImport {
    param([Parameter(Mandatory = $true)][string]$Path, [switch]$NonInteractive)

    $config = Read-GonixConfig -Path $Path
    if ($NonInteractive -and @($config.Tweaks | Where-Object { $script:TweakIndex[$_].riesgo -eq 'alto' }).Count) {
        throw 'La importación no interactiva admite ajustes de riesgo bajo o medio.'
    }
    Write-Info (TF 'El archivo contiene {0} ajustes y el idioma {1}.' @($config.Tweaks.Count, $config.Language))
    Write-Info 'La importación agrega los ajustes seleccionados; no desactiva los que ya estén activos y no figuren en el archivo.'
    if ($config.Tweaks.Count -gt 0) {
        Write-Host ''
        foreach ($id in $config.Tweaks) {
            Write-Host (TF ' - {0}' @((T $script:TweakIndex[$id].nombre))) -ForegroundColor Gray
        }
    }
    if (-not $NonInteractive -and -not (Confirm-Gonix '¿Importar esta configuración?')) { return $false }

    if ($config.Tweaks.Count -gt 0) {
        Invoke-TweakSet -Ids $config.Tweaks -Titulo (T 'Importar configuración') `
            -Descripcion (T 'Aplicar los ajustes incluidos en un archivo de configuración validado.') -Preconfirmed -NonInteractive:$NonInteractive
        $notApplied = @($config.Tweaks | Where-Object {
            (Get-TweakAppliedState $script:TweakIndex[$_]) -ne $true
        })
        if ($notApplied.Count -gt 0) {
            Write-Warn (TF 'No se completó la importación de estos ajustes: {0}' @($notApplied -join ', '))
            return $false
        }
    }
    Set-GonixLanguage -LanguageCode $config.Language
    Apply-GonixCatalogLocalization
    Write-Ok 'Configuración importada.'
    return $true
}

function Invoke-TweakResetToDefault {
    param($Tweak)

    if ($Tweak.tipo -eq 'accion') {
        $h = $script:Acciones[$Tweak.accion]
        if (-not $h -or -not $h.Reset) {
            throw "No hay un restablecimiento predeterminado definido para '$($Tweak.id)'."
        }
        $sb = $h.Reset
        [void](& $sb)
    }
    else {
        $cambios = if ($Tweak.cambiosDinamicos -eq 'nagle') {
            @(Get-NagleResetChanges)
        }
        else {
            @(Get-TweakChanges $Tweak)
        }
        if ($cambios.Count -eq 0) { throw 'No se encontraron valores para restablecer.' }

        foreach ($c in $cambios) {
            if ($c.eliminar) {
                if (-not $c.restablecer) {
                    throw "No se puede reconstruir el valor eliminado de '$($Tweak.id)' sin historial."
                }
                if ($c.restablecer.validarExiste) {
                    $archivo = [Environment]::ExpandEnvironmentVariables([string]$c.restablecer.validarExiste)
                    if (-not (Test-Path -LiteralPath $archivo)) {
                        throw "No se encontró el archivo necesario para restablecer '$($Tweak.id)': $archivo"
                    }
                }
                $tipo = if ($c.restablecer.tipoValor) { $c.restablecer.tipoValor } else { 'String' }
                $valor = [Environment]::ExpandEnvironmentVariables([string]$c.restablecer.valor)
                Set-RegValue -Ruta $c.ruta -Nombre $c.nombre -Valor $valor -Tipo $tipo
            }
            elseif ((Get-RegState $c.ruta $c.nombre).Existe) {
                Remove-ItemProperty -LiteralPath $c.ruta -Name $c.nombre -Force -ErrorAction Stop
            }
        }
    }

    Write-Log "RESTABLECER DEFAULT $($Tweak.id)"
}

function Show-TweakDetail {
    param($T)
    Write-Host ''
    Write-Host ("   " + (T $T.nombre)) -ForegroundColor Cyan
    Write-Host ("   " + (T $T.descripcion)) -ForegroundColor Gray
    Write-Host (TF '   Riesgo: {0}' @((T $T.riesgo))) -ForegroundColor (Get-RiskColor $T)
    if ($T.requiere -eq 'reinicio') { Write-Host (T '   Requiere reiniciar.') -ForegroundColor DarkGray }
    elseif ($T.requiere -eq 'sesion') { Write-Host (T '   Requiere cerrar sesión y volver a entrar.') -ForegroundColor DarkGray }
    Write-Host ''
    if ($T.tipo -eq 'accion') {
        Write-Host (T '   Ejecuta una acción interna de Gonix (se guarda lo necesario para deshacerla).') -ForegroundColor DarkGray
    }
    else {
        foreach ($c in @(Get-TweakChanges $T)) {
            $s = Get-RegState $c.ruta $c.nombre
            $actual = if ($s.Existe) { $s.Valor } else { '(no existe)' }
            $nuevo  = if ($c.eliminar) { '(se elimina)' } else { $c.valor }
            Write-Host "   $($c.ruta)" -ForegroundColor DarkGray
            Write-Host "     $($c.nombre):  $actual  ->  $nuevo" -ForegroundColor DarkGray
        }
    }
    Write-Host ''
}

function Get-GonixTweakRestriction {
    param($Tweak)
    if ($script:ProtegeRyzenX3DDualCcd -and
        $Tweak.id -in @('ultimate-performance-plan', 'disable-core-parking')) {
        return (T 'No se aplicó energía máxima ni se desactivó Core Parking en un Ryzen 9 X3D de dos CCD.')
    }
    if ($script:EsPortatil -and
        $Tweak.id -in @('ultimate-performance-plan', 'disable-core-parking')) {
        return (T 'No se aplicó Máximo rendimiento ni Core Parking en una notebook.')
    }
}

function Invoke-TweakApply {
    param($Tweak)
    $res = [pscustomobject]@{ Id = $Tweak.id; Nombre = $Tweak.nombre; Estado = 'ok'; Mensaje = '' }
    if (-not $script:TweakIndex.ContainsKey([string]$Tweak.id)) {
        $script:TweakIndex[[string]$Tweak.id] = $Tweak
    }
    $restriction = Get-GonixTweakRestriction $Tweak
    if ($restriction) {
        $res.Estado = 'omitido'
        $res.Mensaje = $restriction
        Write-Warn $res.Mensaje
        Write-Log ("APLICAR {0}: omitido. {1}" -f $Tweak.id, $restriction)
        return $res
    }
    try {
        if ($Tweak.tipo -eq 'accion') {
            $h = $script:Acciones[$Tweak.accion]
            if (-not $h) { throw "Acción interna desconocida: $($Tweak.accion)" }
            $sb = $h.Apply
            $datos = @(& $sb) | Where-Object { $_ -is [hashtable] } | Select-Object -Last 1
            if ($datos -and $datos.NoAplicable) {
                $res.Estado = 'omitido'
                $res.Mensaje = [string]$datos.Mensaje
            }
            else {
                Add-History @{ Tipo = 'accion'; TweakId = $Tweak.id; Accion = $Tweak.accion; Datos = $datos }
            }
        }
        else {
            $cambios = @(Get-TweakChanges $Tweak)
            if ($cambios.Count -eq 0) { throw 'No hay nada para modificar en este equipo (por ejemplo, sin adaptador de red activo).' }
            $hechos = 0; $fallos = 0; $ultimoError = ''
            foreach ($c in $cambios) {
                try {
                    $s = Get-RegState $c.ruta $c.nombre -Strict
                    if ($c.eliminar) {
                        if ($s.Existe) {
                            Remove-ItemProperty -LiteralPath $c.ruta -Name $c.nombre -Force -ErrorAction Stop
                            Add-History @{ Tipo = 'registro'; TweakId = $Tweak.id; Ruta = $c.ruta; Nombre = $c.nombre
                                           Existia = $true; ValorAnterior = $s.Valor; TipoValor = $s.Tipo }
                            if ((Get-RegState $c.ruta $c.nombre -Strict).Existe) {
                                throw 'El valor sigue presente después de eliminarlo.'
                            }
                        }
                    }
                    else {
                        $tipo = if ($c.tipoValor) { $c.tipoValor } else { 'DWord' }
                        if ($s.Existe -and $s.Tipo -eq $tipo -and
                            (Test-RegValueEqual -Actual $s.Valor -Deseado $c.valor -Tipo $tipo)) {
                            $hechos++
                            continue
                        }
                        Set-RegValue -Ruta $c.ruta -Nombre $c.nombre -Valor $c.valor -Tipo $tipo
                        $tipoPrev = if ($s.Existe) { $s.Tipo } else { $tipo }
                        Add-History @{ Tipo = 'registro'; TweakId = $Tweak.id; Ruta = $c.ruta; Nombre = $c.nombre
                                       Existia = $s.Existe; ValorAnterior = $s.Valor; TipoValor = $tipoPrev }
                        $written = Get-RegState $c.ruta $c.nombre -Strict
                        if (-not $written.Existe -or $written.Tipo -ne $tipo -or
                            -not (Test-RegValueEqual -Actual $written.Valor -Deseado $c.valor -Tipo $tipo)) {
                            throw 'El registro no confirmó el valor escrito.'
                        }
                    }
                    $hechos++
                }
                catch {
                    $fallos++
                    $ultimoError = '{0}\{1}: {2}' -f $c.ruta, $c.nombre, $_.Exception.Message
                }
            }
            if ($fallos -gt 0 -and $hechos -eq 0) { throw $ultimoError }
            if ($fallos -gt 0) {
                $res.Estado = 'parcial'
                $res.Mensaje = "$fallos de $($cambios.Count) cambios no se pudieron aplicar ($ultimoError)"
            }
        }
    }
    catch {
        $res.Estado = 'error'
        $res.Mensaje = $_.Exception.Message
    }
    Write-Log ("APLICAR {0}: {1} {2}" -f $Tweak.id, $res.Estado, $res.Mensaje)
    return $res
}

# Punto único de entrada para aplicar uno o varios tweaks (menús, perfiles, "aplicar todos")
function Invoke-TweakSet {
    param(
        [string[]]$Ids,
        [string]$Titulo = '',
        [string]$Descripcion = '',
        [switch]$Alternar,
        [switch]$Preconfirmed,
        [switch]$NonInteractive
    )

    $tweaks = @()
    foreach ($id in $Ids) {
        $t = Get-TweakById $id
        if ($t -and $tweaks.id -notcontains $t.id) { $tweaks += $t }
        elseif (-not $t) { Write-Warn (TF 'Tweak desconocido: {0}' @($id)) }
    }
    if ($tweaks.Count -eq 0) { Write-Warn 'No hay nada para aplicar.'; return }

    Write-Host ''
    if ($Titulo)      { Write-Host ("   === " + (T $Titulo) + " ===") -ForegroundColor Cyan }
    if ($Descripcion) { Write-Host ("   " + (T $Descripcion)) -ForegroundColor Gray }
    Write-Host ''

    $pendientes = @()
    $aplicados = @()
    $sinHistorial = @()
    $historialActual = if ($Alternar) { @(Read-History) } else { @() }
    $cancelado = $false
    foreach ($t in $tweaks) {
        $estado = Get-TweakAppliedState $t
        if ($Alternar -and $null -eq $estado) {
            $decision = (Read-GonixInput (TF "   Estado desconocido para '{0}'. [A] aplicar / [R] restablecer valor predeterminado / Enter cancelar" @($t.nombre))).Trim().ToUpperInvariant()
            if ($decision -eq 'R') {
                $aplicados += $t
                $sinHistorial += $t
                Write-Host (TF '   [restablecer] {0}' @($t.nombre)) -ForegroundColor Yellow
            }
            elseif ($decision -eq 'A') {
                $pendientes += $t
                Write-Host (TF '   [  aplicar  ] {0}{1}' @($t.nombre, (T (Get-RiskSuffix $t)))) -ForegroundColor (Get-RiskColor $t)
            }
            else {
                Write-Warn 'Operación cancelada.'
                $cancelado = $true
                break
            }
        }
        elseif ($estado -eq $true) {
            if ($Alternar) {
                $aplicados += $t
                $hayHistorial = @($historialActual | Where-Object { $_.TweakId -eq $t.id }).Count -gt 0
                if (-not $hayHistorial) {
                    $sinHistorial += $t
                    Write-Host (TF '   [restablecer] {0}' @($t.nombre)) -ForegroundColor Yellow
                }
                else {
                    Write-Host (TF '   [desactivar] {0}' @($t.nombre)) -ForegroundColor Yellow
                }
            }
            else {
                Write-Host (TF '   [ya aplicado] {0}' @($t.nombre)) -ForegroundColor DarkGray
            }
        }
        else {
            $pendientes += $t
            Write-Host (TF '   [  aplicar  ] {0}{1}' @($t.nombre, (T (Get-RiskSuffix $t)))) -ForegroundColor (Get-RiskColor $t)
        }
    }
    if ($cancelado) { return }
    Write-Host ''
    if ($pendientes.Count -eq 0 -and $aplicados.Count -eq 0) { Write-Ok 'Todo esto ya estaba aplicado.'; return }

    if ($sinHistorial.Count -gt 0) {
        Write-Warn 'Sin historial, se usarán los valores predeterminados documentados de Windows; no se recuperarán personalizaciones anteriores.'
    }

    $hayAlto = @($pendientes | Where-Object { $_.riesgo -eq 'alto' }).Count -gt 0
    if ($hayAlto) {
        if ($NonInteractive) { throw 'El lote contiene cambios de riesgo alto que requieren confirmación interactiva.' }
        $fraseConsentimiento = Get-GonixConsentPhrase
        Write-Warn (TF 'Incluye ajustes de RIESGO ALTO que pueden causar inestabilidad, calor o consumo excesivo. Para continuar, escribí {0}.' @($fraseConsentimiento))
        $c = Read-GonixInput (TF '   Escribí {0} para continuar (Enter para cancelar)' @($fraseConsentimiento))
        if (-not (Test-GonixConsentResponse $c)) { Write-Warn 'Cancelado.'; return }
    }
    else {
        $pregunta = if ($sinHistorial.Count -gt 0) {
            $conHistorial = $aplicados.Count - $sinHistorial.Count
            TF '¿Aplicar {0}, desactivar {1} y restablecer {2} al valor predeterminado?' @($pendientes.Count, $conHistorial, $sinHistorial.Count)
        }
        elseif ($aplicados.Count -gt 0) {
            TF '¿Aplicar {0} y desactivar {1} tweak(s)?' @($pendientes.Count, $aplicados.Count)
        }
        else {
            TF '¿Aplicar {0} cambio(s)?' @($pendientes.Count)
        }
        if (-not $Preconfirmed -and -not (Confirm-Gonix $pregunta)) { Write-Warn 'Cancelado.'; return }
    }

    if (-not $NonInteractive -and $pendientes.Count -gt 0 -and -not $script:PuntoOfrecido -and ($pendientes.Count -ge 3 -or $hayAlto)) {
        $script:PuntoOfrecido = $true
        if (Confirm-Gonix '¿Crear antes un punto de restauración? (recomendado)') {
            if (-not (New-GonixRestorePoint)) {
                if (-not (Confirm-Gonix '¿Continuar igual sin punto de restauración?')) { Write-Warn 'Cancelado.'; return }
            }
        }
    }

    Write-Host ''
    foreach ($t in $aplicados) {
        if ($sinHistorial.id -contains $t.id) {
            try {
                Invoke-TweakResetToDefault -Tweak $t
                Write-Ok (TF '{0} restablecido al valor predeterminado de Windows.' @($t.nombre))
            }
            catch {
                Write-Fail (TF '{0}: {1}' @($t.nombre, $_.Exception.Message))
                Write-Log "RESTABLECER DEFAULT FALLO $($t.id): $($_.Exception.Message)"
            }
        }
        else {
            $r = Undo-Tweak -TweakId $t.id
            if ($r.Total -eq 0) {
                try {
                    Invoke-TweakResetToDefault -Tweak $t
                    Write-Ok (TF '{0} restablecido al valor predeterminado de Windows.' @($t.nombre))
                }
                catch {
                    Write-Fail (TF '{0}: {1}' @($t.nombre, $_.Exception.Message))
                    Write-Log "RESTABLECER DEFAULT FALLO $($t.id): $($_.Exception.Message)"
                }
            }
            elseif ($r.Fallos -gt 0) {
                Write-Warn (TF '{0}: se revirtieron {1} de {2} cambios.' @($t.nombre, $r.Ok, $r.Total))
            }
            else {
                Write-Ok (TF '{0} desactivado; se restauró su estado anterior.' @($t.nombre))
            }
        }
    }

    Invoke-WithHistoryLock {
        $resultados = @()
        if ($pendientes.Count -gt 0) {
            Start-Lote
            try {
                foreach ($t in $pendientes) {
                    $r = @(Invoke-TweakApply $t) | Select-Object -Last 1
                    $resultados += $r
                    switch ($r.Estado) {
                        'ok'      { Write-Ok $t.nombre }
                        'parcial' { Write-Warn (TF '{0}: {1}' @($t.nombre, $r.Mensaje)) }
                        'omitido' { Write-Info (TF '{0}: {1}' @($t.nombre, $r.Mensaje)) }
                        default   { Write-Fail (TF '{0}: {1}' @($t.nombre, $r.Mensaje)) }
                    }
                }
            }
            finally { Save-HistoryOrRollback }
        }

        if ($pendientes.Count -gt 0) {
            $aplicadosOk = @($resultados | Where-Object { $_.Estado -eq 'ok' })
            $parciales = @($resultados | Where-Object { $_.Estado -eq 'parcial' })
            $omitidos = @($resultados | Where-Object { $_.Estado -eq 'omitido' })
            $errores = @($resultados | Where-Object { $_.Estado -eq 'error' })
            Write-Host ''
            Write-Host ('   ' + (TF 'Resultado: {0} aplicado(s), {1} parcial(es), {2} omitido(s), {3} con error.' @($aplicadosOk.Count, $parciales.Count, $omitidos.Count, $errores.Count))) -ForegroundColor White

            $idsOk = @(@($aplicadosOk + $parciales) | ForEach-Object { $_.Id })
            $reqs = @($pendientes | Where-Object { $idsOk -contains $_.id } | ForEach-Object { $_.requiere })
            if ($reqs -contains 'reinicio') { Write-Warn 'Reiniciá la PC para que todo tome efecto.' }
            elseif ($reqs -contains 'sesion') { Write-Warn 'Cerrá sesión y volvé a entrar para ver todos los cambios.' }
            if ($idsOk.Count -gt 0) { Write-Info 'Podés revertirlo desde "Historial y deshacer".' }
        }
    }
}
