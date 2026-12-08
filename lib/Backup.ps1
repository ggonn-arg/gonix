# ============================================================
#  Backup.ps1 - Historial, deshacer y punto de restauración
# ============================================================
#  Cada cambio se guarda en %ProgramData%\Gonix\historial.json con lo
#  necesario para revertirlo. Los cambios de una misma operación
#  comparten "Lote" y se deshacen juntos.
#  El historial NO se ejecuta nunca como código: el deshacer solo
#  usa acciones conocidas (registro y manejadores internos).
# ============================================================

$script:LoteActual = $null
$script:HistoryLock = $null
$script:HistorySaveFailed = $false
$script:Pendientes = New-Object System.Collections.ArrayList

function Get-HistoryPath { Join-Path (Get-DataDir) 'historial.json' }
function Get-GonixPendingRegistryPath { Join-Path (Get-DataDir) 'registro-pendiente.json' }
function Get-GonixPendingFeaturePath { Join-Path (Get-DataDir) 'funcion-pendiente.json' }
function Get-GonixPendingServicePath { Join-Path (Get-DataDir) 'servicio-pendiente.json' }
function Get-GonixPendingPowerPath { Join-Path (Get-DataDir) 'energia-pendiente.json' }
function Get-GonixPendingCoreParkingPath { Join-Path (Get-DataDir) 'core-parking-pendiente.json' }
function Get-GonixPendingDnsPath { Join-Path (Get-DataDir) 'dns-pendiente.json' }
function Get-GonixPendingWindowsUpdatePath { Join-Path (Get-DataDir) 'windows-update-pendiente.json' }

function Write-GonixProtectedJson {
    param([string]$Path, $Data)

    $bytes = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $Data -Depth 8))
    $tmp = "$Path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        $stream = [IO.File]::Open($tmp, 'CreateNew', 'Write', 'None')
        try {
            $stream.Write($bytes, 0, $bytes.Length)
            $stream.Flush($true)
        }
        finally { $stream.Dispose() }
        if (-not $script:GonixTestDataRoot) { Set-GonixProtectedAcl -Path $tmp }
        if (Test-Path -LiteralPath $Path -ErrorAction Stop) {
            if (-not (Test-GonixTrustedHistoryOwner -Path $Path)) { throw "El archivo de Gonix no es de confianza: '$Path'." }
            [IO.File]::Replace($tmp, $Path, [NullString]::Value)
        }
        else { [IO.File]::Move($tmp, $Path) }
    }
    finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
}

function Invoke-WithHistoryLock {
    param([scriptblock]$Operation)

    if ($script:HistoryLock) {
        & $Operation
        return
    }

    $lockPath = (Get-HistoryPath) + '.lock'
    if (Test-Path -LiteralPath $lockPath -ErrorAction Stop) {
        if (-not (Test-GonixTrustedHistoryOwner -Path $lockPath)) { throw 'El archivo de bloqueo del historial no es seguro.' }
    }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while (-not $script:HistoryLock) {
        try {
            $script:HistoryLock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
        }
        catch [IO.IOException] {
            $code = $_.Exception.HResult -band 0xFFFF
            if ($code -notin 32, 33 -or $timer.Elapsed.TotalSeconds -ge 10) { throw }
            Start-Sleep -Milliseconds 100
        }
    }
    try { & $Operation }
    finally {
        $script:HistoryLock.Dispose()
        $script:HistoryLock = $null
    }
}

function Start-Lote {
    [void](Resolve-GonixRegistryChange)
    Assert-GonixOptionalFeatureRecoveryComplete
    [void](Resolve-GonixManualServiceChange)
    [void](Resolve-GonixUltimatePowerPlan)
    [void](Resolve-GonixCoreParkingChange)
    [void](Resolve-GonixDnsChange)
    if ($script:HistorySaveFailed -and $script:Pendientes.Count -gt 0) { Save-History }
    $script:LoteActual = [guid]::NewGuid().ToString('N')
    $script:Pendientes.Clear()
    $script:HistorySaveFailed = $false
}

