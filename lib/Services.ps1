function Set-ServiceTweak {
    param([string]$Nombre, [int]$Start, $Tweak)

    if ($Start -eq 3 -and $Tweak) {
        return (Invoke-GonixJournaledManualService -Nombre $Nombre -Tweak $Tweak)
    }

    $antes = Get-ServiceStartup $Nombre
    if (-not $antes) { throw "El servicio $Nombre no existe en este equipo." }
    $datos = @{ Servicio = $Nombre; Start = $antes.Start; Delayed = $antes.Delayed; EstadoAnterior = $null }

    if ($Start -eq 4) {
        $datos.EstadoAnterior = [string](Get-Service -Name $Nombre -ErrorAction Stop).Status
        if ($datos.EstadoAnterior -notin 'Stopped', 'Running', 'Paused') {
            throw "El servicio '$Nombre' está en estado '$($datos.EstadoAnterior)'."
        }
    }

    Set-ServiceStartup -Nombre $Nombre -Start $Start
    if ($datos.EstadoAnterior -in 'Running', 'Paused') {
        try { Stop-Service -Name $Nombre -ErrorAction Stop }
        catch {
            $fallo = $_.Exception.Message
            try { Restore-ServiceTweak -Datos $datos }
            catch { throw "No se pudo detener '$Nombre' ($fallo) ni recuperar su estado anterior ($($_.Exception.Message))." }
            throw "No se pudo detener '$Nombre': $fallo"
        }
    }
    return $datos
}

function Test-GonixManualServiceEntry {
    param($Entry)
    if ($Entry.Tipo -cne 'accion' -or $Entry.OperacionId -cnotmatch '^[0-9a-f]{32}$' -or
        $Entry.Datos.Start -notin 2, 4 -or $Entry.Datos.Delayed -isnot [bool] -or $Entry.Datos.EstadoAnterior) {
        throw 'El registro de recuperación del servicio tiene un formato inválido.'
    }
    Test-HistoryEntryMatchesCatalog -Entrada $Entry
    $handler = $script:Acciones[$Entry.Accion]
    if (-not $handler.ServicioManual -or $Entry.Datos.Servicio -cne $handler.ServicioManual) {
        throw 'El servicio pendiente de recuperación no coincide con el catálogo.'
    }
}

function Resolve-GonixManualServiceChange {
    param([switch]$ConfirmarDescarte)
    $path = Get-GonixPendingServicePath
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
    Invoke-WithHistoryLock {
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
        if (-not (Test-GonixTrustedHistoryOwner -Path $path)) { throw 'El registro de recuperación no es de confianza.' }
        $pending = Read-JsonObject -Ruta $path
        if ($pending.Version -ne 1) { throw 'El registro de recuperación del servicio tiene una versión desconocida.' }
        $entry = $pending.Entrada
        Test-GonixManualServiceEntry -Entry $entry
        $history = @(Read-GonixRecoveryHistory)
        if ($entry.OperacionId -in $history.OperacionId) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }
        $actual = Get-ServiceStartup -Nombre $entry.Datos.Servicio
        if ($actual -and $actual.Start -eq 3) {
            Write-History -Lista ($history + @($entry))
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }
        if ($actual -and $actual.Start -eq $entry.Datos.Start -and $actual.Delayed -eq $entry.Datos.Delayed) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'sin-cambios'
        }
        $message = TF "El servicio '{0}' está en un estado distinto al esperado. Se conservó el estado actual." @($entry.Datos.Servicio)
        if (-not $ConfirmarDescarte) { throw $message }
        Write-Warn $message
        if (-not (Confirm-Gonix '¿Descartar el registro de recuperación del servicio y conservar su estado actual?')) { throw $message }
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        return 'descartado'
    }
}

function Invoke-GonixJournaledManualService {
    param([string]$Nombre, $Tweak)
    Invoke-WithHistoryLock {
        [void](Resolve-GonixManualServiceChange)
        $before = Get-ServiceStartup -Nombre $Nombre
        if (-not $before) { throw "El servicio $Nombre no existe en este equipo." }
        if ($before.Start -eq 3) { return @{ HistorialGuardado = $true } }
        Save-HistoryOrRollback
        $entry = @{
            Tipo = 'accion'
            OperacionId = [guid]::NewGuid().ToString('N')
            Lote = $script:LoteActual
            Fecha = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
            TweakId = $Tweak.id
            Accion = $Tweak.accion
            Datos = @{ Servicio = $Nombre; Start = $before.Start; Delayed = $before.Delayed }
        }
        Test-GonixManualServiceEntry -Entry $entry
        $path = Get-GonixPendingServicePath
        Write-GonixProtectedJson -Path $path -Data @{ Version = 1; Entrada = $entry }
        try {
            $actual = Get-ServiceStartup -Nombre $Nombre
            if (-not $actual -or $actual.Start -ne $before.Start -or $actual.Delayed -ne $before.Delayed) {
                throw "El modo de inicio de '$Nombre' cambió antes de aplicar el ajuste."
            }
        }
        catch {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            throw
        }
        $confirmed = $null
        try { Set-ServiceStartup -Nombre $Nombre -Start 3 }
        finally { $confirmed = Resolve-GonixManualServiceChange }
        if ($confirmed -cne 'registrado') { throw "Windows no confirmó el inicio manual de '$Nombre'." }
        return @{ HistorialGuardado = $true }
    }
}

