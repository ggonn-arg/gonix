# Nagle: TcpAckFrequency/TCPNoDelay van dentro de la clave de CADA interfaz activa.
function Get-NagleChanges {
    $base = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces'
    $res = @()
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })) {
        $ruta = "$base\$($a.InterfaceGuid)"
        if (Test-Path -LiteralPath $ruta) {
            $res += [pscustomobject]@{ ruta = $ruta; nombre = 'TcpAckFrequency'; valor = 1; tipoValor = 'DWord' }
            $res += [pscustomobject]@{ ruta = $ruta; nombre = 'TCPNoDelay';      valor = 1; tipoValor = 'DWord' }
        }
    }
    return $res
}

function Get-NagleResetChanges {
    $base = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces'
    $res = @()
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)) {
        $ruta = "$base\$($a.InterfaceGuid)"
        if (Test-Path -LiteralPath $ruta) {
            $res += [pscustomobject]@{ ruta = $ruta; nombre = 'TcpAckFrequency'; eliminar = $true }
            $res += [pscustomobject]@{ ruta = $ruta; nombre = 'TCPNoDelay'; eliminar = $true }
        }
    }
    return $res
}

function Test-GonixIpv4Addresses {
    param([string[]]$Addresses)
    foreach ($text in $Addresses) {
        $address = $null
        if (-not [Net.IPAddress]::TryParse($text, [ref]$address) -or
            $address.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork -or $address.ToString() -cne $text) {
            return $false
        }
    }
    return $true
}

function Get-GonixDnsSnapshot {
    param($Adapter)
    $id = [guid]$Adapter.InterfaceGuid
    if ($id -eq [guid]::Empty) { throw 'No se pudo identificar el adaptador de red.' }
    $path = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $id.ToString('B')
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { throw "No se pudo leer la configuración IPv4 de '$($Adapter.Name)'." }
    $configured = Get-RegState $path 'NameServer' -Strict
    $servers = @(([string]$configured.Valor -split '[,\s]+') | Where-Object { $_ })
    if (-not (Test-GonixIpv4Addresses $servers)) { throw "La configuración DNS de '$($Adapter.Name)' no se puede restaurar con seguridad." }
    [pscustomobject]@{
        Alias = $Adapter.Name
        InterfaceGuid = $id.ToString('D')
        Automatico = $servers.Count -eq 0
        Anterior = $servers
    }
}

function Find-GonixDnsAdapter {
    param([guid]$InterfaceGuid)
    Get-NetAdapter -Physical -IncludeHidden -ErrorAction Stop |
        Where-Object { [guid]$_.InterfaceGuid -eq $InterfaceGuid } | Select-Object -First 1
}

function Set-GonixDnsIpv4 {
    param($Adapter, [string[]]$Servers)
    $client = Get-DnsClientServerAddress -InterfaceIndex $Adapter.ifIndex -AddressFamily IPv4 -ErrorAction Stop
    if (-not $client) { throw "No se encontró el cliente DNS IPv4 de '$($Adapter.Name)'." }
    if ($Servers.Count) { Set-DnsClientServerAddress -InputObject $client -ServerAddresses $Servers -ErrorAction Stop }
    else { Set-DnsClientServerAddress -InputObject $client -ResetServerAddresses -ErrorAction Stop }
}

function Test-GonixDnsSnapshotEqual {
    param($Actual, $Saved)
    return ($Actual.Automatico -eq $Saved.Automatico -and ($Actual.Anterior -join ',') -ceq ($Saved.Anterior -join ','))
}

function Test-GonixCloudflareSnapshot {
    param($Snapshot)
    return (-not $Snapshot.Automatico -and ($Snapshot.Anterior -join ',') -ceq '1.1.1.1,1.0.0.1')
}

function ConvertTo-GonixDnsAdapterId {
    param($Snapshot)
    $id = [guid]::Empty
    if (-not [guid]::TryParseExact([string]$Snapshot.InterfaceGuid, 'D', [ref]$id) -or
        $id -eq [guid]::Empty -or $Snapshot.Automatico -isnot [bool] -or
        $Snapshot.Anterior -isnot [array] -or $Snapshot.Automatico -ne ($Snapshot.Anterior.Count -eq 0) -or
        -not (Test-GonixIpv4Addresses $Snapshot.Anterior) -or (Test-GonixCloudflareSnapshot $Snapshot)) {
        throw 'El registro de recuperación DNS contiene un adaptador o estado inválido.'
    }
    return $id
}

