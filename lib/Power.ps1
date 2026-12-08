function Get-CoreParkingPath {
    param([string]$Esquema)
    "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$Esquema\$script:GonixCoreParkingGroup\$script:GonixCoreParkingSetting"
}

$script:GonixCoreParkingGroup = '54533251-82be-4824-96c1-47b60b740d00'
$script:GonixCoreParkingSetting = '0cc5b647-c1df-4637-891a-dec35c318583'

function Test-GonixUltimatePowerPlanHistory {
    param($Entry)
    Test-HistoryEntryMatchesCatalog -Entrada $Entry
    $previous = [guid]::Empty
    $duplicate = [guid]::Empty
    if ($Entry.Tipo -cne 'accion' -or $Entry.Accion -cne 'plan-ultimate' -or
        $Entry.OperacionId -cnotmatch '^[0-9a-f]{32}$' -or
        -not [guid]::TryParseExact([string]$Entry.Datos.Anterior, 'D', [ref]$previous) -or
        -not [guid]::TryParseExact([string]$Entry.Datos.Nuevo, 'D', [ref]$duplicate) -or
        $previous -eq [guid]::Empty -or $duplicate -eq [guid]::Empty -or $previous -eq $duplicate) {
        throw 'El registro de recuperación del plan de energía tiene un formato inválido.'
    }
}

function Resolve-GonixUltimatePowerPlan {
    $path = Get-GonixPendingPowerPath
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
    Invoke-WithHistoryLock {
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
        if (-not (Test-GonixTrustedHistoryOwner -Path $path)) { throw 'El registro de recuperación no es de confianza.' }
        $pending = Read-JsonObject -Ruta $path
        if ($pending.Version -ne 1) { throw 'El registro de recuperación de energía tiene una versión desconocida.' }
        $entry = $pending.Entrada
        Test-GonixUltimatePowerPlanHistory -Entry $entry
        $history = @(Read-GonixRecoveryHistory)
        if ($entry.OperacionId -in $history.OperacionId) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }

        if (@(Get-PowerSchemeGuids) -notcontains $entry.Datos.Nuevo) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'sin-cambios'
        }
        # A duplicate can be undone even if activation did not finish.
        Write-History -Lista ($history + @($entry))
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        return 'registrado'
    }
}

function Invoke-GonixUltimatePowerPlan {
    param($Tweak)

    Invoke-WithHistoryLock {
        [void](Resolve-GonixUltimatePowerPlan)
        Save-HistoryOrRollback
        $previous = Get-ActiveSchemeGuid
        $duplicate = [guid]::NewGuid().ToString('D')
        if (@(Get-PowerSchemeGuids) -contains $duplicate) { throw 'Ya existe un plan con el identificador generado.' }
        $entry = @{
            Tipo = 'accion'
            OperacionId = [guid]::NewGuid().ToString('N')
            Lote = $script:LoteActual
            Fecha = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
            TweakId = $Tweak.id
            Accion = $Tweak.accion
            Datos = @{ Anterior = $previous; Nuevo = $duplicate }
        }
        Test-GonixUltimatePowerPlanHistory -Entry $entry
        Write-GonixProtectedJson -Path (Get-GonixPendingPowerPath) -Data @{ Version = 1; Entrada = $entry }
        try {
            & powercfg.exe -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 $duplicate | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'Este equipo no permite el plan Máximo rendimiento (¿Modern Standby?).' }
            if ((Get-ActiveSchemeGuid) -ine $previous) {
                throw 'El plan activo cambió durante la operación. Se conservó el plan activo.'
            }
            & powercfg.exe -setactive $duplicate | Out-Null
            if ($LASTEXITCODE -ne 0 -or (Get-ActiveSchemeGuid) -ine $duplicate) {
                throw 'Windows no confirmó la activación del plan nuevo.'
            }
        }
        finally { $confirmed = Resolve-GonixUltimatePowerPlan }
        if ($confirmed -cne 'registrado') { throw 'Windows no confirmó la creación del plan nuevo.' }
        return @{ HistorialGuardado = $true }
    }
}

