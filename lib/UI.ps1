# ============================================================
#  UI.ps1 - Interfaz de consola (menús generados desde los JSON)
# ============================================================

function Write-Banner {
    Clear-Host
    Write-Host ''
    Write-Host '   ██████╗  ██████╗ ███╗   ██╗██╗██╗  ██╗' -ForegroundColor Cyan
    Write-Host '  ██╔════╝ ██╔═══██╗████╗  ██║██║╚██╗██╔╝' -ForegroundColor Cyan
    Write-Host '  ██║  ███╗██║   ██║██╔██╗ ██║██║ ╚███╔╝ ' -ForegroundColor Cyan
    Write-Host '  ██║   ██║██║   ██║██║╚██╗██║██║ ██╔██╗ ' -ForegroundColor Cyan
    Write-Host '  ╚██████╔╝╚██████╔╝██║ ╚████║██║██╔╝ ██╗' -ForegroundColor Cyan
    Write-Host '   ╚═════╝  ╚═════╝ ╚═╝  ╚═══╝╚═╝╚═╝  ╚═╝' -ForegroundColor Cyan
    Write-Host ''
    Write-Host ('        [ {0} ]  v{1}' -f (T 'Optimizador de Windows 11'), (Get-GonixVersion)) -ForegroundColor DarkGray
    if ($script:InfoSistema) {
        $resumenPC = TF 'PC: {0} | GPU: {1}' @($script:InfoSistema, $script:InfoGPU)
        foreach ($linea in (Format-WrappedLines -Texto $resumenPC -Sangria 3)) {
            Write-Host $linea -ForegroundColor DarkGray
        }
    }
    if ($script:InfoPlaca -or $script:InfoAlmacenamiento) {
        $componentes = TF 'Placa: {0} | Almacenamiento: {1}' @($script:InfoPlaca, $script:InfoAlmacenamiento)
        foreach ($linea in (Format-WrappedLines -Texto $componentes -Sangria 3)) {
            Write-Host $linea -ForegroundColor DarkGray
        }
    }
    Write-Host '   ════════════════════════════════════════════════════' -ForegroundColor DarkCyan
    Write-Host ''
}

function Show-SystemInfo {
    if ($script:BuildWindows -gt 0 -and $script:BuildWindows -lt 22000) {
        Write-Host (T '   Aviso: Gonix está pensado para Windows 11; algunos tweaks pueden no tener efecto.') -ForegroundColor Yellow
    }
}