function Read-GonixRecoveryHistory {
    $path = Get-HistoryPath
    if ((Test-Path -LiteralPath $path -ErrorAction Stop) -and -not (Test-GonixTrustedHistoryOwner -Path $path)) {
        throw 'No se puede recuperar un ajuste con un historial que no es de confianza.'
    }
    Read-History
}

function Read-History {
    $p = Get-HistoryPath
    try {
        $file = [IO.File]::Open($p, 'Open', 'Read', ([IO.FileShare]'ReadWrite, Delete'))
    }
    catch [IO.FileNotFoundException] { return @() }

    try {
        if (-not (Test-GonixTrustedHistoryOwner -Path $p)) {
            Write-Warn (T 'Se ignoró el historial porque su propietario no es de confianza.')
            return @()
        }
        $reader = New-Object IO.StreamReader($file, [Text.Encoding]::UTF8)
        try { $raw = $reader.ReadToEnd() }
        finally { $reader.Dispose() }
        if ([string]::IsNullOrWhiteSpace($raw)) { return @() }

        try {
            $historial = $raw | ConvertFrom-Json -ErrorAction Stop
            foreach ($entrada in @($historial)) { Write-Output $entrada }
        }
        catch { throw "No se pudo leer el historial '$p'. Revisá el archivo antes de continuar. $($_.Exception.Message)" }
    }
    finally { $file.Dispose() }
}

function Write-History {
    param($Lista)

    Invoke-WithHistoryLock {
        $p = Get-HistoryPath
        $existing = Test-Path -LiteralPath $p -ErrorAction Stop
        if ($existing -and -not (Test-GonixTrustedHistoryOwner -Path $p)) {
            throw (T 'No se puede reemplazar el historial porque su propietario no es de confianza.')
        }

        $arr = @($Lista | Where-Object { $_ })
        if ($arr.Count -eq 0) {
            if ($existing) { Remove-Item -LiteralPath $p -Force -ErrorAction Stop }
            return
        }

        Write-GonixProtectedJson -Path $p -Data $arr
    }
}

function Start-GonixRegistryChange {
    param([string]$TweakId, $Change, $Previous, [string]$DesiredType)

    $path = Get-GonixPendingRegistryPath
    if (Test-Path -LiteralPath $path -ErrorAction Stop) { throw 'Hay un ajuste del registro pendiente de recuperación.' }
    $previousType = if ($Previous.Existe) { $Previous.Tipo } else { $DesiredType }
    $entry = [ordered]@{
        Tipo = 'registro'
        OperacionId = [guid]::NewGuid().ToString('N')
        Lote = $script:LoteActual
        Fecha = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        TweakId = $TweakId
        Ruta = $Change.ruta
        Nombre = $Change.nombre
        Existia = $Previous.Existe
        TipoValor = $previousType
        ValorAnterior = $Previous.Valor
    }
    Test-HistoryEntryMatchesCatalog -Entrada $entry
    $pending = [ordered]@{
        Version = 1
        Usuario = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
        Registro64 = [Environment]::Is64BitProcess
        Entrada = $entry
        Eliminar = [bool]$Change.eliminar
        TipoNuevo = $DesiredType
        ValorNuevo = $Change.valor
    }
    Write-GonixProtectedJson -Path $path -Data $pending
}

function Test-GonixRegistrySnapshot {
    param($Actual, [bool]$Exists, [string]$Type, $Value)
    return ($Actual.Existe -eq $Exists -and
        (-not $Exists -or ($Actual.Tipo -eq $Type -and
            (Test-RegValueEqual -Actual $Actual.Valor -Deseado $Value -Tipo $Type))))
}