function Get-CoreParkingAvailability {
    param([string]$Esquema)
    $ErrorActionPreference = 'Continue'
    $salida = @(& powercfg.exe /qh $Esquema $script:GonixCoreParkingGroup 2>&1)
    $codigo = $LASTEXITCODE
    [pscustomobject]@{
        Disponible = ($codigo -eq 0 -and [bool]($salida -match $script:GonixCoreParkingSetting))
        Codigo = $codigo
        Mensaje = if ($codigo -ne 0) { ($salida | Out-String).Trim() } else { '' }
    }
}

function Test-GonixCoreParkingHistory {
    param($Data)
    $scheme = [guid]::Empty
    if (-not [guid]::TryParseExact([string]$Data.Esquema, 'D', [ref]$scheme) -or $scheme -eq [guid]::Empty -or
        $Data.Tenia -isnot [bool] -or $Data.Anterior -isnot [ValueType] -or
        [string]$Data.Anterior -cnotmatch '^(?:[0-9]{1,2}|100)$' -or (-not $Data.Tenia -and $Data.Anterior -ne 0)) {
        throw 'El estado anterior de Core Parking tiene un formato inválido.'
    }
}

function Set-GonixCoreParkingAcValue {
    param([guid]$Scheme, [int]$Value)
    & powercfg.exe -setacvalueindex $Scheme.ToString('D') $script:GonixCoreParkingGroup $script:GonixCoreParkingSetting $Value | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE al cambiar Core Parking." }
}

function Update-GonixCoreParkingActiveScheme {
    param([string]$Scheme)
    if ((Get-ActiveSchemeGuid) -ine $Scheme) { return }
    & powercfg.exe -setactive $Scheme | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE al reactivar el plan." }
}

function Restore-GonixCoreParking {
    param($Data)
    Test-GonixCoreParkingHistory $Data
    if (@(Get-PowerSchemeGuids) -notcontains $Data.Esquema) { return }
    if ($null -eq $Data.Ajuste) {
        $legacyPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$($Data.Esquema)\54533251-82be-4824-96c1-47b62ac9cc27\0cc5b647-c1df-4d3c-a8a1-4a6abb9d02ba"
        if (Test-Path -LiteralPath $legacyPath -ErrorAction Stop) {
            throw 'El historial apunta al identificador anterior de Core Parking. Se conservó el valor actual.'
        }
        return
    }
    if ($Data.Ajuste -cne 'CPMINCORES') { throw 'El historial de Core Parking contiene un ajuste desconocido.' }
    $path = Get-CoreParkingPath $Data.Esquema
    $actual = Get-RegState $path 'ACSettingIndex' -Strict
    if (-not (Test-GonixRegistrySnapshot $actual $Data.Tenia 'DWord' $Data.Anterior)) {
        if (-not (Test-GonixRegistrySnapshot $actual $true 'DWord' 100)) {
            throw (TF "Core Parking cambió fuera de Gonix en el plan '{0}'. Se conservó el valor actual." @($Data.Esquema))
        }
        if ($Data.Tenia) { Set-GonixCoreParkingAcValue -Scheme $Data.Esquema -Value $Data.Anterior }
        else { Remove-RegValue -Ruta $path -Nombre 'ACSettingIndex' }
        $actual = Get-RegState $path 'ACSettingIndex' -Strict
        if (-not (Test-GonixRegistrySnapshot $actual $Data.Tenia 'DWord' $Data.Anterior)) {
            throw 'Windows no confirmó la restauración de Core Parking.'
        }
    }
    Update-GonixCoreParkingActiveScheme -Scheme $Data.Esquema
}