function Show-GamingAdvisor {
    $diagnostico = Get-GamingDiagnostic

    Write-Banner
    Write-Host (T '   --- Asistente Gaming: recomendaciones ---') -ForegroundColor Magenta
    Write-Info 'El diagnóstico es de solo lectura; solo se guarda un ajuste si elegís GPU por juego.'
    Write-Host ''
    $gpuNames = @($diagnostico.GPU | ForEach-Object { $_.Nombre } | Where-Object { $_ })
    $gpuResumen = if ($gpuNames.Count -gt 0) { $gpuNames -join ', ' } else { 'No detectada' }
    Write-Host (TF '   Equipo: {0} | GPU: {1}' @((T $diagnostico.TipoEquipo), $gpuResumen)) -ForegroundColor White
    Write-Host (TF '   Modo Juego: {0}' @((T $diagnostico.ModoJuego))) -ForegroundColor White
    Write-Host (TF '   Captura GameDVR: {0}' @((T $diagnostico.CapturaJuego))) -ForegroundColor White
    Write-Host (TF '   HAGS: {0}' @((T $diagnostico.HAGS))) -ForegroundColor White
    Write-Host (TF '   Plan de energía: {0}' @((T $diagnostico.PlanEnergia))) -ForegroundColor White
    if ($null -ne $diagnostico.ModulosRAM) {
        Write-Host (TF '   Módulos de RAM detectados: {0}' @($diagnostico.ModulosRAM)) -ForegroundColor White
    }
    foreach ($speed in @($diagnostico.VelocidadesRAM)) {
        Write-Host (TF '   Velocidad de RAM informada: {0} MHz' @($speed)) -ForegroundColor White
    }
    foreach ($display in @($diagnostico.Pantallas)) {
        if ($display.CurrentHz -gt 0) {
            $maximo = if ($null -ne $display.MaximumHz) { TF ' (máximo informado: {0} Hz)' @($display.MaximumHz) } else { '' }
            Write-Host (TF '   Pantalla: {0} Hz{1}' @($display.CurrentHz, $maximo)) -ForegroundColor White
        }
    }

    Write-Host ''
    $recomendaciones = @(Get-GamingRecommendations -Diagnostico $diagnostico)
    foreach ($recomendacion in $recomendaciones) {
        $color = switch ($recomendacion.Nivel) {
            'BAJO' { 'Green' }
            'MEDIO' { 'Yellow' }
            'ALTO' { 'Red' }
            'PRECAUCIÓN' { 'Yellow' }
            default { 'Cyan' }
        }
        Write-Host (TF '   [{0}] {1}' @((T $recomendacion.Nivel), (T $recomendacion.Titulo))) -ForegroundColor $color
        Write-Info (TF 'Por qué: {0}' @((T $recomendacion.Motivo)))
        if ($recomendacion.Nivel -in @('MEDIO', 'ALTO', 'PRECAUCIÓN')) {
            Write-Warn (TF 'Ojo: {0}' @((T $recomendacion.Advertencia)))
        } else {
            Write-Info (TF 'Nota: {0}' @((T $recomendacion.Advertencia)))
        }
        Write-Host ''
    }

    foreach ($errorDiagnostico in $diagnostico.Errores) {
        Write-Warn (TF 'No se pudo leer un dato: {0}' @($errorDiagnostico))
    }

    Write-Info 'Para probar una sola opción, usá Tweaks individuales; el perfil Gaming aplica el conjunto completo.'
    Write-Info 'Para medir el efecto, usá el benchmark del juego con la misma escena antes y después de un solo cambio.'
    $gpuDoble = $diagnostico.EsPortatil -and @($diagnostico.GPU).Count -gt 1
    if ($gpuDoble) {
        Write-Info 'En esta notebook podés guardar una preferencia de alto rendimiento para el .exe de cada juego.'
    }
    Write-Host ''
    $prompt = if ($gpuDoble) {
        T '   C copiar diagnóstico | G preferencia GPU por juego | Enter volver'
    } else {
        T '   Presioná C para copiar el diagnóstico; Enter para volver'
    }
    $op = (Read-GonixInput $prompt).Trim()
    if ($op -match '^[cC]$') {
        try {
            Set-Clipboard -Value (Copy-GamingDiagnostic -Diagnostico $diagnostico) -ErrorAction Stop
            Write-Ok 'Diagnóstico copiado al portapapeles.'
        }
        catch {
            Write-Fail (TF 'No se pudo copiar el diagnóstico: {0}' @($_.Exception.Message))
            Write-Log "DIAGNOSTICO CLIPBOARD: $($_.Exception.Message)"
        }
        Wait-Enter
    }
    elseif ($gpuDoble -and $op -match '^[gG]$') {
        Set-GonixGameGpuPreference
    }
}

function Set-GonixGameGpuPreference {
    Write-Info 'Ingresá la ruta completa del .exe del juego. Windows guardará la preferencia de alto rendimiento para este usuario.'
    Write-Warn 'La preferencia no instala drivers ni garantiza qué adaptador elegirá cada fabricante.'
    $exePath = (Read-GonixInput '   Ruta del ejecutable (Enter cancela)').Trim().Trim('"')
    if (-not $exePath) { return }
    if (-not (Confirm-Gonix (TF "¿Configurar GPU de alto rendimiento para '{0}'?" @([IO.Path]::GetFileName($exePath))))) {
        return
    }
    try {
        $result = Set-GonixPerGameGpuPreference -ExePath $exePath
        if ($result.YaAplicada) { Write-Info 'La preferencia de alto rendimiento ya estaba configurada.' }
        else { Write-Ok 'Preferencia guardada; podés revertirla desde Historial y deshacer.' }
    }
    catch {
        Write-Fail (TF 'No se pudo configurar la preferencia de GPU: {0}' @($_.Exception.Message))
        Write-Log "GPU-PREFERENCE: $($_.Exception.Message)"
    }
    Wait-Enter
}