function Resolve-GonixRegistryChange {
    param([switch]$ConfirmarDescarte)

    $path = Get-GonixPendingRegistryPath
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
    Invoke-WithHistoryLock {
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
        if (-not (Test-GonixTrustedHistoryOwner -Path $path)) { throw 'El registro de recuperación no es de confianza.' }
        $pending = Read-JsonObject -Ruta $path
        $entry = $pending.Entrada
        if ($pending.Version -ne 1 -or $entry.Tipo -cne 'registro' -or
            $entry.OperacionId -cnotmatch '^[0-9a-f]{32}$' -or $pending.Eliminar -isnot [bool] -or
            $pending.TipoNuevo -notin @('String','ExpandString','Binary','DWord','MultiString','QWord') -or
            $pending.Registro64 -isnot [bool]) {
            throw 'El registro de recuperación tiene un formato inválido.'
        }
        Test-HistoryEntryMatchesCatalog -Entrada $entry
        if ($pending.Registro64 -ne [Environment]::Is64BitProcess -or
            ($entry.Ruta -like 'HKCU:*' -and $pending.Usuario -cne [Security.Principal.WindowsIdentity]::GetCurrent().User.Value)) {
            throw 'Abrí Gonix con el mismo usuario y la misma arquitectura de PowerShell para recuperar el ajuste pendiente.'
        }

        $history = @(Read-GonixRecoveryHistory)
        if ($entry.OperacionId -in $history.OperacionId) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }

        $actual = Get-RegState -Ruta $entry.Ruta -Nombre $entry.Nombre -Strict
        $unchanged = Test-GonixRegistrySnapshot -Actual $actual -Exists $entry.Existia -Type $entry.TipoValor -Value $entry.ValorAnterior
        $applied = Test-GonixRegistrySnapshot -Actual $actual -Exists (-not $pending.Eliminar) -Type $pending.TipoNuevo -Value $pending.ValorNuevo
        if ($applied) {
            Write-History -Lista ($history + @($entry))
        }
        elseif (-not $unchanged) {
            $message = TF "El valor '{0}' en '{1}' cambió fuera de Gonix. Se conservó el valor actual." @($entry.Nombre, $entry.Ruta)
            if (-not $ConfirmarDescarte) { throw $message }
            Write-Warn $message
            if (-not (Confirm-Gonix '¿Descartar el registro de recuperación pendiente y conservar el valor actual?')) {
                throw $message
            }
        }
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        if ($applied) { return 'registrado' }
        if ($unchanged) { return 'sin-cambios' }
        return 'descartado'
    }
}

function Resolve-GonixOptionalFeatureChange {
    param([switch]$ConfirmarDescarte)

    $path = Get-GonixPendingFeaturePath
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
    Invoke-WithHistoryLock {
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
        if (-not (Test-GonixTrustedHistoryOwner -Path $path)) { throw 'El registro de recuperación no es de confianza.' }
        $pending = Read-JsonObject -Ruta $path
        $entry = $pending.Entrada
        if ($pending.Version -ne 1 -or $entry.Tipo -cne 'windows-feature' -or
            $entry.OperacionId -cnotmatch '^[0-9a-f]{32}$' -or
            $entry.EstadoNuevo -notin @('Enabled','Disabled') -or $entry.EstadoNuevo -eq $entry.EstadoAnterior) {
            throw 'El registro de recuperación de la función opcional tiene un formato inválido.'
        }
        Test-HistoryEntryMatchesCatalog -Entrada $entry
        $history = @(Read-GonixRecoveryHistory)
        if ($entry.OperacionId -in $history.OperacionId) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }

        $actual = [string](Get-WindowsOptionalFeature -Online -FeatureName $entry.FeatureName -ErrorAction Stop).State
        if (-not $actual) { throw "No se pudo verificar el estado de '$($entry.FeatureName)'." }
        if ($actual -in 'EnablePending', 'DisablePending') {
            Write-Warn (TF "Reiniciá Windows para completar la recuperación de '{0}'." @($entry.FeatureName))
            return 'reinicio-pendiente'
        }
        if ($actual -eq $entry.EstadoNuevo) {
            Write-History -Lista ($history + @($entry))
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }
        if ($actual -ne $entry.EstadoAnterior) {
            $message = TF "La función '{0}' está en un estado distinto al esperado. Se conservó el estado actual." @($entry.FeatureName)
            if (-not $ConfirmarDescarte) { throw $message }
            Write-Warn $message
            if (-not (Confirm-Gonix '¿Descartar el registro de recuperación de la función y conservar su estado actual?')) { throw $message }
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'descartado'
        }
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        return 'sin-cambios'
    }
}

