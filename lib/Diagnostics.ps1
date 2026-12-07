function Get-GonixHardwareParts {
    $placa = T 'No detectada'
    try {
        $baseBoard = Get-CimInstance -ClassName Win32_BaseBoard -ErrorAction Stop |
            Where-Object { $_.Product -or $_.Manufacturer -or $_.Name } |
            Select-Object -First 1
        if ($baseBoard) {
            $placa = (@([string]$baseBoard.Manufacturer, [string]$baseBoard.Product) |
                Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
                Select-Object -Unique) -join ' '
            if ([string]::IsNullOrWhiteSpace($placa)) { $placa = [string]$baseBoard.Name }
        }
    }
    catch {
        Write-Warn (TF 'No se pudo leer un dato: {0}' @($_.Exception.Message))
    }

    $almacenamiento = T 'No detectado'
    try {
        $discos = @(Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop |
            Where-Object { $_.Model -or $_.Size } |
            Select-Object -First 3)
        if ($discos.Count -gt 0) {
            $resumenes = foreach ($disco in $discos) {
                $modelo = if ($disco.Model) { ([string]$disco.Model).Trim() } else { T 'Disco' }
                if ($disco.Size -and [double]$disco.Size -gt 0) {
                    $capacidad = [math]::Round([double]$disco.Size / 1GB)
                    "$modelo ($capacidad GB)"
                }
                else { $modelo }
            }
            $almacenamiento = $resumenes -join ', '
        }
    }
    catch {
        Write-Warn (TF 'No se pudo leer un dato: {0}' @($_.Exception.Message))
    }

    [pscustomobject]@{
        Placa = $placa
        Almacenamiento = $almacenamiento
    }
}

function Get-GonixDisplayRefreshInfo {
    $currentModes = @(Get-CimInstance -Namespace 'root\wmi' -ClassName WmiMonitorCurrentMode -ErrorAction Stop)
    $supportedModes = @(Get-CimInstance -Namespace 'root\wmi' -ClassName WmiMonitorListedSupportedSourceModes -ErrorAction Stop)
    $supportedByMonitor = @{}

    foreach ($monitor in $supportedModes) {
        $rates = @($monitor.MonitorSourceModes | Where-Object {
            $_.VerticalRefreshRateDenominator -gt 0 -and $_.VerticalRefreshRateNumerator -gt 0
        } | ForEach-Object {
            [math]::Round([double]$_.VerticalRefreshRateNumerator / [double]$_.VerticalRefreshRateDenominator, 2)
        })
        if ($rates.Count -gt 0) {
            $supportedByMonitor[[string]$monitor.InstanceName] = ($rates | Measure-Object -Maximum).Maximum
        }
    }

    $results = foreach ($mode in $currentModes) {
        $current = [double]$mode.CurrentRefreshRate
        $instance = [string]$mode.InstanceName
        $maximum = $null
        if ($supportedByMonitor.ContainsKey($instance)) { $maximum = [double]$supportedByMonitor[$instance] }
        [pscustomobject]@{
            CurrentHz = $current
            MaximumHz = $maximum
            InstanceName = $instance
        }
    }
    return @($results)
}

function Get-GonixMemoryInfo {
    $modules = @(Get-CimInstance -ClassName Win32_PhysicalMemory -ErrorAction Stop)
    $usable = @($modules | Where-Object { [double]$_.Capacity -gt 0 })
    $totalGB = if ($usable.Count -gt 0) {
        [math]::Round((($usable | Measure-Object -Property Capacity -Sum).Sum) / 1GB, 1)
    } else { $null }
    $speeds = @($usable | ForEach-Object {
        if ($_.ConfiguredClockSpeed) { [int]$_.ConfiguredClockSpeed }
        elseif ($_.Speed) { [int]$_.Speed }
    } | Where-Object { $_ -gt 0 } | Select-Object -Unique)

    [pscustomobject]@{
        Modules = $usable.Count
        TotalGB = $totalGB
        SpeedsMHz = $speeds
    }
}