# ------------------------------------------------------------
#  Menú principal
# ------------------------------------------------------------
function Show-MainMenu {
    while ($true) {
        Write-Banner
        Show-SystemInfo
        Write-Host (T '   ¿Qué querés hacer?') -ForegroundColor White
        Write-Host ''
        Write-Host (T '   OPTIMIZAR') -ForegroundColor DarkCyan
        Write-MenuItem '1' 'Aplicar un perfil (Gaming, Recomendado y más)'
        Write-MenuItem '2' 'Elegir ajustes manualmente'
        Write-MenuItem '3' 'Ver recomendaciones para juegos'
        Write-Host ''
        Write-Host (T '   APLICACIONES') -ForegroundColor DarkCyan
        Write-MenuItem '4' 'Administrar aplicaciones'
        Write-Host ''
        Write-Host (T '   MANTENIMIENTO') -ForegroundColor DarkCyan
        Write-MenuItem '5' 'Ver historial y deshacer cambios'
        Write-MenuItem '6' 'Configurar actualizaciones de Windows'
        Write-MenuItem '7' 'Limpiar y reparar Windows'
        Write-MenuItem '8' 'Crear un punto de restauración'
        Write-MenuItem '9' 'Detectar ajustes revertidos'
        Write-Host ''
        Write-MenuItem 'K' 'Apoyar Gonix (voluntario)' 'DarkGray'
        Write-MenuItem 'L' 'Cambiar idioma' 'DarkGray'
        Write-MenuItem '0' 'Salir' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí una opción'
        try {
            switch ($op) {
                '1' { Show-ProfilesMenu }
                '2' { Show-TweaksMenu }
                '3' { Show-GamingAdvisor }
                '4' { Show-ApplicationsMenu }
                '5' { Show-HistoryMenu }
                '6' { Show-UpdateMenu }
                '7' { Show-MaintenanceMenu }
                '8' { Show-RestorePointMenu }
                '9' { Show-RevertedTweaksMenu }
                'k' { Show-GonixSupport }
                'l' { Show-LanguageMenu }
                '0' { Write-Host (TF '   ¡Chau, {0}!' @([Environment]::UserName)) -ForegroundColor Cyan; return }
                default { Write-Warn 'Opción inválida.'; Start-Sleep 1 }
            }
        }
        catch {
            Write-Fail (TF 'Error inesperado: {0}' @($_.Exception.Message))
            Write-Log "MENU $op : $($_.Exception.Message)"
            Wait-Enter
        }
    }
}