function Resolve-GonixCoreParkingChange {
    param([switch]$ConfirmarDescarte)
    $path = Get-GonixPendingCoreParkingPath
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
    Invoke-WithHistoryLock {
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
        if (-not (Test-GonixTrustedHistoryOwner -Path $path)) { throw 'El registro de recuperación no es de confianza.' }
        $pending = Read-JsonObject -Ruta $path
        $entry = $pending.Entrada
        if ($pending.Version -ne 1 -or $entry.Tipo -cne 'accion' -or $entry.Accion -cne 'core-parking-off' -or
            $entry.OperacionId -cnotmatch '^[0-9a-f]{32}$' -or $entry.Datos.Ajuste -cne 'CPMINCORES' -or
            ($entry.Datos.Tenia -and $entry.Datos.Anterior -eq 100)) {
            throw 'El registro de recuperación de Core Parking tiene un formato inválido.'
        }
        Test-HistoryEntryMatchesCatalog -Entrada $entry
        $data = $entry.Datos
        Test-GonixCoreParkingHistory $data
        $history = @(Read-GonixRecoveryHistory)
        if ($entry.OperacionId -in $history.OperacionId) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }
        $result = 'sin-cambios'
        if (@(Get-PowerSchemeGuids) -contains $data.Esquema) {
            $actual = Get-RegState (Get-CoreParkingPath $data.Esquema) 'ACSettingIndex' -Strict
            if (Test-GonixRegistrySnapshot $actual $true 'DWord' 100) {
                Write-History -Lista ($history + @($entry))
                $result = 'registrado'
            }
            elseif (-not (Test-GonixRegistrySnapshot $actual $data.Tenia 'DWord' $data.Anterior)) {
                $message = TF "Core Parking cambió fuera de Gonix en el plan '{0}'. Se conservó el valor actual." @($data.Esquema)
                if (-not $ConfirmarDescarte) { throw $message }
                Write-Warn $message
                if (-not (Confirm-Gonix '¿Descartar el registro de recuperación pendiente y conservar el valor actual?')) { throw $message }
                $result = 'descartado'
            }
        }
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        return $result
    }
}

function Invoke-GonixCoreParking {
    param($Tweak)
    Invoke-WithHistoryLock {
        [void](Resolve-GonixCoreParkingChange)
        $scheme = Get-ActiveSchemeGuid
        $availability = Get-CoreParkingAvailability $scheme
        if (-not $availability.Disponible) {
            $detail = if ($availability.Mensaje) { " $($availability.Mensaje)" } else { '' }
            return @{ NoAplicable = $true; Mensaje = "El plan de energía no expone Core Parking (código $($availability.Codigo)); se omitió.$detail" }
        }
        Save-HistoryOrRollback
        $path = Get-CoreParkingPath $scheme
        $previous = Get-RegState $path 'ACSettingIndex' -Strict
        if (Test-GonixRegistrySnapshot $previous $true 'DWord' 100) { return @{ HistorialGuardado = $true } }
        if ($previous.Existe -and $previous.Tipo -ne 'DWord') { throw 'El valor de Core Parking tiene un tipo de registro inesperado.' }
        $value = if ($previous.Existe) { $previous.Valor } else { 0 }
        $data = @{ Esquema = $scheme; Ajuste = 'CPMINCORES'; Tenia = $previous.Existe; Anterior = $value }
        Test-GonixCoreParkingHistory $data
        $entry = @{
            Tipo = 'accion'; OperacionId = [guid]::NewGuid().ToString('N'); Lote = $script:LoteActual
            Fecha = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); TweakId = $Tweak.id; Accion = $Tweak.accion; Datos = $data
        }
        Test-HistoryEntryMatchesCatalog -Entrada $entry
        if ((Get-ActiveSchemeGuid) -ine $scheme -or
            -not (Test-GonixRegistrySnapshot (Get-RegState $path 'ACSettingIndex' -Strict) $data.Tenia 'DWord' $data.Anterior)) {
            throw 'El plan activo o el valor de Core Parking cambió antes de aplicar el ajuste.'
        }
        Write-GonixProtectedJson -Path (Get-GonixPendingCoreParkingPath) -Data @{ Version = 1; Entrada = $entry }
        try {
            Set-GonixCoreParkingAcValue -Scheme $scheme -Value 100
            Update-GonixCoreParkingActiveScheme -Scheme $scheme
        }
        catch {
            $failure = $_
            try { Restore-GonixCoreParking $data }
            catch { throw "$($failure.Exception.Message) Error al restaurar Core Parking: $($_.Exception.Message)" }
            throw $failure
        }
        finally { $confirmed = Resolve-GonixCoreParkingChange }
        if ($confirmed -cne 'registrado') { throw 'Windows no confirmó el cambio de Core Parking.' }
        return @{ HistorialGuardado = $true }
    }
}