function Restore-GonixCloudflareDns {
    param($Datos)
    $changes = @(foreach ($saved in $Datos.Adaptadores) {
        if ($null -eq $saved.InterfaceGuid) {
            @{ Saved = $saved; Adapter = $null }
            continue
        }
        $adapter = Find-GonixDnsAdapter -InterfaceGuid (ConvertTo-GonixDnsAdapterId $saved)
        if (-not $adapter) { throw "No se encontró el adaptador '$($saved.Alias)' para restaurar DNS." }
        $actual = Get-GonixDnsSnapshot $adapter
        if (Test-GonixDnsSnapshotEqual -Actual $actual -Saved $saved) { continue }
        if (-not (Test-GonixCloudflareSnapshot $actual)) {
            throw "La configuración DNS de '$($adapter.Name)' cambió desde que se aplicó el ajuste. Se conservó la configuración actual."
        }
        @{ Saved = $saved; Adapter = $adapter }
    })
    foreach ($change in $changes) {
        $saved = $change.Saved
        if ($change.Adapter) {
            $actual = Get-GonixDnsSnapshot $change.Adapter
            if (Test-GonixDnsSnapshotEqual -Actual $actual -Saved $saved) { continue }
            if (-not (Test-GonixCloudflareSnapshot $actual)) {
                throw "La configuración DNS de '$($change.Adapter.Name)' cambió durante la restauración. Se conservó la configuración actual."
            }
            Set-GonixDnsIpv4 -Adapter $change.Adapter -Servers $saved.Anterior
            if (-not (Test-GonixDnsSnapshotEqual -Actual (Get-GonixDnsSnapshot $change.Adapter) -Saved $saved)) {
                throw "Windows no confirmó la restauración DNS de '$($change.Adapter.Name)'."
            }
        }
        elseif (@($saved.Anterior).Count) {
            Set-DnsClientServerAddress -InterfaceAlias $saved.Alias -ServerAddresses @($saved.Anterior) -ErrorAction Stop
        }
        else { Set-DnsClientServerAddress -InterfaceAlias $saved.Alias -ResetServerAddresses -ErrorAction Stop }
    }
    Clear-DnsClientCache -ErrorAction Stop
}

function Resolve-GonixDnsChange {
    param([switch]$ConfirmarDescarte)
    $path = Get-GonixPendingDnsPath
    if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
    Invoke-WithHistoryLock {
        if (-not (Test-Path -LiteralPath $path -ErrorAction Stop)) { return }
        if (-not (Test-GonixTrustedHistoryOwner -Path $path)) { throw 'El registro de recuperación no es de confianza.' }
        $pending = Read-JsonObject -Ruta $path
        $entry = $pending.Entrada
        if ($pending.Version -ne 1 -or $entry.Tipo -cne 'accion' -or $entry.Accion -cne 'dns-cloudflare' -or
            $entry.OperacionId -cnotmatch '^[0-9a-f]{32}$' -or $entry.Datos.Adaptadores -isnot [array]) {
            throw 'El registro de recuperación DNS tiene un formato inválido.'
        }
        Test-HistoryEntryMatchesCatalog -Entrada $entry
        $history = @(Read-GonixRecoveryHistory)
        if ($entry.OperacionId -in $history.OperacionId) {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            return 'registrado'
        }

        $applied = [Collections.Generic.List[object]]::new()
        $conflicts = [Collections.Generic.List[string]]::new()
        $seen = [Collections.Generic.HashSet[guid]]::new()
        foreach ($saved in $entry.Datos.Adaptadores) {
            $id = ConvertTo-GonixDnsAdapterId $saved
            if (-not $seen.Add($id)) {
                throw 'El registro de recuperación DNS contiene un adaptador o estado inválido.'
            }
            $adapter = Find-GonixDnsAdapter -InterfaceGuid $id
            if (-not $adapter) { $conflicts.Add([string]$id); continue }
            $actual = Get-GonixDnsSnapshot $adapter
            if (Test-GonixCloudflareSnapshot $actual) { $applied.Add($saved) }
            elseif (-not (Test-GonixDnsSnapshotEqual -Actual $actual -Saved $saved)) { $conflicts.Add([string]$id) }
        }
        if ($conflicts.Count) {
            $message = TF 'Se conservó la configuración DNS de los adaptadores que cambiaron o ya no están disponibles: {0}.' @($conflicts -join ', ')
            if (-not $ConfirmarDescarte) { throw $message }
            Write-Warn $message
            if (-not (Confirm-Gonix '¿Descartar los pendientes de DNS que no se pueden verificar?')) { throw $message }
        }
        if ($applied.Count) {
            $entry.Datos.Adaptadores = $applied.ToArray()
            Write-History -Lista ($history + @($entry))
        }
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        if ($applied.Count) { return 'registrado' }
        if ($conflicts.Count) { return 'descartado' }
        return 'sin-cambios'
    }
}