function Show-RevertedTweaksMenu {
    Write-Banner
    Write-Host (T '   --- Ajustes revertidos por Windows ---') -ForegroundColor Magenta
    Write-Info 'Gonix compara solo ajustes aplicados y guardados en el historial; no reaplica nada sin tu confirmación.'
    $reverted = @(Get-GonixRevertedTweaks)
    if ($reverted.Count -eq 0) {
        Write-Ok 'No se detectaron ajustes guardados por Gonix que hayan cambiado.'
        Write-Host ''; Wait-Enter
        return
    }

    Write-Host ''
    for ($i = 0; $i -lt $reverted.Count; $i++) {
        Write-Host (TF '   {0,2}. {1} (último cambio: {2})' @(($i + 1), (T $reverted[$i].Nombre), $reverted[$i].Fecha)) -ForegroundColor Yellow
    }
    Write-Host ''
    Write-Info 'Elegí los números de los ajustes que querés volver a aplicar (ej: 1,3). Enter cancela.'
    $op = (Read-GonixInput '   Tu elección').Trim()
    if ($op) {
        $indices = @(ConvertTo-Indices -Texto $op -Max $reverted.Count)
        if ($indices.Count -eq 0) {
            Write-Warn 'No entendí esa selección.'
        }
        else {
            $ids = @($indices | ForEach-Object { $reverted[$_].Id })
            Invoke-TweakSet -Ids $ids -Titulo (T 'Reaplicar ajustes revertidos') `
                -Descripcion (T 'Windows cambió valores que Gonix había aplicado; se volverán a aplicar solo los seleccionados.')
        }
    }
    else { Write-Info 'Operación cancelada.' }
    Write-Host ''; Wait-Enter
}

function Show-LanguageMenu {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Idioma de Gonix ---') -ForegroundColor Magenta
        Write-Info 'Elegí el idioma de la aplicación. La preferencia se guarda en este equipo.'
        Write-Host ''
        $languages = @(Get-GonixLanguages)
        for ($i = 0; $i -lt $languages.Count; $i++) {
            $marker = if ($languages[$i].Code -eq $script:GonixLanguageCode) { T ' [actual]' } else { '' }
            Write-MenuItem ($i + 1) ($languages[$i].NativeName + $marker)
        }
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí un idioma'
        if ([string]::IsNullOrWhiteSpace($op) -or $op -eq '0') { return }
        $n = 0
        if (-not [int]::TryParse($op, [ref]$n) -or $n -lt 1 -or $n -gt $languages.Count) {
            Write-Warn 'Opción inválida.'
            Start-Sleep 1
            continue
        }

        try {
            Set-GonixLanguage -LanguageCode $languages[$n - 1].Code
            Apply-GonixCatalogLocalization
            Write-Ok (TF 'Idioma cambiado a {0}.' @($languages[$n - 1].NativeName))
            Write-Log "IDIOMA: $($languages[$n - 1].Code)"
        }
        catch {
            Write-Fail (TF 'No se pudo cambiar el idioma: {0}' @($_.Exception.Message))
            Write-Log "IDIOMA: $($_.Exception.Message)"
        }
        Write-Host ''
        Wait-Enter
        return
    }
}

function Show-GonixSupport {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Apoyar Gonix ---') -ForegroundColor Magenta
        Write-Info 'El apoyo es voluntario; Gonix sigue siendo gratis y no mide el uso.'
        Write-Host ''
        Write-MenuItem '1' 'Ko-fi'
        Write-MenuItem '2' 'Ceneka'
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí dónde apoyar'
        switch ($op) {
            '1' { Open-GonixSupportLink -Plataforma 'Ko-fi' -Url 'https://ko-fi.com/gonix' }
            '2' { Open-GonixSupportLink -Plataforma 'Ceneka' -Url 'https://ceneka.net/gonnsttar' }
            '0' { return }
            default { Write-Warn 'Opción inválida.'; Start-Sleep 1 }
        }
    }
}

function Open-GonixSupportLink {
    param([string]$Plataforma, [string]$Url)

    try {
        Start-Process -FilePath $Url -ErrorAction Stop
        Write-Info (TF '{0} se abrió en el navegador.' @($Plataforma))
    }
    catch {
        Write-Fail (TF 'No se pudo abrir {0}: {1}' @($Plataforma, $_.Exception.Message))
        Write-Info (TF 'Podés abrir este enlace manualmente: {0}' @($Url))
        Write-Log "APOYO ${Plataforma}: $($_.Exception.Message)"
    }
    Write-Host ''
    Wait-Enter
}

function Show-ApplicationsMenu {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Aplicaciones ---') -ForegroundColor Magenta
        Write-Host ''
        Write-MenuItem '1' 'Programas y actualizaciones'
        Write-MenuItem '2' 'Administrar programas al iniciar'
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí una opción'
        switch ($op) {
            '1' { Show-AppInstaller }
            '2' { Show-StartupMenu }
            '0' { return }
            default { Write-Warn 'Opción inválida.'; Start-Sleep 1 }
        }
    }
}

function Show-StartupMenu {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Programas al iniciar ---') -ForegroundColor Magenta
        Write-Info 'Incluye Run del usuario/equipo, la carpeta Inicio del usuario y tareas de inicio de sesión o arranque ajenas a Windows.'
        Write-Info 'No desinstala programas ni modifica servicios; las tareas Microsoft\Windows se excluyen.'
        Write-Warn 'Desactivar una entrada puede impedir que una app se abra o sincronice automáticamente.'
        Write-Host ''

        try { $items = @(Get-StartupItems -IncludeScheduledTasks $true) }
        catch {
            Write-Fail (TF 'No se pudo leer el inicio de Windows: {0}' @($_.Exception.Message))
            Write-Host ''; Wait-Enter
            continue
        }
        if ($items.Count -eq 0) {
            Write-Info 'No se encontraron programas de inicio para este usuario.'
            Write-Host ''; Wait-Enter
            return
        }

        for ($i = 0; $i -lt $items.Count; $i++) {
            $item = $items[$i]
            $nombre = [regex]::Replace([string]$item.Nombre, '[\x00-\x1F\x7F]', ' ')
            $estado = if ($item.Estado -eq 'Activado') { 'ON' } else { 'OFF' }
            $color = if ($item.Estado -eq 'Activado') { 'Green' } else { 'DarkGray' }
            Write-Host (TF '   {0,2}. [{1}] {2}  -  {3}' @(($i + 1), $estado, (T $nombre), (T $item.Fuente))) -ForegroundColor $color
        }

        Write-Host ''
        Write-Info 'Elegí un número para activar o desactivar. "d 2" muestra la ubicación del elemento.'
        Write-Info 'Podés elegir varios (ej: 1,3). Enter o 0 para volver.'
        Write-Host ''
        $op = (Read-GonixInput '   Tu elección').Trim()
        if ($op -eq '' -or $op -eq '0') { return }

        if ($op -match '^[dD]\s*(\d{1,3})$') {
            $n = [int]$Matches[1]
            if ($n -lt 1 -or $n -gt $items.Count) {
                Write-Warn 'Número inválido.'
            }
            else {
                $item = $items[$n - 1]
                Write-Host ''
                Write-Host ("   " + (T $item.Nombre)) -ForegroundColor Cyan
                $ubicacion = [regex]::Replace([string]$item.Comando, '[\x00-\x1F\x7F]', ' ')
                Write-Info (TF 'Ubicación o comando: {0}' @($ubicacion))
            }
            Write-Host ''; Wait-Enter
            continue
        }

        $indices = @(ConvertTo-Indices -Texto $op -Max $items.Count)
        if ($indices.Count -eq 0) {
            Write-Warn 'No entendí esa selección.'
            Start-Sleep 1
            continue
        }
        foreach ($indice in $indices) {
            $item = $items[$indice]
            $accion = if ($item.Estado -eq 'Activado') { 'desactivar' } else { 'volver a activar' }
            $nombreSeguro = [regex]::Replace([string]$item.Nombre, '[\x00-\x1F\x7F]', ' ')
            if (-not (Confirm-Gonix (TF "¿{0} '{1}'?" @($accion, $nombreSeguro)))) { continue }
            try {
                Toggle-StartupItem -Item $item
                $estadoFinal = if ($item.Estado -eq 'Activado') { 'desactivado' } else { 'activado' }
                Write-Ok (TF "'{0}' {1}." @($nombreSeguro, $estadoFinal))
            }
            catch {
                Write-Fail (TF "No se pudo cambiar '{0}': {1}" @($nombreSeguro, $_.Exception.Message))
                Write-Log "INICIO $($item.Id): $($_.Exception.Message)"
            }
        }
        Write-Host ''; Wait-Enter
    }
}

# ------------------------------------------------------------
#  Perfiles
# ------------------------------------------------------------
function Format-WrappedLines {
    param(
        [string]$Texto,
        [int]$Sangria = 7
    )
    if ([string]::IsNullOrWhiteSpace($Texto)) { return @() }
    $anchoVentana = try { [Console]::WindowWidth } catch { 100 }
    $maxAncho = [Math]::Max(36, $anchoVentana - $Sangria - 2)
    $prefijo = ' ' * $Sangria
    $palabras = $Texto -split '\s+'
    $lineas = New-Object System.Collections.Generic.List[string]
    $actual = ''

    foreach ($w in $palabras) {
        if ([string]::IsNullOrWhiteSpace($w)) { continue }
        $candidato = if ($actual) { "$actual $w" } else { $w }
        if ($candidato.Length -le $maxAncho) {
            $actual = $candidato
        }
        else {
            if ($actual) { $lineas.Add("$prefijo$actual") }
            $actual = $w
        }
    }
    if ($actual) { $lineas.Add("$prefijo$actual") }
    return @($lineas)
}

# ------------------------------------------------------------
#  Perfiles
# ------------------------------------------------------------
function Export-GonixCustomProfile {
    param($Profile)

    $ids = @($Profile.tweaks)
    foreach ($id in $ids) {
        $tweak = Get-TweakById $id
        Write-Host ("   {0} · {1}" -f $id, $tweak.nombre)
    }
    $query = (Read-GonixInput '   IDs que querés excluir, separados por coma (Enter para conservar todos)').Trim()
    $excluded = @($query -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if (@($excluded | Where-Object { $_ -notin $ids }).Count -gt 0) {
        Write-Warn 'La selección incluye un ajuste que no está en el perfil.'
        return
    }
    $path = (Read-GonixInput '   Ruta del archivo JSON nuevo (Enter para cancelar)').Trim()
    if (-not $path) { return }
    $selection = @($ids | Where-Object { $_ -notin $excluded })
    $result = Export-GonixConfig -Path $path -Ids $selection
    Write-Ok (TF 'Configuración exportada: {0} ({1} ajustes).' @($result.Path, $result.Tweaks))
}

function Show-ProfilesMenu {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Perfiles ---') -ForegroundColor Magenta
        Write-Host ''
        for ($i = 0; $i -lt $script:Perfiles.Count; $i++) {
            $p = $script:Perfiles[$i]
            Write-MenuItem ($i + 1) (TF '{0} ({1} ajustes)' @($p.nombre, @($p.tweaks).Count))
            foreach ($l in (Format-WrappedLines -Texto $p.descripcion -Sangria 7)) {
                Write-Host $l -ForegroundColor DarkGray
            }
            Write-Host ''
        }
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Info 'C seguido del número guarda una copia personalizada (ej: C 2).'
        Write-MenuItem 'I' 'Importar configuración'
        Write-Host ''
        $op = Read-GonixInput '   Elegí un perfil'
        if ([string]::IsNullOrWhiteSpace($op) -or $op -eq '0') { return }
        if ($op.Trim() -eq 'i') {
            try {
                $path = (Read-GonixInput '   Ruta de la configuración JSON (Enter para cancelar)').Trim()
                if ($path) { [void](Invoke-GonixConfigImport -Path $path) }
            }
            catch { Write-Fail $_.Exception.Message }
            Wait-Enter
            continue
        }
        $custom = $op -match '^\s*c\s+(\d{1,3})\s*$'
        if ($custom) { $op = $Matches[1] }
        $n = 0
        if (-not [int]::TryParse($op, [ref]$n) -or $n -lt 1 -or $n -gt $script:Perfiles.Count) {
            Write-Warn 'Opción inválida.'; Start-Sleep 1; continue
        }
        $p = $script:Perfiles[$n - 1]
        if ($custom) {
            try { Export-GonixCustomProfile -Profile $p }
            catch { Write-Fail $_.Exception.Message }
            Wait-Enter
            continue
        }
        Invoke-TweakSet -Ids @($p.tweaks) -Titulo (TF 'Perfil: {0}' @($p.nombre)) -Descripcion $p.descripcion
        Write-Host ''
        Wait-Enter
    }
}

# ------------------------------------------------------------
#  Tweaks individuales (menú genérico por categoría)
# ------------------------------------------------------------
function Show-TweaksMenu {
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Tweaks individuales ---') -ForegroundColor Magenta
        Write-Host ''
        Write-MenuItem '1' (TF 'Privacidad ({0} tweaks)' @(@(Get-TweaksByCategory 'privacidad').Count))
        Write-MenuItem '2' (TF 'Sistema ({0} tweaks)' @(@(Get-TweaksByCategory 'sistema').Count))
        Write-MenuItem '3' (TF 'Rendimiento y red ({0} tweaks)' @(@(Get-TweaksByCategory 'rendimiento').Count))
        Write-MenuItem '4' 'Desinstalar apps preinstaladas'
        Write-MenuItem '5' (TF 'ZONA DE PELIGRO ({0} tweaks avanzados)' @(@(Get-TweaksByCategory 'avanzado').Count)) 'Red'
        Write-MenuItem 'B' 'Buscar ajustes'
        Write-MenuItem '0' 'Volver' 'DarkGray'
        Write-Host ''
        $op = Read-GonixInput '   Elegí una categoría'
        switch ($op) {
            '1' { Show-TweakCategory -Categoria 'privacidad'  -Titulo 'Privacidad' }
            '2' { Show-TweakCategory -Categoria 'sistema'     -Titulo 'Sistema' }
            '3' { Show-TweakCategory -Categoria 'rendimiento' -Titulo 'Rendimiento y red' }
            '4' { Show-BloatwareMenu }
            '5' { Show-TweakCategory -Categoria 'avanzado' -Titulo 'ZONA DE PELIGRO' `
                    -Aviso "Pueden causar inestabilidad, calor o consumo excesivo. Solo para usuarios avanzados.`nCada cambio se puede deshacer desde el historial." }
            'b' {
                $query = (Read-GonixInput '   Nombre, descripción o identificador').Trim()
                if ($query) { Show-TweakCategory -Titulo (TF 'Resultados de búsqueda: {0}' @($query)) -Query $query }
            }
            '0' { return }
            default { Write-Warn 'Opción inválida.'; Start-Sleep 1 }
        }
    }
}