function Get-GamingDiagnostic {
    $errores = New-Object System.Collections.ArrayList
    $os = $null
    $procesadores = @()
    $equipo = $null
    $adaptadoresVideo = @()
    $displayModes = @()
    $memoryInfo = $null

    try { $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop | Select-Object -First 1 }
    catch { [void]$errores.Add((TF 'Windows: {0}' @($_.Exception.Message))) }
    try { $procesadores = @(Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop) }
    catch { [void]$errores.Add((TF 'CPU: {0}' @($_.Exception.Message))) }
    try { $equipo = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop | Select-Object -First 1 }
    catch { [void]$errores.Add((TF 'Equipo y memoria: {0}' @($_.Exception.Message))) }
    try { $adaptadoresVideo = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop | Where-Object { $_.Name }) }
    catch { [void]$errores.Add((TF 'GPU: {0}' @($_.Exception.Message))) }
    try { $displayModes = @(Get-GonixDisplayRefreshInfo) }
    catch { [void]$errores.Add((TF 'Pantalla: {0}' @($_.Exception.Message))) }
    try { $memoryInfo = Get-GonixMemoryInfo }
    catch { [void]$errores.Add((TF 'Memoria: {0}' @($_.Exception.Message))) }

    $nombresCpu = @($procesadores | ForEach-Object { $_.Name } | Where-Object { $_ } | Select-Object -Unique)
    $cpu = if ($nombresCpu.Count -gt 0) { $nombresCpu -join ', ' } else { T 'No disponible' }
    if ($procesadores.Count -gt 0) {
        $nucleos = ($procesadores | Measure-Object -Property NumberOfCores -Sum).Sum
        $hilos = ($procesadores | Measure-Object -Property NumberOfLogicalProcessors -Sum).Sum
        $cpu += TF ' ({0} núcleos / {1} hilos)' @($nucleos, $hilos)
    }

    $ramGB = $null
    if ($equipo -and $equipo.TotalPhysicalMemory) {
        $ramGB = [math]::Round($equipo.TotalPhysicalMemory / 1GB, 1)
    }
    $tipoEquipo = if ($equipo) {
        switch ([int]$equipo.PCSystemType) {
            1 { 'Escritorio' }
            2 { 'Portátil' }
            3 { 'Workstation' }
            default { 'No determinado' }
        }
    } else { 'No determinado' }
    $esPortatil = $equipo -and [int]$equipo.PCSystemType -eq 2

    $windows = T 'No disponible'
    if ($os) { $windows = TF '{0} (compilación {1})' @($os.Caption, $os.BuildNumber) }
    $gpus = @($adaptadoresVideo | ForEach-Object {
        $driverDate = $null
        if ($_.DriverDate) {
            try { $driverDate = [System.Management.ManagementDateTimeConverter]::ToDateTime([string]$_.DriverDate) }
            catch { $driverDate = $null }
        }
        [pscustomobject]@{
            Nombre = $_.Name
            Driver = $_.DriverVersion
            DriverDate = $driverDate
        }
    })

    $gameBarPath = 'HKCU:\Software\Microsoft\GameBar'
    $gameModeAllowed = Get-RegState $gameBarPath 'AllowAutoGameMode'
    $gameModeEnabled = Get-RegState $gameBarPath 'AutoGameModeEnabled'
    if ($gameModeAllowed.Existe -and $gameModeEnabled.Existe) {
        if ([int]$gameModeAllowed.Valor -eq 1 -and [int]$gameModeEnabled.Valor -eq 1) { $gameMode = 'Activado' }
        elseif ([int]$gameModeAllowed.Valor -eq 0 -and [int]$gameModeEnabled.Valor -eq 0) { $gameMode = 'Desactivado' }
        else { $gameMode = 'Configuración mixta' }
    } else { $gameMode = 'No determinado (Windows puede usar su valor predeterminado)' }

    $gameDvr = Get-RegState 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled'
    $capture = Get-RegState 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled'
    if ($gameDvr.Existe -and $capture.Existe) {
        if ([int]$gameDvr.Valor -eq 0 -and [int]$capture.Valor -eq 0) { $gameDvrState = 'Grabación en segundo plano desactivada' }
        elseif ([int]$gameDvr.Valor -eq 1 -and [int]$capture.Valor -eq 1) { $gameDvrState = 'Grabación en segundo plano activada' }
        else { $gameDvrState = 'Configuración mixta' }
    } else { $gameDvrState = 'No determinado' }

    $hagsState = Get-RegState 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode'
    if (-not $hagsState.Existe) { $hags = 'No configurada / valor predeterminado de Windows' }
    else {
        switch ([int]$hagsState.Valor) {
            2 { $hags = 'Activada' }
            1 { $hags = 'Desactivada' }
            default { $hags = "Valor $($hagsState.Valor)" }
        }
    }

    $planEnergia = 'No disponible'
    try {
        $salidaPlan = & powercfg.exe /getactivescheme 2>&1
        if ($LASTEXITCODE -eq 0 -and $salidaPlan) { $planEnergia = ($salidaPlan | Out-String).Trim() }
        else { [void]$errores.Add((TF 'Plan de energía: powercfg devolvió el código {0}.' @($LASTEXITCODE))) }
    }
    catch { [void]$errores.Add((TF 'Plan de energía: {0}' @($_.Exception.Message))) }

    return [pscustomobject]@{
        Windows = $windows
        CPU = $cpu
        RAMGB = $ramGB
        TipoEquipo = $tipoEquipo
        EsPortatil = [bool]$esPortatil
        GPU = $gpus
        Pantallas = $displayModes
        ModulosRAM = if ($memoryInfo) { $memoryInfo.Modules } else { $null }
        VelocidadesRAM = if ($memoryInfo) { @($memoryInfo.SpeedsMHz) } else { @() }
        ModoJuego = $gameMode
        CapturaJuego = $gameDvrState
        HAGS = $hags
        PlanEnergia = $planEnergia
        Errores = @($errores.ToArray())
    }
}

