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
$script:Pendientes = New-Object System.Collections.ArrayList

function Get-HistoryPath { Join-Path (Get-DataDir) 'historial.json' }

function Start-Lote {
    $script:LoteActual = [guid]::NewGuid().ToString('N')
    $script:Pendientes.Clear()
}

function Read-History {
    $p = Get-HistoryPath
    if (-not (Test-Path -LiteralPath $p)) { return @() }
    if (-not (Test-GonixTrustedHistoryOwner -Path $p)) {
        Write-Warn (T 'Se ignoró el historial porque su propietario no es de confianza.')
        return @()
    }
    try {
        $raw = Get-Content -LiteralPath $p -Raw -Encoding UTF8
        if ([string]::IsNullOrWhiteSpace($raw)) { return @() }
        $historial = $raw | ConvertFrom-Json
        if ($historial -is [array]) {
            foreach ($entrada in $historial) { Write-Output $entrada }
        }
        else {
            Write-Output $historial
        }
    }
    catch {
        try { Move-Item -LiteralPath $p -Destination ("$p.corrupto-" + (Get-Date -Format 'yyyyMMddHHmmss')) -Force } catch {}
        Write-Warn 'El historial estaba dañado: se guardó una copia aparte y se empezó uno nuevo.'
        return @()
    }
}

function Write-History {
    param($Lista)
    $p = Get-HistoryPath
    if ((Test-Path -LiteralPath $p) -and -not (Test-GonixTrustedHistoryOwner -Path $p)) {
        throw (T 'No se puede reemplazar el historial porque su propietario no es de confianza.')
    }
    $arr = @($Lista | Where-Object { $_ })
    if ($arr.Count -eq 0) {
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
        return
    }
    $json = ConvertTo-Json -InputObject $arr -Depth 8
    $tmp = "$p.tmp"
    Set-Content -LiteralPath $tmp -Value $json -Encoding UTF8
    [System.IO.File]::Copy($tmp, $p, $true)
    if (-not $env:GONIX_TEST_DATA_ROOT) { Set-GonixProtectedAcl -Path $p }
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
}

# Acumula en memoria; Save-History lo escribe a disco de una sola vez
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
    $todas = @(Read-History) + @($script:Pendientes.ToArray())
    Write-History -Lista $todas
    $script:Pendientes.Clear()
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
            if (-not $env:GONIX_TEST_DATA_ROOT -and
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
            if ($env:GONIX_TEST_DATA_ROOT) {
                $raizPermitida = [IO.Path]::GetFullPath($env:GONIX_TEST_DATA_ROOT).TrimEnd('\') + '\'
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

function Undo-Lote {
    param([string]$Lote)
    $todas = @(Read-History)
    $del = @($todas | Where-Object { $_.Lote -eq $Lote })
    $fallidas = New-Object System.Collections.ArrayList
    $ok = 0

    for ($i = $del.Count - 1; $i -ge 0; $i--) {
        $e = $del[$i]
        try {
            Invoke-HistoryUndoEntry -Entrada $e
            $ok++
        }
        catch {
            [void]$fallidas.Add($e)
            Write-Fail (TF "No se pudo revertir '{0}': {1}" @($e.TweakId, $_.Exception.Message))
            Write-Log "UNDO FALLO $($e.TweakId): $($_.Exception.Message)"
        }
    }

    $resto = @($todas | Where-Object { $_.Lote -ne $Lote })
    Write-History -Lista (@($resto) + @($fallidas.ToArray()))
    Write-Log "UNDO lote $Lote : $ok ok, $($fallidas.Count) con error"
    return [pscustomobject]@{ Ok = $ok; Fallos = $fallidas.Count; Total = $del.Count }
}

# ---------- Punto de restauración ----------
function New-GonixRestorePoint {
    Write-Info 'Creando punto de restauración (puede tardar unos segundos)...'
    for ($intento = 1; $intento -le 2; $intento++) {
        try {
            Checkpoint-Computer -Description 'Gonix - antes de aplicar cambios' `
                -RestorePointType MODIFY_SETTINGS `
                -WarningVariable aviso -WarningAction SilentlyContinue -ErrorAction Stop
            if ($aviso) {
                Write-Warn (TF 'No se creó: {0}' @($aviso -join ' '))
                Write-Info '(Windows permite un punto de restauración cada 24 horas.)'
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