function Assert-GonixOptionalFeatureRecoveryComplete {
    if ((Resolve-GonixOptionalFeatureChange) -eq 'reinicio-pendiente') {
        throw 'Reiniciá Windows para completar la recuperación antes de modificar el historial.'
    }
}

function Add-History {
    param([hashtable]$Datos)
    $entrada = [ordered]@{
        Lote  = $script:LoteActual
        Fecha = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    }
    foreach ($k in $Datos.Keys) { $entrada[$k] = $Datos[$k] }
    [void]$script:Pendientes.Add([pscustomobject]$entrada)
}

function Save-History {
    if ($script:Pendientes.Count -eq 0) { return }
    try {
        Invoke-WithHistoryLock {
            $todas = @(Read-History) + @($script:Pendientes.ToArray())
            Write-History -Lista $todas
            $script:Pendientes.Clear()
            $script:HistorySaveFailed = $false
        }
    }
    catch {
        $script:HistorySaveFailed = $true
        throw
    }
}

function Save-HistoryOrRollback {
    try { Save-History }
    catch {
        $saveError = $_.Exception.Message
        $failed = New-Object System.Collections.Generic.List[string]
        for ($i = $script:Pendientes.Count - 1; $i -ge 0; $i--) {
            try {
                Invoke-HistoryUndoEntry -Entrada $script:Pendientes[$i]
                $script:Pendientes.RemoveAt($i)
            }
            catch {
                $failed.Add("$($script:Pendientes[$i].TweakId): $($_.Exception.Message)")
            }
        }
        if ($failed.Count -gt 0) {
            throw "No se pudo guardar el historial ($saveError). Falló la reversión de: $($failed -join '; '). Las entradas pendientes se volverán a intentar al iniciar otro lote en esta sesión."
        }
        throw "No se pudo guardar el historial ($saveError). Se revirtieron los cambios registrados en este lote."
    }
}

# Lotes del historial, del más nuevo al más viejo
function Get-Lotes {
    $todas = @(Read-History)
    if ($todas.Count -eq 0) { return @() }
    $res = @()
    foreach ($g in @($todas | Group-Object -Property Lote)) {
        $ids = @($g.Group | ForEach-Object { $_.TweakId } | Where-Object { $_ } | Select-Object -Unique)
        $nombres = @()
        foreach ($id in $ids) {
            $t = Get-TweakById -Id $id
            if ($t) {
                $nombres += $t.nombre
            }
            else {
                $entrada = @($g.Group | Where-Object { $_.TweakId -eq $id -and $_.Nombre } | Select-Object -Last 1)
                if ($entrada.Count -gt 0) {
                    $nombreSeguro = [regex]::Replace([string]$entrada[0].Nombre, '[\x00-\x1F\x7F]', ' ')
                    $nombres += $nombreSeguro
                }
                else { $nombres += $id }
            }
        }
        
        # Forzamos a que el Lote sea un string plano, no un objeto
        $nombreLote = [string]$g.Name
        if ($nombreLote -eq "System.Object[]") { $nombreLote = "Lote sin nombre" }

        $res += [pscustomobject]@{
            Lote    = $nombreLote
            Fecha   = $g.Group[0].Fecha
            Cambios = $g.Count
            Tweaks  = $ids.Count
            Nombres = ($nombres -join ', ')
        }
    }
    return @($res | Sort-Object -Property Fecha -Descending)
}