function Restore-ServiceTweak {
    param($Datos)

    Set-ServiceStartup -Nombre $Datos.Servicio -Start ([int]$Datos.Start) -Delayed ([bool]$Datos.Delayed)
    $estadoAnterior = [string]$Datos.EstadoAnterior
    if ($estadoAnterior -notin 'Running', 'Paused') { return }

    $estadoActual = (Get-Service -Name $Datos.Servicio -ErrorAction Stop).Status
    if ($estadoActual -eq $estadoAnterior) { return }
    if ($estadoActual -eq 'Stopped') { Start-Service -Name $Datos.Servicio -ErrorAction Stop }
    if ($estadoAnterior -eq 'Paused') { Suspend-Service -Name $Datos.Servicio -ErrorAction Stop }
    elseif ($estadoActual -eq 'Paused') { Resume-Service -Name $Datos.Servicio -ErrorAction Stop }
}

function Test-ServiceTweak {
    param([string]$Nombre, [int]$Start)
    $s = Get-ServiceStartup $Nombre
    if (-not $s) { return $null }
    return ($s.Start -eq $Start)
}

function Test-GonixServiceCondition {
    param([ValidateSet('always','no-printers','not-retail-demo-running','location-blocked','not-insider','ssd-present')]
        [string]$Condition)

    switch ($Condition) {
        'always' { return $true }
        'no-printers' {
            $printers = @(Get-CimInstance -ClassName Win32_Printer -ErrorAction Stop)
            return ($printers.Count -eq 0)
        }
        'not-retail-demo-running' {
            $service = Get-Service -Name 'RetailDemo' -ErrorAction Stop
            return ([string]$service.Status -ne 'Running')
        }
        'location-blocked' {
            $policy = Get-RegState 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors' 'DisableLocation'
            if ($policy.Existe -and [int]$policy.Valor -eq 1) { return $true }
            foreach ($path in @(
                'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location',
                'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location'
            )) {
                $consent = Get-RegState $path 'Value'
                if ($consent.Existe -and [string]$consent.Valor -eq 'Deny') { return $true }
            }
            return $false
        }
        'not-insider' {
            $insiderPath = 'HKLM:\SOFTWARE\Microsoft\WindowsSelfHost\Applicability'
            return -not (Test-Path -LiteralPath $insiderPath)
        }
        'ssd-present' {
            $disks = @(Get-CimInstance -Namespace 'root\Microsoft\Windows\Storage' `
                -ClassName MSFT_PhysicalDisk -ErrorAction Stop)
            return (@($disks | Where-Object {
                ([string]$_.MediaType -eq 'SSD') -or
                ($_.MediaType -and [int]$_.MediaType -eq 4)
            }).Count -gt 0)
        }
    }
}

function Test-GonixManualService {
    param([string]$Nombre, [string]$Condition)
    $state = Get-ServiceStartup $Nombre
    if (-not $state -or $state.Start -eq 4) { return $null }
    if (-not (Test-GonixServiceCondition -Condition $Condition)) { return $null }
    return ($state.Start -eq 3)
}

function Set-GonixManualService {
    param([string]$Nombre, [string]$Condition, [string]$SkipMessage, $Tweak)
    $state = Get-ServiceStartup $Nombre
    if (-not $state) {
        return @{ NoAplicable = $true; Mensaje = (TF 'El servicio {0} no está disponible en este equipo.' @($Nombre)) }
    }
    if ($state.Start -eq 4) {
        return @{ NoAplicable = $true; Mensaje = (TF 'El servicio {0} ya está deshabilitado; no se habilitó.' @($Nombre)) }
    }
    if (-not (Test-GonixServiceCondition -Condition $Condition)) {
        return @{ NoAplicable = $true; Mensaje = (T $SkipMessage) }
    }
    return (Set-ServiceTweak -Nombre $Nombre -Start 3 -Tweak $Tweak)
}