function Invoke-GonixCloudflareDns {
    param($Tweak)
    Invoke-WithHistoryLock {
        [void](Resolve-GonixDnsChange)
        Save-HistoryOrRollback
        $adapters = @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object Status -eq 'Up')
        if (-not $adapters.Count) { throw 'No hay adaptadores de red físicos activos.' }
        $changes = @(foreach ($adapter in $adapters) {
            $snapshot = Get-GonixDnsSnapshot $adapter
            if (-not (Test-GonixCloudflareSnapshot $snapshot)) { $snapshot }
        })
        if (-not $changes.Count) { return @{ HistorialGuardado = $true } }
        $entry = @{
            Tipo = 'accion'; OperacionId = [guid]::NewGuid().ToString('N'); Lote = $script:LoteActual
            Fecha = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
            TweakId = $Tweak.id; Accion = $Tweak.accion
            Datos = @{ Adaptadores = @() }
        }
        Test-HistoryEntryMatchesCatalog -Entrada $entry
        $path = Get-GonixPendingDnsPath
        try {
            foreach ($saved in $changes) {
                $adapter = Find-GonixDnsAdapter -InterfaceGuid $saved.InterfaceGuid
                if (-not $adapter -or -not (Test-GonixDnsSnapshotEqual -Actual (Get-GonixDnsSnapshot $adapter) -Saved $saved)) {
                    throw "La configuración de '$($saved.Alias)' cambió antes de poder aplicar DNS."
                }
                $attempted = $entry.Datos.Adaptadores + @($saved)
                $next = $entry.Clone()
                $next.Datos = @{ Adaptadores = $attempted }
                Write-GonixProtectedJson -Path $path -Data @{ Version = 1; Entrada = $next }
                $entry = $next
                Set-GonixDnsIpv4 -Adapter $adapter -Servers @('1.1.1.1', '1.0.0.1')
                if (-not (Test-GonixCloudflareSnapshot (Get-GonixDnsSnapshot $adapter))) { throw "Windows no confirmó el DNS de '$($saved.Alias)'." }
            }
            Clear-DnsClientCache -ErrorAction Stop
        }
        catch {
            $failure = $_
            $rollbackErrors = @(
                for ($i = $entry.Datos.Adaptadores.Count - 1; $i -ge 0; $i--) {
                    $saved = $entry.Datos.Adaptadores[$i]
                    try {
                        $adapter = Find-GonixDnsAdapter -InterfaceGuid $saved.InterfaceGuid
                        if ($adapter -and (Test-GonixCloudflareSnapshot (Get-GonixDnsSnapshot $adapter))) {
                            Set-GonixDnsIpv4 -Adapter $adapter -Servers $saved.Anterior
                        }
                    }
                    catch { $_.Exception.Message }
                }
                try { if ($entry.Datos.Adaptadores.Count) { Clear-DnsClientCache -ErrorAction Stop } }
                catch { $_.Exception.Message }
                try { [void](Resolve-GonixDnsChange) }
                catch { $_.Exception.Message }
            )
            if ($rollbackErrors.Count) { throw "$($failure.Exception.Message) Error al restaurar DNS: $($rollbackErrors -join '; ')" }
            throw $failure
        }
        if ((Resolve-GonixDnsChange) -cne 'registrado') { throw 'No se pudo confirmar la configuración DNS.' }
        return @{ HistorialGuardado = $true }
    }
}