function Show-TweakCategory {
    param([string]$Categoria, [string]$Titulo, [string]$Aviso = '', [string]$Query)
    while ($true) {
        Write-Banner
        Write-Host (TF '   --- {0} ---' @((T $Titulo))) -ForegroundColor Magenta
        if ($Aviso) { foreach ($l in ($Aviso -split "`n")) { Write-Host ("   " + (T $l)) -ForegroundColor Yellow } }
        Write-Host ''
        $lista = if ($Query) {
            $pattern = '*' + [WildcardPattern]::Escape($Query) + '*'
            @($script:Tweaks | Where-Object { $_.id -like $pattern -or $_.nombre -like $pattern -or $_.descripcion -like $pattern })
        }
        else { @(Get-TweaksByCategory $Categoria) }
        $lista = @($lista | Where-Object { $null -ne $_ })
        if ($lista.Count -eq 0) {
            Write-Info 'No se encontraron ajustes.'
            Wait-Enter
            return
        }
        for ($i = 0; $i -lt $lista.Count; $i++) {
            $t = $lista[$i]
            $e = Get-TweakAppliedState $t
            if ($e -eq $true)      { $marca = '[ON]'; $color = 'Green' }
            elseif ($e -eq $false) { $marca = '[  ]'; $color = Get-RiskColor $t }
            else                   { $marca = '[??]'; $color = Get-RiskColor $t }
            Write-Host (TF '   {0,2}. {1} {2}{3}' @(($i + 1), $marca, $t.nombre, (Get-RiskSuffix $t))) -ForegroundColor $color
        }
        Write-Host ''
        Write-Info '[ON] aplicado   [  ] pendiente   [??] no se puede detectar'
        Write-Info 'Escribí números para activar o desactivar (ej: 1,3,5-7)  |  "d 3" = ver detalle del 3'
        if ($Categoria -and $Categoria -ne 'avanzado') { Write-Info '"A" = aplicar todos los pendientes de riesgo bajo' }
        Write-Info 'Enter o 0 para volver'
        Write-Host ''
        $op = (Read-GonixInput '   Tu elección').Trim()
        if ($op -eq '' -or $op -eq '0') { return }

        if ($op -match '^[dD]\s*(\d{1,3})$') {
            $n = [int]$Matches[1]
            if ($n -ge 1 -and $n -le $lista.Count) { Show-TweakDetail $lista[$n - 1] } else { Write-Warn 'Número inválido.' }
            Wait-Enter
            continue
        }

        if ($op -match '^[aA]$') {
            if (-not $Categoria -or $Categoria -eq 'avanzado') { Write-Warn 'Elegí los ajustes por número.'; continue }
            $ids = @($lista | Where-Object { $_.riesgo -eq 'bajo' } | ForEach-Object { $_.id })
            Invoke-TweakSet -Ids $ids -Titulo "${Titulo}: todos los de riesgo bajo"
            Write-Host ''; Wait-Enter
            continue
        }

        $idx = @(ConvertTo-Indices -Texto $op -Max $lista.Count)
        if ($idx.Count -eq 0) { Write-Warn 'No entendí esa selección.'; Start-Sleep 1; continue }
        $ids = @($idx | ForEach-Object { $lista[$_].id })
        Invoke-TweakSet -Ids $ids -Alternar
        Write-Host ''; Wait-Enter
    }
}