function Get-GamingRecommendations {
    param([Parameter(Mandatory = $true)]$Diagnostico)

    $recomendaciones = New-Object System.Collections.ArrayList
    if ($Diagnostico.ModoJuego -ne 'Activado') {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'BAJO'
            Titulo = 'Activar Modo Juego'
            Motivo = 'Windows puede priorizar el juego y reducir algunas tareas de fondo.'
            Advertencia = TF 'No garantiza más FPS. En este equipo el estado figura como: {0}' @($Diagnostico.ModoJuego)
        })
    }

    if ($Diagnostico.CapturaJuego -eq 'Grabación en segundo plano activada') {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'BAJO'
            Titulo = 'Desactivar GameDVR solo si no usás clips automáticos'
            Motivo = 'La captura constante puede usar recursos mientras jugás.'
            Advertencia = 'Se pierde la grabación en segundo plano; la Game Bar puede seguir abierta.'
        })
    }

    foreach ($display in @($Diagnostico.Pantallas)) {
        if ($display.CurrentHz -gt 0 -and $display.CurrentHz -le 60 -and
            $null -ne $display.MaximumHz -and $display.MaximumHz -gt 60) {
            [void]$recomendaciones.Add([pscustomobject]@{
                Nivel = 'MEDIO'
                Titulo = 'Revisar la frecuencia de actualización de la pantalla'
                Motivo = TF 'La pantalla informa {0} Hz actuales y admite hasta {1} Hz.' @($display.CurrentHz, $display.MaximumHz)
                Advertencia = 'Elegí una frecuencia admitida en Configuración de pantalla; no todos los juegos la usan automáticamente.'
            })
            break
        }
    }

    if ($null -ne $Diagnostico.ModulosRAM -and [int]$Diagnostico.ModulosRAM -eq 1) {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'MEDIO'
            Titulo = 'Revisar la configuración de memoria'
            Motivo = 'Windows detecta un solo módulo de memoria; el ancho de banda depende también de la placa y el procesador.'
            Advertencia = 'Verificá en el manual del equipo si admite doble canal y consultá la configuración XMP/EXPO en UEFI. Gonix no cambia esa configuración.'
        })
    }

    $fechaLimiteDriver = (Get-Date).AddMonths(-18)
    foreach ($gpu in @($Diagnostico.GPU)) {
        if ($gpu.DriverDate -is [datetime] -and $gpu.DriverDate -lt $fechaLimiteDriver) {
            [void]$recomendaciones.Add([pscustomobject]@{
                Nivel = 'MEDIO'
                Titulo = 'Verificar si hay un controlador de GPU más reciente'
                Motivo = TF 'La fecha informada por Windows para {0} es {1}.' @($gpu.Nombre, $gpu.DriverDate.ToString('yyyy-MM-dd'))
                Advertencia = 'Las fechas del controlador pueden ser genéricas; comprobá la versión en el sitio oficial del fabricante. Gonix no descarga ni instala drivers.'
            })
        }
    }

    $gpuCompatibleHags = $false
    foreach ($gpu in @($Diagnostico.GPU)) {
        if ($gpu.Nombre -match '(?i)\b(GTX\s*(10\d{2}|16\d{2})|RTX\s*\d{4}|RX\s*(5\d{3}|6\d{3}|7\d{3}|9\d{3})|Arc(?:\s*\(TM\))?\s+[AB]\d{3})\b') {
            $gpuCompatibleHags = $true
        }
    }
    if ($gpuCompatibleHags -and $Diagnostico.HAGS -ne 'Activada') {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'MEDIO'
            Titulo = 'Probar HAGS de a un cambio'
            Motivo = 'La GPU detectada está dentro de la compatibilidad indicada por Gonix.'
            Advertencia = 'Puede mejorar o empeorar la fluidez; requiere reiniciar. Compará el mismo juego y revertí si empeora.'
        })
    }
    elseif (-not $gpuCompatibleHags -and @($Diagnostico.GPU).Count -gt 0) {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'PRECAUCIÓN'
            Titulo = 'No recomiendo cambiar HAGS en esta GPU'
            Motivo = 'El modelo detectado no coincide con los requisitos de compatibilidad que documenta este tweak.'
            Advertencia = TF 'Estado actual: {0}. No lo cambies solo por buscar más FPS.' @($Diagnostico.HAGS)
        })
    }

    $planMaximo = $Diagnostico.PlanEnergia -match '(?i)(ultimate performance|máximo rendimiento|maximo rendimiento)'
    if ($Diagnostico.EsPortatil) {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'ALTO'
            Titulo = 'Energía: usar el perfil Gaming solo conectado a corriente'
            Motivo = 'En notebooks, el modo de máximo rendimiento puede elevar temperatura y consumo.'
            Advertencia = 'No lo recomiendo con batería; si se calienta, volvé al plan anterior.'
        })
    }
    elseif ($Diagnostico.TipoEquipo -in @('Escritorio', 'Workstation') -and -not $planMaximo -and $Diagnostico.PlanEnergia -ne 'No disponible') {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'ALTO'
            Titulo = 'Probar máximo rendimiento solo si el juego está limitado por CPU'
            Motivo = 'Puede evitar algunos límites de ahorro de energía en equipos de escritorio.'
            Advertencia = 'Aumenta calor y consumo y puede no cambiar los FPS. Gonix pide ACEPTO y ofrece un punto de restauración.'
        })
    }
    elseif ($planMaximo) {
        [void]$recomendaciones.Add([pscustomobject]@{
            Nivel = 'INFO'
            Titulo = 'El plan Máximo rendimiento ya está activo'
            Motivo = 'No hace falta volver a aplicarlo.'
            Advertencia = 'Vigilá las temperaturas; más consumo no significa automáticamente más FPS.'
        })
    }

    [void]$recomendaciones.Add([pscustomobject]@{
        Nivel = 'INFO'
        Titulo = 'No aplicar tweaks de latencia a ciegas'
        Motivo = 'Nagle solo afecta conexiones TCP; la mayoría de los juegos online usan UDP. Ninguno cambia los FPS ni la distancia al servidor.'
        Advertencia = 'Probá ajustes de red solo si medís un problema concreto y podés comparar antes y después.'
    })

    return @($recomendaciones.ToArray())
}