function Test-HistoryEntryMatchesCatalog {
    param([Parameter(Mandatory = $true)]$Entrada)

    $tweakId = [string]$Entrada.TweakId
    if ([string]::IsNullOrWhiteSpace($tweakId)) { throw 'La entrada no tiene un identificador de tweak.' }

    switch ([string]$Entrada.Tipo) {
        'registro' {
            if ($tweakId -ceq 'set-time-utc') {
                $catalogMatch = [string]$Entrada.Ruta -ieq 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation' -and
                    [string]$Entrada.Nombre -ieq 'RealTimeIsUniversal'
            } else {
                $tweak = Get-TweakById -Id $tweakId
                if (-not $tweak -or $tweak.tipo -ne 'registro') { throw "Tweak de registro desconocido: '$tweakId'." }
                if ($tweak.cambiosDinamicos -eq 'nagle') {
                    $prefix = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\'
                    $ruta = [string]$Entrada.Ruta
                    $guid = if ($ruta.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
                        $ruta.Substring($prefix.Length).Trim('{}')
                    } else { '' }
                    $parsedGuid = [guid]::Empty
                    $catalogMatch = [guid]::TryParse($guid, [ref]$parsedGuid) -and
                        [string]$Entrada.Nombre -in @('TcpAckFrequency','TCPNoDelay')
                } else {
                    $cambios = @($tweak.cambios)
                    $catalogMatch = @($cambios | Where-Object {
                        [string]$_.ruta -ieq [string]$Entrada.Ruta -and
                        [string]$_.nombre -ieq [string]$Entrada.Nombre
                    }).Count -gt 0
                }
            }
            if (-not $catalogMatch) { throw "El cambio de registro de '$tweakId' no coincide con el catálogo." }
            if ($Entrada.Existia -isnot [bool]) { throw "El historial de '$tweakId' no contiene un estado anterior válido." }
            if ($Entrada.TipoValor -notin @('String','ExpandString','Binary','DWord','MultiString','QWord')) {
                throw "El historial de '$tweakId' contiene un tipo de Registro inválido."
            }
        }
        'accion' {
            $tweak = Get-TweakById -Id $tweakId
            if (-not $tweak -or $tweak.tipo -ne 'accion' -or
                [string]$Entrada.Accion -cne [string]$tweak.accion -or
                -not $script:Acciones.ContainsKey([string]$tweak.accion)) {
                throw "La acción de '$tweakId' no coincide con el catálogo."
            }
        }
        'windows-feature' {
            $featureName = [string]$Entrada.FeatureName
            $known = @((Get-GonixOptionalFeatureDefinitions).FeatureName)
            if ($tweakId -cne "windows-feature:$featureName" -or $featureName -notin $known) {
                throw "La función opcional de '$tweakId' no coincide con el catálogo."
            }
            if ([string]$Entrada.EstadoAnterior -notin @('Enabled','Disabled','DisabledWithPayloadRemoved')) {
                throw "El estado anterior de '$tweakId' no es válido."
            }
        }
        'inicio-registro' {
            $ruta = [string]$Entrada.Ruta
            $nombreValor = [string]$Entrada.NombreValor
            if (-not $nombreValor -or [string]$Entrada.Nombre -cne $nombreValor -or
                [string]$Entrada.TipoValor -notin @('String','ExpandString') -or
                -not [bool]$Entrada.Existia -or
                $tweakId -cne (Get-StartupItemId -Fuente 'registro' -Identidad "$ruta|$nombreValor")) {
                throw "La entrada Run del historial '$tweakId' no es válida."
            }
            if (-not $script:GonixTestDataRoot -and
                $ruta -notin @(
                    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
                    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
                )) {
                throw "La ruta de la entrada Run '$tweakId' no es válida."
            }
        }
        'inicio-archivo' {
            $original = [string]$Entrada.ArchivoOriginal
            $deshabilitado = [string]$Entrada.ArchivoDeshabilitado
            $extensiones = @('.lnk','.url','.bat','.cmd','.exe','.ps1','.vbs','.js')
            if (-not $original -or
                $tweakId -cne (Get-StartupItemId -Fuente 'carpeta' -Identidad $original) -or
                [IO.Path]::GetExtension($original) -notin $extensiones -or
                $deshabilitado -ine "$original.gonix-disabled") {
                throw "El archivo de inicio del historial '$tweakId' no es válido."
            }
            if ($script:GonixTestDataRoot) {
                $raizPermitida = [IO.Path]::GetFullPath($script:GonixTestDataRoot).TrimEnd('\') + '\'
            } else {
                $raizPermitida = [IO.Path]::GetFullPath([Environment]::GetFolderPath('Startup')).TrimEnd('\') + '\'
            }
            if (-not ([IO.Path]::GetFullPath($original)).StartsWith($raizPermitida, [StringComparison]::OrdinalIgnoreCase)) {
                throw "La ruta del archivo de inicio '$tweakId' está fuera de la carpeta permitida."
            }
        }
        'gpu-preferencia' {
            $exePath = [string]$Entrada.ExePath
            if (-not [IO.Path]::IsPathRooted($exePath) -or
                [IO.Path]::GetExtension($exePath) -ine '.exe' -or
                $tweakId -cne (Get-GonixGpuPreferenceId -ExePath $exePath) -or
                [string]$Entrada.Ruta -ine 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' -or
                [string]$Entrada.NombreValor -ine $exePath -or
                [string]$Entrada.TipoValor -cne 'String' -or
                [string]$Entrada.ValorNuevo -notmatch '(^|;)GpuPreference=2(;|$)' -or
                $Entrada.Existia -isnot [bool]) {
                throw "La preferencia GPU del historial '$tweakId' no es válida."
            }
            if ($Entrada.Existia -and [string]$Entrada.TipoAnterior -cne 'String') {
                throw "El tipo anterior de la preferencia GPU '$tweakId' no es válido."
            }
        }
        'tarea-programada' {
            $taskPath = [string]$Entrada.TaskPath
            $taskName = [string]$Entrada.TaskName
            if (-not $taskPath.StartsWith('\') -or $taskPath -match '[\x00-\x1F]' -or
                $taskPath -match '(^|\\)\.\.(\\|$)' -or $taskPath -match '\\Microsoft\\Windows\\' -or
                [string]::IsNullOrWhiteSpace($taskName) -or
                $taskName -match '[\\/\x00-\x1F]' -or
                [string]$Entrada.XmlHash -notmatch '^[0-9a-fA-F]{64}$' -or
                $tweakId -cne (Get-StartupItemId -Fuente 'tarea' -Identidad "$taskPath|$taskName")) {
                throw "La tarea programada del historial '$tweakId' no es válida."
            }
        }
        default { throw 'Tipo de entrada de historial no permitido.' }
    }
}

function Invoke-HistoryUndoEntry {
    param($Entrada)

    Test-HistoryEntryMatchesCatalog -Entrada $Entrada
    switch ($Entrada.Tipo) {
        'registro' {
            if ($Entrada.Existia) {
                $tipo = if ($Entrada.TipoValor) { $Entrada.TipoValor } else { 'DWord' }
                Set-RegValue -Ruta $Entrada.Ruta -Nombre $Entrada.Nombre -Valor $Entrada.ValorAnterior -Tipo $tipo
            }
            else {
                Remove-RegValue -Ruta $Entrada.Ruta -Nombre $Entrada.Nombre
            }
            $restored = Get-RegState -Ruta $Entrada.Ruta -Nombre $Entrada.Nombre -Strict
            if ($restored.Existe -ne $Entrada.Existia -or ($restored.Existe -and (
                $restored.Tipo -ne $Entrada.TipoValor -or
                -not (Test-RegValueEqual -Actual $restored.Valor -Deseado $Entrada.ValorAnterior -Tipo $Entrada.TipoValor)))) {
                throw 'El registro no confirmó la reversión.'
            }
        }
        'accion' {
            $h = $script:Acciones[$Entrada.Accion]
            if (-not $h) { throw "Acción desconocida: $($Entrada.Accion)" }
            $sb = $h.Undo
            [void](& $sb $Entrada.Datos)
        }
        'inicio-registro' {
            if (-not $Entrada.Existia) { throw 'El historial no contiene el valor original de inicio.' }
            if ((Get-RegState -Ruta $Entrada.Ruta -Nombre $Entrada.NombreValor).Existe) {
                $nombreSeguro = [regex]::Replace([string]$Entrada.Nombre, '[\x00-\x1F\x7F]', ' ')
                throw "La entrada '$nombreSeguro' ya existe; no se sobrescribió."
            }
            Set-RegValue -Ruta $Entrada.Ruta -Nombre $Entrada.NombreValor `
                -Valor $Entrada.ValorAnterior -Tipo $Entrada.TipoValor
        }
        'inicio-archivo' {
            if (-not (Test-Path -LiteralPath $Entrada.ArchivoDeshabilitado)) {
                throw "No se encontró el elemento deshabilitado: $($Entrada.ArchivoDeshabilitado)"
            }
            if (Test-Path -LiteralPath $Entrada.ArchivoOriginal) {
                throw "Ya existe un elemento en la ubicación original: $($Entrada.ArchivoOriginal)"
            }
            Move-Item -LiteralPath $Entrada.ArchivoDeshabilitado `
                -Destination $Entrada.ArchivoOriginal -ErrorAction Stop
        }
        'gpu-preferencia' {
            $current = Get-RegState -Ruta $Entrada.Ruta -Nombre $Entrada.NombreValor
            if (-not $current.Existe -or
                -not (Test-RegValueEqual -Actual $current.Valor -Deseado $Entrada.ValorNuevo -Tipo 'String')) {
                throw 'La preferencia de GPU cambió desde que Gonix la configuró; no se sobrescribió.'
            }
            if ($Entrada.Existia) {
                Set-RegValue -Ruta $Entrada.Ruta -Nombre $Entrada.NombreValor `
                    -Valor $Entrada.ValorAnterior -Tipo $Entrada.TipoAnterior
            }
            else {
                Remove-RegValue -Ruta $Entrada.Ruta -Nombre $Entrada.NombreValor
            }
        }
        'tarea-programada' {
            $task = Get-ScheduledTask -TaskName $Entrada.TaskName -TaskPath $Entrada.TaskPath -ErrorAction Stop
            $xml = Export-ScheduledTask -TaskName $Entrada.TaskName -TaskPath $Entrada.TaskPath -ErrorAction Stop
            $hash = Get-GonixSha256Text -Text ([string]$xml)
            if ($hash -cne [string]$Entrada.XmlHash -or [string]$task.State -ne 'Disabled') {
                throw 'La tarea cambió o ya no está deshabilitada; no se modificó.'
            }
            Enable-ScheduledTask -TaskName $Entrada.TaskName -TaskPath $Entrada.TaskPath -ErrorAction Stop | Out-Null
        }
        'windows-feature' {
            Restore-GonixOptionalFeatureState -FeatureName $Entrada.FeatureName -State $Entrada.EstadoAnterior
        }
        default { throw 'Entrada de historial inválida (sin tipo).' }
    }
}

function Undo-Tweak {
    param([string]$TweakId)

    Invoke-WithHistoryLock {
        [void](Resolve-GonixRegistryChange)
        Assert-GonixOptionalFeatureRecoveryComplete
        [void](Resolve-GonixManualServiceChange)
        [void](Resolve-GonixUltimatePowerPlan)
        [void](Resolve-GonixCoreParkingChange)
        [void](Resolve-GonixDnsChange)
        $todas = @(Read-History)
        $ultimoCandidato = $null
        foreach ($entrada in $todas) {
            if ($entrada.TweakId -eq $TweakId) { $ultimoCandidato = $entrada }
        }
        if (-not $ultimoCandidato) {
            return [pscustomobject]@{ Ok = 0; Fallos = 0; Total = 0 }
        }

        $lote = [string]$ultimoCandidato.Lote
        $indices = New-Object System.Collections.Generic.List[int]
        for ($i = 0; $i -lt $todas.Count; $i++) {
            if ($todas[$i].TweakId -eq $TweakId -and [string]$todas[$i].Lote -eq $lote) {
                $indices.Add($i)
            }
        }

        $revertidos = @{}
        $fallos = 0
        for ($i = $indices.Count - 1; $i -ge 0; $i--) {
            $indice = $indices[$i]
            $entrada = $todas[$indice]
            try {
                Invoke-HistoryUndoEntry -Entrada $entrada
                $revertidos[$indice] = $true
            }
            catch {
                $fallos++
                Write-Fail (TF "No se pudo desactivar '{0}': {1}" @($TweakId, $_.Exception.Message))
                Write-Log ('TOGGLE FALLO {0}: {1}' -f $TweakId, $_.Exception.Message)
            }
        }

        $resto = @()
        for ($i = 0; $i -lt $todas.Count; $i++) {
            if (-not $revertidos.ContainsKey($i)) { $resto += $todas[$i] }
        }
        Write-History -Lista $resto
        $ok = $indices.Count - $fallos
        Write-Log "TOGGLE $TweakId : $ok ok, $fallos con error"
        return [pscustomobject]@{ Ok = $ok; Fallos = $fallos; Total = $indices.Count }
    }

}

function Undo-Lote {
    [CmdletBinding(DefaultParameterSetName = 'Batch')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Batch')][string]$Lote,
        [Parameter(Mandatory, ParameterSetName = 'All')][switch]$All
    )

    Invoke-WithHistoryLock {
        [void](Resolve-GonixRegistryChange)
        Assert-GonixOptionalFeatureRecoveryComplete
        [void](Resolve-GonixManualServiceChange)
        [void](Resolve-GonixUltimatePowerPlan)
        [void](Resolve-GonixCoreParkingChange)
        [void](Resolve-GonixDnsChange)
        $todas = @(Read-History)
        $resto = New-Object System.Collections.Generic.List[object]
        $ok = 0
        $fallos = 0

        for ($i = $todas.Count - 1; $i -ge 0; $i--) {
            $entrada = $todas[$i]
            if ((-not $All -and $entrada.Lote -ne $Lote) -or ($All -and $fallos -gt 0)) {
                $resto.Add($entrada)
                continue
            }
            try {
                Invoke-HistoryUndoEntry -Entrada $entrada
                $ok++
            }
            catch {
                $resto.Add($entrada)
                $fallos++
                Write-Fail (TF "No se pudo revertir '{0}': {1}" @($entrada.TweakId, $_.Exception.Message))
                Write-Log "UNDO FALLO $($entrada.TweakId): $($_.Exception.Message)"
            }
        }

        if ($ok -gt 0) {
            $resto.Reverse()
            Write-History -Lista $resto
        }
        Write-Log "UNDO lote $Lote : $ok ok, $fallos con error"
        $total = if ($All) { $todas.Count } else { $ok + $fallos }
        return [pscustomobject]@{ Ok = $ok; Fallos = $fallos; Total = $total }
    }
}

# ---------- Punto de restauración ----------
function New-GonixRestorePoint {
    Write-Info 'Creando punto de restauración (puede tardar unos segundos)...'
    for ($intento = 1; $intento -le 2; $intento++) {
        try {
            $description = 'Gonix - ' + [guid]::NewGuid().ToString('N')
            Checkpoint-Computer -Description $description `
                -RestorePointType MODIFY_SETTINGS `
                -WarningVariable aviso -WarningAction SilentlyContinue -ErrorAction Stop
            if ($aviso) {
                Write-Warn (TF 'No se creó: {0}' @($aviso -join ' '))
                Write-Info '(Windows permite un punto de restauración cada 24 horas.)'
                return $false
            }
            $checkpoint = Get-ComputerRestorePoint -ErrorAction Stop |
                Where-Object Description -eq $description | Select-Object -First 1
            if (-not $checkpoint) {
                Write-Warn 'Windows no confirmó la creación del punto de restauración.'
                return $false
            }
            Write-Ok 'Punto de restauración creado.'
            Write-Log 'Punto de restauración creado'
            return $true
        }
        catch {
            if ($intento -eq 1) {
                Write-Warn 'No se pudo crear. Puede que la Protección del sistema esté desactivada.'
                if (Confirm-Gonix (TF '¿Activarla en {0} y reintentar?' @($env:SystemDrive))) {
                    try { Enable-ComputerRestore -Drive "$($env:SystemDrive)\" -ErrorAction Stop }
                    catch { Write-Fail (TF 'No se pudo activar: {0}' @($_.Exception.Message)); return $false }
                    continue
                }
            }
            else { Write-Fail (TF 'Falló: {0}' @($_.Exception.Message)) }
            return $false
        }
    }
    return $false
}

function Show-RestorePointMenu {
    Write-Banner
    Write-Host (T '   --- Punto de restauración ---') -ForegroundColor Magenta
    Write-Host ''
    [void](New-GonixRestorePoint)
    Write-Host ''
    Wait-Enter
}