# ------------------------------------------------------------
#  Historial y deshacer
# ------------------------------------------------------------
function Show-HistoryMenu {
    $filter = ''
    while ($true) {
        Write-Banner
        Write-Host (T '   --- Historial y deshacer ---') -ForegroundColor Magenta
        Write-Host ''
        $lotes = @(Get-Lotes)
        if ($lotes.Count -eq 0) {
            Write-Info 'Todavía no hay cambios registrados.'
            Write-Host ''; Wait-Enter; return
        }
        if ($filter) {
            $pattern = '*' + [WildcardPattern]::Escape($filter) + '*'
            $lotes = @($lotes | Where-Object { $_.Fecha -like $pattern -or $_.Nombres -like $pattern })
            if ($lotes.Count -eq 0) { Write-Info 'No hay cambios que coincidan con el filtro.' }
        }
        for ($i = 0; $i -lt $lotes.Count; $i++) {
            $l = $lotes[$i]
            Write-Host (TF '   [{0}] {1}  -  {2} cambio(s)' @(($i + 1), $l.Fecha, $l.Cambios)) -ForegroundColor White
            $nombres = $l.Nombres
            if ($nombres.Length -gt 110) { $nombres = $nombres.Substring(0, 107) + '...' }
            Write-Host "       $nombres" -ForegroundColor DarkGray
        }
        Write-Host ''
        Write-Info 'Elegí el número a deshacer: se revierten todos los cambios de ese lote.'
        Write-MenuItem 'F' 'Filtrar por fecha o ajuste'
        Write-MenuItem 'R' 'Restaurar todos los cambios registrados'
        Write-Info 'Enter o 0 para volver.'
        $op = Read-GonixInput '   Tu elección'
        if ([string]::IsNullOrWhiteSpace($op) -or $op -eq '0') { return }
        if ($op -eq 'f') {
            $filter = (Read-GonixInput '   Fecha o ajuste (Enter para limpiar el filtro)').Trim()
            continue
        }
        if ($op -eq 'r') {
            if (-not (Confirm-Gonix '¿Revertir todos los cambios registrados por Gonix?')) { continue }
            $all = Undo-Lote -All
            Write-Info ("Revertidos: {0} de {1} cambios registrados." -f $all.Ok, $all.Total)
            Wait-Enter
            continue
        }
        $n = 0
        if (-not [int]::TryParse($op, [ref]$n) -or $n -lt 1 -or $n -gt $lotes.Count) {
            Write-Warn 'Opción inválida.'; Start-Sleep 1; continue
        }
        if (-not (Confirm-Gonix (TF '¿Deshacer el lote del {0}?' @($lotes[$n - 1].Fecha)))) { continue }
        $r = @(Undo-Lote -Lote $lotes[$n - 1].Lote) | Select-Object -Last 1
        Write-Host ''
        if ($r.Fallos -eq 0) { Write-Ok (TF 'Se revirtieron {0} cambio(s).' @($r.Ok)) }
        else { Write-Warn (TF 'Se revirtieron {0} de {1}. Los que fallaron siguen en el historial.' @($r.Ok, $r.Total)) }
        Write-Info 'Algunos cambios se ven recién al reiniciar o cerrar sesión.'
        Write-Host ''; Wait-Enter
    }
}