function Copy-GamingDiagnostic {
    param([Parameter(Mandatory = $true)]$Diagnostico)

    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add('Gonix - system diagnostic')
    [void]$lines.Add((TF 'Windows: {0}' @($Diagnostico.Windows)))
    [void]$lines.Add((TF 'CPU: {0}' @($Diagnostico.CPU)))
    [void]$lines.Add((TF 'Equipo: {0}' @((T $Diagnostico.TipoEquipo))))
    if ($null -ne $Diagnostico.RAMGB) { [void]$lines.Add((TF 'RAM: {0} GB' @($Diagnostico.RAMGB))) }
    if ($null -ne $Diagnostico.ModulosRAM) { [void]$lines.Add((TF 'Módulos de RAM: {0}' @($Diagnostico.ModulosRAM))) }
    foreach ($speed in @($Diagnostico.VelocidadesRAM)) {
        [void]$lines.Add((TF 'Velocidad de RAM informada: {0} MHz' @($speed)))
    }
    foreach ($gpu in @($Diagnostico.GPU)) {
        $driver = if ($gpu.Driver) { TF 'controlador {0}' @($gpu.Driver) } else { T 'controlador no disponible' }
        if ($gpu.DriverDate -is [datetime]) { $driver += TF ' ({0})' @($gpu.DriverDate.ToString('yyyy-MM-dd')) }
        [void]$lines.Add((TF 'GPU: {0} | {1}' @($gpu.Nombre, $driver)))
    }
    foreach ($display in @($Diagnostico.Pantallas)) {
        if ($display.CurrentHz -gt 0) {
            [void]$lines.Add((TF 'Pantalla: {0} Hz actuales' @($display.CurrentHz)))
        }
    }
    return ($lines -join [Environment]::NewLine)
}

