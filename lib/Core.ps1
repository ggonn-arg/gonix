# ============================================================
#  Core.ps1 - Motor de tweaks, perfiles y acciones internas
# ============================================================
#  Los tweaks viven en tweaks\*.json (única fuente de verdad):
#   - tipo "registro": lista de cambios {ruta, nombre, valor, tipoValor}
#                      o {ruta, nombre, eliminar:true}
#   - tipo "accion"  : nombre de un manejador de $script:Acciones
#  Los menús se generan solos a partir del campo "categoria".
# ============================================================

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
            foreach ($id in @($pf.tweaks)) {
                if (-not $script:TweakIndex.ContainsKey($id)) {
                    Write-Warn (TF "El perfil '{0}' menciona un tweak inexistente: {1}" @($a.BaseName, $id))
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

function Get-TweaksByCategory {
    param([string]$Categoria)
    return @($script:Tweaks | Where-Object { $_.categoria -eq $Categoria })
}

function Get-StartupItemId {
    param([string]$Fuente, [string]$Identidad)

    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $contenido = [System.Text.Encoding]::UTF8.GetBytes("$Fuente`0$Identidad".ToLowerInvariant())
        $hash = [BitConverter]::ToString($sha.ComputeHash($contenido)).Replace('-', '').ToLowerInvariant()
    }
    finally { $sha.Dispose() }
    return "startup-$hash"
}

function Get-GonixGpuPreferenceId {
    param([Parameter(Mandatory = $true)][string]$ExePath)
    return Get-StartupItemId -Fuente 'gpu-preferencia' -Identidad $ExePath
}

function Get-GonixSha256Text {
    param([Parameter(Mandatory = $true)][string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))).Replace('-', '').ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}

function Set-GonixPerGameGpuPreference {
    param([Parameter(Mandatory = $true)][string]$ExePath)

    if ([IO.Path]::GetExtension($ExePath) -ine '.exe' -or
        -not (Test-Path -LiteralPath $ExePath -PathType Leaf)) {
        throw 'Elegí la ruta completa de un archivo .exe existente.'
    }
    $ExePath = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $ExePath -ErrorAction Stop).Path)
    $ruta = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    $actual = Get-RegState -Ruta $ruta -Nombre $ExePath
    if ($actual.Existe -and $actual.Tipo -cne 'String') {
        throw 'La preferencia GPU existente no es de texto; no se modificó.'
    }

    $anterior = if ($actual.Existe) { [string]$actual.Valor } else { '' }
    $otrasPreferencias = @($anterior -split ';' | Where-Object {
        -not [string]::IsNullOrWhiteSpace($_) -and $_ -notmatch '^\s*GpuPreference='
    })
    $nuevoValor = (@($otrasPreferencias + 'GpuPreference=2') -join ';') + ';'
    if ($actual.Existe -and $anterior -ceq $nuevoValor) {
        return [pscustomobject]@{ Id = (Get-GonixGpuPreferenceId $ExePath); YaAplicada = $true }
    }

    Start-Lote
    $cambioEscrito = $false
    try {
        Set-RegValue -Ruta $ruta -Nombre $ExePath -Valor $nuevoValor -Tipo 'String'
        $cambioEscrito = $true
        Add-History @{
            Tipo = 'gpu-preferencia'
            TweakId = (Get-GonixGpuPreferenceId $ExePath)
            Nombre = [IO.Path]::GetFileName($ExePath)
            ExePath = $ExePath
            Ruta = $ruta
            NombreValor = $ExePath
            Existia = [bool]$actual.Existe
            ValorAnterior = $anterior
            TipoAnterior = if ($actual.Existe) { $actual.Tipo } else { '' }
            ValorNuevo = $nuevoValor
            TipoValor = 'String'
        }
        Save-History
    }
    catch {
        $errorOriginal = $_
        if ($cambioEscrito) {
            try {
                $current = Get-RegState -Ruta $ruta -Nombre $ExePath
                if ($current.Existe -and (Test-RegValueEqual -Actual $current.Valor -Deseado $nuevoValor -Tipo 'String')) {
                    if ($actual.Existe) { Set-RegValue -Ruta $ruta -Nombre $ExePath -Valor $anterior -Tipo $actual.Tipo }
                    else { Remove-RegValue -Ruta $ruta -Nombre $ExePath }
                }
            }
            catch { Write-Log "GPU-PREFERENCE rollback $ExePath`: $($_.Exception.Message)" }
        }
        $script:Pendientes.Clear()
        throw $errorOriginal
    }
    return [pscustomobject]@{ Id = (Get-GonixGpuPreferenceId $ExePath); YaAplicada = $false }
}

