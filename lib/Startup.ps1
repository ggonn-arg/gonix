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

    Invoke-WithHistoryLock {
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
        finally { Save-HistoryOrRollback }
    }
}