function Get-GonixTweakPlan {
    param([string[]]$Ids)

    foreach ($id in $Ids) {
        $tweak = Get-TweakById $id
        if (-not $tweak) { throw "Ajuste desconocido: '$id'." }
        $restriction = Get-GonixTweakRestriction $tweak
        $applied = if (-not $restriction) { Test-TweakApplied $tweak }
        $state = if ($restriction) { 'Omitido' }
        elseif ($applied -eq $true) { 'Aplicado' }
        elseif ($applied -eq $false) { 'Pendiente' }
        else { 'Desconocido' }
        $changes = if ($tweak.tipo -eq 'registro') {
            foreach ($change in @(Get-TweakChanges $tweak)) {
                $previous = try { Get-RegState $change.ruta $change.nombre -Strict } catch { $null }
                [pscustomobject]@{
                    Ruta = $change.ruta
                    Nombre = $change.nombre
                    Legible = $null -ne $previous
                    Existe = $previous.Existe
                    TipoActual = $previous.Tipo
                    ValorActual = $previous.Valor
                    Eliminar = [bool]$change.eliminar
                    TipoPropuesto = if ($change.eliminar) { $null } elseif ($change.tipoValor) { $change.tipoValor } else { 'DWord' }
                    ValorPropuesto = $change.valor
                }
            }
        }
        [pscustomobject]@{
            Id = $tweak.id
            Nombre = $tweak.nombre
            Descripcion = $tweak.descripcion
            Riesgo = $tweak.riesgo
            Requiere = $tweak.requiere
            Estado = $state
            Restriccion = $restriction
            Accion = $tweak.accion
            Cambios = @($changes | Where-Object { $null -ne $_ })
        }
    }
}

function Get-GonixSystemReport {
    param([string]$Baseline)

    $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
    $processors = @(Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop)
    $cpuLoad = @($processors | Where-Object { $null -ne $_.LoadPercentage })
    $averageLoad = if ($cpuLoad.Count) {
        [math]::Round(($cpuLoad | Measure-Object LoadPercentage -Average).Average, 1)
    }
    $report = [pscustomobject]@{
        VersionEsquema = 1
        Fecha = [DateTimeOffset]::UtcNow.ToString('o')
        Windows = $os.Caption
        Compilacion = $os.BuildNumber
        UltimoArranque = $os.LastBootUpTime
        MemoriaTotalMiB = [math]::Round($os.TotalVisibleMemorySize / 1KB, 1)
        MemoriaEnUsoMiB = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1KB, 1)
        Procesadores = @($processors | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors, LoadPercentage)
        CargaCPUPorcentaje = $averageLoad
        GPU = $script:InfoGPU
        Almacenamiento = $script:InfoAlmacenamiento
        Notebook = $script:EsPortatil
    }
    if (-not $Baseline) { return $report }

    $before = Read-JsonObject $Baseline
    if ($before.VersionEsquema -ne 1 -or -not $before.Fecha -or -not $before.Compilacion) {
        throw 'El informe de referencia no tiene un esquema compatible.'
    }
    $memoryDelta = if ($before.MemoriaEnUsoMiB -is [ValueType]) {
        [math]::Round($report.MemoriaEnUsoMiB - $before.MemoriaEnUsoMiB, 1)
    }
    $cpuDelta = if ($null -ne $report.CargaCPUPorcentaje -and $before.CargaCPUPorcentaje -is [ValueType]) {
        [math]::Round($report.CargaCPUPorcentaje - $before.CargaCPUPorcentaje, 1)
    }
    [pscustomobject]@{
        Antes = $before
        Despues = $report
        DeltaMemoriaEnUsoMiB = $memoryDelta
        DeltaCargaCPUPuntos = $cpuDelta
    }
}