function Get-StartupItems {
    param(
        [string]$RunKey = '',
        [string[]]$RunKeys = @(),
        [string]$StartupFolder = '',
        [bool]$IncludeScheduledTasks = $false
    )

    if ($RunKeys.Count -eq 0) {
        if ($RunKey) { $RunKeys = @($RunKey) }
        else {
            $RunKeys = @(
                'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
                'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
            )
        }
    }
    if (-not $StartupFolder) { $StartupFolder = [Environment]::GetFolderPath('Startup') }
    $items = New-Object System.Collections.ArrayList
    $vistos = @{}
    $historial = @(Read-History)
    $extensiones = @('.lnk', '.url', '.bat', '.cmd', '.exe', '.ps1', '.vbs', '.js')

    foreach ($runPath in $RunKeys) {
        if (Test-Path -LiteralPath $runPath) {
            try {
                $run = Get-Item -LiteralPath $runPath -ErrorAction Stop
                foreach ($nombre in $run.GetValueNames()) {
                    if ([string]::IsNullOrWhiteSpace($nombre)) { continue }
                    $tipo = $run.GetValueKind($nombre).ToString()
                    if ($tipo -notin @('String', 'ExpandString')) {
                        $nombreSeguro = [regex]::Replace([string]$nombre, '[\x00-\x1F\x7F]', ' ')
                        Write-Warn (TF "Se omitió '{0}': su valor de inicio no es texto." @($nombreSeguro))
                        continue
                    }
                    $id = Get-StartupItemId -Fuente 'registro' -Identidad "$runPath|$nombre"
                    $valor = $run.GetValue($nombre, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                    $scope = if ($runPath -like 'HKLM:*') { 'equipo' } else { 'usuario' }
                    [void]$items.Add([pscustomobject]@{
                        Id = $id; Tipo = 'inicio-registro'; Nombre = $nombre
                        Fuente = (TF 'Registro de inicio ({0})' @((T $scope))); Estado = 'Activado'
                        Ruta = $runPath; NombreValor = $nombre; Valor = $valor; TipoValor = $tipo
                        Comando = [string]$valor; ArchivoOriginal = ''; ArchivoDeshabilitado = ''
                    })
                    $vistos[$id] = $true
                }
            }
            catch { Write-Warn (TF 'No se pudo leer el Registro de inicio: {0}' @($_.Exception.Message)) }
        }

        foreach ($entrada in $historial | Where-Object { $_.Tipo -eq 'inicio-registro' -and $_.Ruta -eq $runPath }) {
            $id = [string]$entrada.TweakId
            if ($vistos.ContainsKey($id)) { continue }
            try { Test-HistoryEntryMatchesCatalog -Entrada $entrada }
            catch { Write-Warn (TF 'Se ignoró una entrada Run no válida del historial: {0}' @($_.Exception.Message)); continue }
            if ((Get-RegState -Ruta $runPath -Nombre $entrada.NombreValor).Existe) { continue }
            $scope = if ($runPath -like 'HKLM:*') { 'equipo' } else { 'usuario' }
            [void]$items.Add([pscustomobject]@{
                Id = $id; Tipo = 'inicio-registro'; Nombre = $entrada.Nombre
                Fuente = (TF 'Registro de inicio ({0})' @((T $scope))); Estado = 'Desactivado'
                Ruta = $runPath; NombreValor = $entrada.NombreValor
                Valor = $entrada.ValorAnterior; TipoValor = $entrada.TipoValor
                Comando = [string]$entrada.ValorAnterior; ArchivoOriginal = ''; ArchivoDeshabilitado = ''
            })
        }
    }

    if ($StartupFolder -and (Test-Path -LiteralPath $StartupFolder)) {
        try {
            foreach ($archivo in (Get-ChildItem -LiteralPath $StartupFolder -File -Force -ErrorAction Stop)) {
                if ($archivo.Extension -notin $extensiones) { continue }
                $id = Get-StartupItemId -Fuente 'carpeta' -Identidad $archivo.FullName
                [void]$items.Add([pscustomobject]@{
                    Id = $id; Tipo = 'inicio-archivo'; Nombre = $archivo.BaseName
                    Fuente = 'Carpeta Inicio'; Estado = 'Activado'
                    Ruta = ''; NombreValor = ''; Valor = ''; TipoValor = ''
                    Comando = $archivo.FullName; ArchivoOriginal = $archivo.FullName
                    ArchivoDeshabilitado = ''
                })
                $vistos[$id] = $true
            }
        }
        catch { Write-Warn (TF 'No se pudo leer la carpeta Inicio del usuario: {0}' @($_.Exception.Message)) }
    }

    $archivosDeshabilitados = @{}
    foreach ($entrada in $historial) {
        if ($entrada.Tipo -eq 'inicio-archivo') {
            $archivosDeshabilitados[[string]$entrada.TweakId] = $entrada
        }
    }
    foreach ($id in @($archivosDeshabilitados.Keys)) {
        if ($vistos.ContainsKey($id)) { continue }
        $entrada = $archivosDeshabilitados[$id]
        try { Test-HistoryEntryMatchesCatalog -Entrada $entrada }
        catch { Write-Warn (TF 'Se ignoró un archivo de inicio no válido del historial: {0}' @($_.Exception.Message)); continue }
        if (-not (Test-Path -LiteralPath $entrada.ArchivoDeshabilitado)) { continue }
        if (Test-Path -LiteralPath $entrada.ArchivoOriginal) { continue }
        [void]$items.Add([pscustomobject]@{
            Id = $id; Tipo = 'inicio-archivo'
            Nombre = [System.IO.Path]::GetFileNameWithoutExtension($entrada.ArchivoOriginal)
            Fuente = 'Carpeta Inicio'; Estado = 'Desactivado'
            Ruta = ''; NombreValor = ''; Valor = ''; TipoValor = ''
            Comando = $entrada.ArchivoDeshabilitado
            ArchivoOriginal = $entrada.ArchivoOriginal
            ArchivoDeshabilitado = $entrada.ArchivoDeshabilitado
        })
    }

    if ($IncludeScheduledTasks) {
        if (-not (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue)) {
            Write-Warn 'El módulo Programador de tareas no está disponible; se omitieron las tareas programadas.'
        }
        else {
            try {
                foreach ($task in @(Get-ScheduledTask -ErrorAction Stop)) {
                    $taskPath = [string]$task.TaskPath
                    $taskName = [string]$task.TaskName
                    if (-not $taskPath -or -not $taskName -or $taskPath -match '\\Microsoft\\Windows\\') { continue }
                    $triggerTypes = @($task.Triggers | ForEach-Object { [string]$_.CimClass.CimClassName })
                    if (($triggerTypes -join ' ') -notmatch '(?i)Logon|Boot') { continue }

                    $xml = Export-ScheduledTask -TaskName $taskName -TaskPath $taskPath -ErrorAction Stop
                    $xmlHash = Get-GonixSha256Text -Text ([string]$xml)
                    $id = Get-StartupItemId -Fuente 'tarea' -Identidad "$taskPath|$taskName"
                    $entry = $historial | Where-Object {
                        $_.Tipo -eq 'tarea-programada' -and $_.TweakId -eq $id
                    } | Select-Object -Last 1
                    if ([string]$task.State -eq 'Disabled') {
                        if (-not $entry -or [string]$entry.XmlHash -cne $xmlHash) { continue }
                        try { Test-HistoryEntryMatchesCatalog -Entrada $entry }
                        catch { Write-Warn (TF 'Se ignoró una tarea no válida del historial: {0}' @($_.Exception.Message)); continue }
                        $state = 'Desactivado'
                    }
                    else { $state = 'Activado' }
                    $commands = @($task.Actions | ForEach-Object { if ($_.Execute) { [string]$_.Execute } })
                    [void]$items.Add([pscustomobject]@{
                        Id = $id; Tipo = 'tarea-programada'; Nombre = $taskName
                        Fuente = 'Tarea programada'; Estado = $state
                        Comando = ($commands -join '; ')
                        TaskPath = $taskPath; TaskName = $taskName; XmlHash = $xmlHash
                        Ruta = ''; NombreValor = ''; Valor = ''; TipoValor = ''
                        ArchivoOriginal = ''; ArchivoDeshabilitado = ''
                    })
                    $vistos[$id] = $true
                }
            }
            catch { Write-Warn (TF 'No se pudieron leer las tareas programadas: {0}' @($_.Exception.Message)) }
        }
    }

    return @($items | Sort-Object -Property Fuente, Nombre)
}

function Toggle-ScheduledStartupItem {
    param($Item)

    $task = Get-ScheduledTask -TaskName $Item.TaskName -TaskPath $Item.TaskPath -ErrorAction Stop
    $xml = Export-ScheduledTask -TaskName $Item.TaskName -TaskPath $Item.TaskPath -ErrorAction Stop
    $currentHash = Get-GonixSha256Text -Text ([string]$xml)
    if ($currentHash -cne [string]$Item.XmlHash) {
        throw 'La tarea cambió desde que se mostró; actualizá la lista antes de continuar.'
    }
    if ($Item.Estado -eq 'Desactivado') {
        $undo = Undo-Tweak -TweakId $Item.Id
        if ($undo.Total -eq 0 -or $undo.Fallos -gt 0) { throw 'No se pudo reactivar la tarea; revisá el historial.' }
        return
    }
    if ([string]$task.State -eq 'Disabled') { throw 'La tarea ya está desactivada; actualizá la lista.' }

    Start-Lote
    $changed = $false
    try {
        Disable-ScheduledTask -TaskName $Item.TaskName -TaskPath $Item.TaskPath -ErrorAction Stop | Out-Null
        $changed = $true
        Add-History @{
            Tipo = 'tarea-programada'; TweakId = $Item.Id; Nombre = $Item.Nombre
            TaskPath = $Item.TaskPath; TaskName = $Item.TaskName; XmlHash = $currentHash
        }
        Save-History
    }
    catch {
        $originalError = $_
        if ($changed) {
            try {
                $currentTask = Get-ScheduledTask -TaskName $Item.TaskName -TaskPath $Item.TaskPath -ErrorAction Stop
                $currentXml = Export-ScheduledTask -TaskName $Item.TaskName -TaskPath $Item.TaskPath -ErrorAction Stop
                if ([string]$currentTask.State -eq 'Disabled' -and
                    (Get-GonixSha256Text -Text ([string]$currentXml)) -ceq $currentHash) {
                    Enable-ScheduledTask -TaskName $Item.TaskName -TaskPath $Item.TaskPath -ErrorAction Stop | Out-Null
                }
            }
            catch { Write-Log "STARTUP TASK rollback $($Item.TaskPath)$($Item.TaskName): $($_.Exception.Message)" }
        }
        $script:Pendientes.Clear()
        throw $originalError
    }
}

function Toggle-StartupItem {
    param($Item)

    if ($Item.Tipo -eq 'tarea-programada') {
        Toggle-ScheduledStartupItem -Item $Item
        return
    }
    if ($Item.Estado -eq 'Desactivado') {
        $resultado = Undo-Tweak -TweakId $Item.Id
        if ($resultado.Total -eq 0) { throw 'No se encontró el historial necesario para reactivar este elemento.' }
        if ($resultado.Fallos -gt 0) { throw 'No se pudo reactivar el elemento; sigue registrado en el historial.' }
        return
    }

    Start-Lote
    try {
        if ($Item.Tipo -eq 'inicio-registro') {
            $actual = Get-RegState -Ruta $Item.Ruta -Nombre $Item.NombreValor
            if (-not $actual.Existe) { throw 'La entrada ya no está en el Registro; actualizá la lista.' }
            if ($actual.Tipo -ne $Item.TipoValor -or
                -not (Test-RegValueEqual -Actual $actual.Valor -Deseado $Item.Valor -Tipo $Item.TipoValor)) {
                throw 'La entrada cambió desde que se mostró; actualizá la lista antes de continuar.'
            }
            Remove-ItemProperty -LiteralPath $Item.Ruta -Name $Item.NombreValor -Force -ErrorAction Stop
            Add-History @{
                Tipo = 'inicio-registro'; TweakId = $Item.Id; Nombre = $Item.Nombre
                Ruta = $Item.Ruta; NombreValor = $Item.NombreValor
                Existia = $true; ValorAnterior = $actual.Valor; TipoValor = $actual.Tipo
            }
        }
        elseif ($Item.Tipo -eq 'inicio-archivo') {
            if (-not (Test-Path -LiteralPath $Item.ArchivoOriginal -PathType Leaf)) {
                throw 'El acceso directo o archivo ya no está en la carpeta Inicio; actualizá la lista.'
            }
            $deshabilitado = "$($Item.ArchivoOriginal).gonix-disabled"
            if (Test-Path -LiteralPath $deshabilitado) {
                throw "Ya existe un archivo de respaldo: $deshabilitado"
            }
            Move-Item -LiteralPath $Item.ArchivoOriginal -Destination $deshabilitado -ErrorAction Stop
            Add-History @{
                Tipo = 'inicio-archivo'; TweakId = $Item.Id; Nombre = $Item.Nombre
                ArchivoOriginal = $Item.ArchivoOriginal; ArchivoDeshabilitado = $deshabilitado
            }
        }
        else { throw 'Tipo de elemento de inicio desconocido.' }
    }
    finally { Save-History }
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
function Set-ServiceTweak {
    param([string]$Nombre, [int]$Start)
    $s = Get-ServiceStartup $Nombre
    if (-not $s) { throw "El servicio $Nombre no existe en este equipo." }
    if ($Start -eq 4) { Stop-Service -Name $Nombre -Force -ErrorAction SilentlyContinue }
    Set-ServiceStartup -Nombre $Nombre -Start $Start
    return @{ Servicio = $Nombre; Start = $s.Start; Delayed = $s.Delayed }
}

function Restore-ServiceTweak {
    param($Datos)
    Set-ServiceStartup -Nombre $Datos.Servicio -Start ([int]$Datos.Start) -Delayed ([bool]$Datos.Delayed)
    if ([int]$Datos.Start -eq 2) { Start-Service -Name $Datos.Servicio -ErrorAction SilentlyContinue }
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

function Get-CoreParkingPath {
    param([string]$Esquema)
    "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$Esquema\54533251-82be-4824-96c1-47b62ac9cc27\0cc5b647-c1df-4d3c-a8a1-4a6abb9d02ba"
}

function Get-CoreParkingAvailability {
    param([string]$Esquema)
    $salida = @(& powercfg.exe /query $Esquema 54533251-82be-4824-96c1-47b62ac9cc27 0cc5b647-c1df-4d3c-a8a1-4a6abb9d02ba 2>&1)
    $codigo = $LASTEXITCODE
    [pscustomobject]@{
        Disponible = ($codigo -eq 0)
        Codigo = $codigo
        Mensaje = ($salida | Out-String).Trim()
    }
}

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
            $s = Get-RegState $c.ruta $c.nombre
            if ($c.eliminar) {
                if ($s.Existe) { return $false }
                $estadoDesconocido = $true
                continue
            }
            if (-not $s.Existe) { return $false }
            $tipo = if ($c.tipoValor) { $c.tipoValor } else { 'DWord' }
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
    if ([int]$config.schemaVersion -ne 1 -or
        @($config.PSObject.Properties.Name | Where-Object { $_ -in @('schemaVersion','language','tweaks') }).Count -ne 3) {
        throw 'El esquema de configuración no es compatible.'
    }
    if (@((Get-GonixLanguages).Code) -notcontains [string]$config.language) {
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
    param([Parameter(Mandatory = $true)][string]$Path)

    $fullPath = [IO.Path]::GetFullPath($Path)
    if (Test-Path -LiteralPath $fullPath) { throw "El archivo ya existe y no se sobrescribió: $fullPath" }
    $directory = [IO.Path]::GetDirectoryName($fullPath)
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        throw "No existe la carpeta de destino: $directory"
    }
    $activeIds = @($script:Tweaks | Where-Object {
        (Test-TweakApplied -Tweak $_) -eq $true
    } | ForEach-Object { [string]$_.id } | Sort-Object -Unique)
    $config = [ordered]@{
        schemaVersion = 1
        exportedAt = (Get-Date).ToString('o')
        language = [string]$script:GonixLanguageCode
        tweaks = $activeIds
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
    return [pscustomobject]@{ Path = $fullPath; Tweaks = $activeIds.Count }
}

function Invoke-GonixConfigImport {
    param([Parameter(Mandatory = $true)][string]$Path)

    $config = Read-GonixConfig -Path $Path
    Write-Info (TF 'El archivo contiene {0} ajustes y el idioma {1}.' @($config.Tweaks.Count, $config.Language))
    Write-Info 'La importación agrega los ajustes seleccionados; no desactiva los que ya estén activos y no figuren en el archivo.'
    if ($config.Tweaks.Count -gt 0) {
        Write-Host ''
        foreach ($id in $config.Tweaks) {
            Write-Host (TF ' - {0}' @((T $script:TweakIndex[$id].nombre))) -ForegroundColor Gray
        }
    }
    if (-not (Confirm-Gonix '¿Importar esta configuración?')) { return $false }

    if ($config.Tweaks.Count -gt 0) {
        Invoke-TweakSet -Ids $config.Tweaks -Titulo (T 'Importar configuración') `
            -Descripcion (T 'Aplicar los ajustes incluidos en un archivo de configuración validado.') -Preconfirmed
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

function Invoke-TweakApply {
    param($Tweak)
    $res = [pscustomobject]@{ Id = $Tweak.id; Nombre = $Tweak.nombre; Estado = 'ok'; Mensaje = '' }
    if (-not $script:TweakIndex.ContainsKey([string]$Tweak.id)) {
        $script:TweakIndex[[string]$Tweak.id] = $Tweak
    }
    if ($script:ProtegeRyzenX3DDualCcd -and
        $Tweak.id -in @('ultimate-performance-plan', 'disable-core-parking')) {
        $res.Estado = 'omitido'
        $res.Mensaje = T 'No se aplicó energía máxima ni se desactivó Core Parking en un Ryzen 9 X3D de dos CCD.'
        Write-Warn $res.Mensaje
        Write-Log ("APLICAR {0}: omitido por Ryzen 9 X3D de dos CCD" -f $Tweak.id)
        return $res
    }
    if ($script:EsPortatil -and
        $Tweak.id -in @('ultimate-performance-plan', 'disable-core-parking')) {
        $res.Estado = 'omitido'
        $res.Mensaje = T 'No se aplicó Máximo rendimiento ni Core Parking en una notebook.'
        Write-Warn $res.Mensaje
        Write-Log ("APLICAR {0}: omitido en notebook" -f $Tweak.id)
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
                    $s = Get-RegState $c.ruta $c.nombre
                    if ($c.eliminar) {
                        if ($s.Existe) {
                            Remove-ItemProperty -LiteralPath $c.ruta -Name $c.nombre -Force -ErrorAction Stop
                            Add-History @{ Tipo = 'registro'; TweakId = $Tweak.id; Ruta = $c.ruta; Nombre = $c.nombre
                                           Existia = $true; ValorAnterior = $s.Valor; TipoValor = $s.Tipo }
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
        [switch]$Preconfirmed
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

    if ($pendientes.Count -gt 0 -and -not $script:PuntoOfrecido -and ($pendientes.Count -ge 3 -or $hayAlto)) {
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
        finally { Save-History }
    }

    if ($pendientes.Count -gt 0) {
        $aplicadosOk = @($resultados | Where-Object { $_.Estado -in @('ok', 'parcial') })
        $omitidos = @($resultados | Where-Object { $_.Estado -eq 'omitido' })
        $errores = @($resultados | Where-Object { $_.Estado -eq 'error' })
        Write-Host ''
        Write-Host (TF '   Resultado: {0} aplicado(s), {1} omitido(s), {2} con error.' @($aplicadosOk.Count, $omitidos.Count, $errores.Count)) -ForegroundColor White

        $idsOk = @($aplicadosOk | ForEach-Object { $_.Id })
        $reqs = @($pendientes | Where-Object { $idsOk -contains $_.id } | ForEach-Object { $_.requiere })
        if ($reqs -contains 'reinicio') { Write-Warn 'Reiniciá la PC para que todo tome efecto.' }
        elseif ($reqs -contains 'sesion') { Write-Warn 'Cerrá sesión y volvé a entrar para ver todos los cambios.' }
        if ($aplicadosOk.Count -gt 0) { Write-Info 'Podés revertirlo desde "Historial y deshacer".' }
    }
}
