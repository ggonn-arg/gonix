function Set-ServiceTweak {
    param([string]$Nombre, [int]$Start)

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
    param([string]$Nombre, [string]$Condition, [string]$SkipMessage)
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
    return (Set-ServiceTweak -Nombre $Nombre -Start 3)
}
