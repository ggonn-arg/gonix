$ErrorActionPreference = 'Stop'

Describe 'Gonix suite' {
    BeforeAll {
        $script:root = Split-Path -Parent $PSScriptRoot
        $script:GonixRoot = $script:root
        $script:GonixTestDataRoot = Join-Path $env:TEMP ("gonix-pester-" + [guid]::NewGuid())
        New-Item -ItemType Directory -Path $script:GonixTestDataRoot -Force | Out-Null

        . (Join-Path $script:root 'lib\Helpers.ps1')
        . (Join-Path $script:root 'lib\Backup.ps1')
        . (Join-Path $script:root 'lib\Core.ps1')
        . (Join-Path $script:root 'lib\Mantenimiento.ps1')
        . (Join-Path $script:root 'lib\UI.ps1')

        $script:testKey = 'HKCU:\Software\GonixPester'
        if (Test-Path -LiteralPath $script:testKey) {
            Remove-Item -LiteralPath $script:testKey -Recurse -Force
        }
        New-Item -Path $script:testKey -Force | Out-Null
    }

    AfterAll {
        if (Test-Path -LiteralPath $script:testKey) {
            Remove-Item -LiteralPath $script:testKey -Recurse -Force
        }
        if ($script:GonixTestDataRoot -and (Test-Path -LiteralPath $script:GonixTestDataRoot)) {
            Remove-Item -LiteralPath $script:GonixTestDataRoot -Recurse -Force
        }
        $script:GonixTestDataRoot = $null
    }

Describe 'Historial de tweaks de registro' {
    BeforeEach {
        if (Test-Path -LiteralPath $script:testKey) {
            Remove-Item -LiteralPath $script:testKey -Recurse -Force
        }
        New-Item -Path $script:testKey -Force | Out-Null
        Write-History -Lista @()
        if (Test-Path -LiteralPath (Get-GonixPendingRegistryPath)) {
            Remove-Item -LiteralPath (Get-GonixPendingRegistryPath) -Force
        }
        Start-Lote
    }

    It 'recupera una interrupción del registro <Case>' -ForEach @(
        @{ Case = 'antes de escribir'; Actual = 7; Expected = 'sin-cambios'; Count = 0 }
        @{ Case = 'después de escribir'; Actual = 1; Expected = 'registrado'; Count = 1 }
    ) {
        $change = @{ ruta = $script:testKey; nombre = 'Interrupted'; valor = 1; tipoValor = 'DWord' }
        $script:TweakIndex['test-interrupted'] = @{ id = 'test-interrupted'; tipo = 'registro'; cambios = @($change) }
        Set-RegValue -Ruta $change.ruta -Nombre $change.nombre -Valor 7
        Start-GonixRegistryChange -TweakId 'test-interrupted' -Change $change `
            -Previous (Get-RegState $change.ruta $change.nombre -Strict) -DesiredType DWord
        Set-RegValue -Ruta $change.ruta -Nombre $change.nombre -Valor $Actual

        Resolve-GonixRegistryChange | Should -Be $Expected
        Test-Path -LiteralPath (Get-GonixPendingRegistryPath) | Should -BeFalse
        @(Read-History).Count | Should -Be $Count
        (Get-RegState $change.ruta $change.nombre).Valor | Should -Be $Actual
        if ($Count) {
            (Undo-Tweak -TweakId 'test-interrupted').Ok | Should -Be 1
            (Get-RegState $change.ruta $change.nombre).Valor | Should -Be 7
        }
    }

    It 'conserva cambios externos y permite descartar el pendiente con confirmación' {
        $change = @{ ruta = $script:testKey; nombre = 'ExternalEdit'; valor = 1; tipoValor = 'DWord' }
        $script:TweakIndex['test-external-edit'] = @{ id = 'test-external-edit'; tipo = 'registro'; cambios = @($change) }
        Set-RegValue -Ruta $change.ruta -Nombre $change.nombre -Valor 7
        Start-GonixRegistryChange -TweakId 'test-external-edit' -Change $change `
            -Previous (Get-RegState $change.ruta $change.nombre -Strict) -DesiredType DWord
        Set-RegValue -Ruta $change.ruta -Nombre $change.nombre -Valor 42

        { Resolve-GonixRegistryChange } | Should -Throw '*fuera de Gonix*'
        Test-Path -LiteralPath (Get-GonixPendingRegistryPath) | Should -BeTrue
        (Get-RegState $change.ruta $change.nombre).Valor | Should -Be 42
        Mock Confirm-Gonix { $true }
        Resolve-GonixRegistryChange -ConfirmarDescarte | Should -Be 'descartado'
        Test-Path -LiteralPath (Get-GonixPendingRegistryPath) | Should -BeFalse
        (Get-RegState $change.ruta $change.nombre).Valor | Should -Be 42
        @(Read-History).Count | Should -Be 0
    }

    It 'no duplica una entrada si el historial se guardó antes de quitar el pendiente' {
        $change = @{ ruta = $script:testKey; nombre = 'AlreadyCommitted'; valor = 1; tipoValor = 'DWord' }
        $script:TweakIndex['test-committed'] = @{ id = 'test-committed'; tipo = 'registro'; cambios = @($change) }
        Start-GonixRegistryChange -TweakId 'test-committed' -Change $change `
            -Previous (Get-RegState $change.ruta $change.nombre -Strict) -DesiredType DWord
        $pending = Read-JsonObject -Ruta (Get-GonixPendingRegistryPath)
        Write-History -Lista @($pending.Entrada)

        Resolve-GonixRegistryChange | Should -Be 'registrado'
        Test-Path -LiteralPath (Get-GonixPendingRegistryPath) | Should -BeFalse
        @(Read-History).Count | Should -Be 1
    }

    It 'no aplica el ajuste si no se puede persistir su estado anterior' {
        $change = @{ ruta = $script:testKey; nombre = 'BeforeWrite'; valor = 1; tipoValor = 'DWord' }
        $tweak = @{ id = 'test-journal-failure'; tipo = 'registro'; cambios = @($change) }
        Mock Write-GonixProtectedJson { throw 'Disco no disponible.' }
        $result = Invoke-TweakApply -Tweak $tweak
        $result.Estado | Should -Be 'error'
        (Get-RegState $change.ruta $change.nombre).Existe | Should -BeFalse
    }

    It 'reintenta guardar un ajuste aplicado sin perder el historial de versiones anteriores' {
        Write-History -Lista @([pscustomobject]@{ TweakId = 'legacy'; Lote = 'old' })
        $change = @{ ruta = $script:testKey; nombre = 'RetryHistory'; valor = 1; tipoValor = 'DWord' }
        $tweak = @{ id = 'test-retry-history'; tipo = 'registro'; cambios = @($change) }
        $script:rejectRecoverySave = $true
        Mock Write-History { throw 'Disco no disponible.' } -ParameterFilter { $script:rejectRecoverySave }

        (Invoke-TweakApply -Tweak $tweak).Estado | Should -Be 'error'
        (Get-RegState $change.ruta $change.nombre).Valor | Should -Be 1
        Test-Path -LiteralPath (Get-GonixPendingRegistryPath) | Should -BeTrue
        $script:rejectRecoverySave = $false

        Resolve-GonixRegistryChange | Should -Be 'registrado'
        ((Read-History).TweakId -join ',') | Should -Be 'legacy,test-retry-history'
        Test-Path -LiteralPath (Get-GonixPendingRegistryPath) | Should -BeFalse
    }

    It 'conserva la entrada si Windows rechaza eliminar el valor durante deshacer' {
        $tweak = @{
            id = 'test-undo-delete-failure'; nombre = 'Prueba'; tipo = 'registro'
            cambios = @(@{ ruta = $script:testKey; nombre = 'UndoDenied'; valor = 1; tipoValor = 'DWord' })
        }
        $script:TweakIndex[$tweak.id] = $tweak
        Set-RegValue -Ruta $script:testKey -Nombre 'UndoDenied' -Valor 1
        Add-History @{
            Tipo = 'registro'; TweakId = $tweak.id; Ruta = $script:testKey
            Nombre = 'UndoDenied'; Existia = $false; TipoValor = 'DWord'
        }
        Save-History
        Mock Remove-ItemProperty { throw 'Acceso denegado.' } -ParameterFilter { $Name -eq 'UndoDenied' }

        $result = Undo-Tweak -TweakId $tweak.id

        $result.Ok | Should -Be 0
        $result.Fallos | Should -Be 1
        @(Read-History).Count | Should -Be 1
        Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'UndoDenied' | Should -Be 1
    }

    It 'conserva el orden de las entradas cuando solo se revierte parte de un lote' {
        $entries = @(
            [pscustomobject]@{ Lote = 'target'; TweakId = 'primero' }
            [pscustomobject]@{ Lote = 'target'; TweakId = 'segundo' }
            [pscustomobject]@{ Lote = 'target'; TweakId = 'tercero' }
            [pscustomobject]@{ Lote = 'newer'; TweakId = 'otro' }
        )
        Write-History -Lista $entries
        Mock Invoke-HistoryUndoEntry {
            if ($Entrada.TweakId -ne 'segundo') { throw 'No se pudo revertir.' }
        }

        $result = Undo-Lote -Lote 'target'

        $result.Ok | Should -Be 1
        $result.Fallos | Should -Be 2
        ((Read-History).TweakId -join ',') | Should -Be 'primero,tercero,otro'
    }

    It 'revierte el lote si no se puede persistir el historial' {
        $tweak = @{
            id = 'test-save-rollback'; nombre = 'Prueba'; tipo = 'registro'
            cambios = @(@{ ruta = $script:testKey; nombre = 'SaveRollback'; valor = 1; tipoValor = 'DWord' })
        }
        $script:TweakIndex[$tweak.id] = $tweak
        Set-RegValue -Ruta $script:testKey -Nombre 'SaveRollback' -Valor 1
        Add-History @{
            Tipo = 'registro'; TweakId = $tweak.id; Ruta = $script:testKey
            Nombre = 'SaveRollback'; Existia = $false; TipoValor = 'DWord'
        }
        Mock Write-History { throw 'Disco no disponible.' }

        { Save-HistoryOrRollback } | Should -Throw '*Se revirtieron los cambios*'
        (Get-RegState -Ruta $script:testKey -Nombre 'SaveRollback').Existe | Should -BeFalse
        $script:Pendientes.Count | Should -Be 0
    }

    AfterEach {
        if (Test-Path -LiteralPath $script:testKey) {
            Remove-Item -LiteralPath $script:testKey -Recurse -Force
        }
    }

    It 'guarda ruta, valor anterior y tipo al aplicar' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'TestValue' -Value 7 -Type DWord

        $tweak = [pscustomobject]@{
            id = 'test-existing'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'TestValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }

        $result = Invoke-TweakApply -Tweak $tweak
        $result.Estado | Should -Be 'ok'
        Save-History

        $entry = @(Read-History)[-1]
        $entry.Tipo | Should -Be 'registro'
        $entry.TweakId | Should -Be 'test-existing'
        $entry.Ruta | Should -Be $script:testKey
        $entry.Nombre | Should -Be 'TestValue'
        $entry.Existia | Should -BeTrue
        $entry.ValorAnterior | Should -Be 7
        $entry.TipoValor | Should -Be 'DWord'
    }

    It 'omite la escritura de un valor de registro que ya coincide' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'AlreadySet' -Value 0 -Type DWord
        $tweak = [pscustomobject]@{
            id = 'test-no-op'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'AlreadySet'
                valor = 0
                tipoValor = 'DWord'
            })
        }
        Mock Set-RegValue { throw 'No se esperaba escribir un valor idéntico.' }

        $result = Invoke-TweakApply -Tweak $tweak

        $result.Estado | Should -Be 'ok'
        Should -Invoke Set-RegValue -Times 0 -Exactly
    }

    It 'identifica el valor de registro que falla en una aplicación parcial' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'AlreadySet' -Value 0 -Type DWord
        $tweak = [pscustomobject]@{
            id = 'test-partial-error'
            tipo = 'registro'
            cambios = @(
                [pscustomobject]@{
                    ruta = $script:testKey
                    nombre = 'AlreadySet'
                    valor = 0
                    tipoValor = 'DWord'
                }
                [pscustomobject]@{
                    ruta = $script:testKey
                    nombre = 'FailValue'
                    valor = 1
                    tipoValor = 'DWord'
                }
            )
        }
        Mock Set-RegValue { throw 'invalid operation' }

        $result = Invoke-TweakApply -Tweak $tweak

        $result.Estado | Should -Be 'parcial'
        $result.Mensaje | Should -Match ([regex]::Escape("$script:testKey\FailValue"))
        $result.Mensaje | Should -Match 'invalid operation'
        Should -Invoke Set-RegValue -Times 0 -Exactly -ParameterFilter { $Nombre -eq 'AlreadySet' }
        Should -Invoke Set-RegValue -Times 1 -Exactly -ParameterFilter { $Nombre -eq 'FailValue' }
    }

    It 'restaura el valor anterior despues de deshacer' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'TestValue' -Value 7 -Type DWord
        $tweak = [pscustomobject]@{
            id = 'test-restore'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'TestValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }

        $result = Invoke-TweakApply -Tweak $tweak
        $result.Estado | Should -Be 'ok'
        Save-History
        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'TestValue') | Should -Be 1

        $lote = $script:LoteActual
        (Undo-Lote -Lote $lote).Ok | Should -Be 1
        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'TestValue') | Should -Be 7
    }

    It 'elimina una propiedad que no existia al deshacer' {
        $tweak = [pscustomobject]@{
            id = 'test-remove'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'NewValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }

        $result = Invoke-TweakApply -Tweak $tweak
        $result.Estado | Should -Be 'ok'
        Save-History
        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'NewValue') | Should -Be 1

        (Undo-Lote -Lote $script:LoteActual).Ok | Should -Be 1
        $property = Get-ItemProperty -LiteralPath $script:testKey -Name 'NewValue' -ErrorAction SilentlyContinue
        @($property).Count | Should -Be 0
    }

    It 'desactiva solo el tweak seleccionado y restaura su valor previo' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'ToggleValue' -Value 7 -Type DWord
        Set-ItemProperty -LiteralPath $script:testKey -Name 'OtherValue' -Value 4 -Type DWord

        $toggle = [pscustomobject]@{
            id = 'test-toggle'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'ToggleValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }
        $other = [pscustomobject]@{
            id = 'test-other'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'OtherValue'
                valor = 2
                tipoValor = 'DWord'
            })
        }

        (Invoke-TweakApply -Tweak $toggle).Estado | Should -Be 'ok'
        (Invoke-TweakApply -Tweak $other).Estado | Should -Be 'ok'
        Save-History

        $result = Undo-Tweak -TweakId 'test-toggle'
        $result.Ok | Should -Be 1
        $result.Fallos | Should -Be 0
        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'ToggleValue') | Should -Be 7
        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'OtherValue') | Should -Be 2
        @((Read-History) | Where-Object { $_.TweakId -eq 'test-toggle' }).Count | Should -Be 0
        @((Read-History) | Where-Object { $_.TweakId -eq 'test-other' }).Count | Should -Be 1
    }

    It 'restaura el valor personalizado de suspension USB al deshacer' {
        Mock powercfg.exe { $global:LASTEXITCODE = 0 }
        $datos = [pscustomobject]@{
            Esquema = '11111111-2222-3333-4444-555555555555'
            Tenia = $true
            Anterior = 2
        }

        $undo = $script:Acciones['usb-suspend-off'].Undo
        & $undo $datos

        Should -Invoke powercfg.exe -Times 1 -Exactly -ParameterFilter {
            $args -contains '-setacvalueindex' -and $args -contains '2'
        }
        Should -Invoke powercfg.exe -Times 1 -Exactly -ParameterFilter {
            $args -contains '-setactive'
        }
    }

    It 'deshace solo la aplicacion mas reciente si dos lotes ocurren en el mismo segundo' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'RapidToggleValue' -Value 5 -Type DWord
        $tweak = [pscustomobject]@{
            id = 'test-rapid-toggle'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'RapidToggleValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }
        Mock Get-Date { [datetime]'2026-11-23T17:00:00' }

        Start-Lote
        $primerLote = $script:LoteActual
        (Invoke-TweakApply -Tweak $tweak).Estado | Should -Be 'ok'
        Save-History

        Set-ItemProperty -LiteralPath $script:testKey -Name 'RapidToggleValue' -Value 9 -Type DWord
        Start-Lote
        $segundoLote = $script:LoteActual
        $segundoLote | Should -Not -Be $primerLote
        (Invoke-TweakApply -Tweak $tweak).Estado | Should -Be 'ok'
        Save-History

        $result = Undo-Tweak -TweakId $tweak.id

        $result.Total | Should -Be 1
        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'RapidToggleValue') | Should -Be 9
        $remaining = @(Read-History | Where-Object { $_.TweakId -eq $tweak.id })
        $remaining.Count | Should -Be 1
        $remaining[0].Lote | Should -Be $primerLote
    }

    It 'rechaza deshacer si la ruta del historial no coincide con el tweak catalogado' {
        $tweak = [pscustomobject]@{
            id = 'test-catalog-guard'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'CatalogValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }
        $script:TweakIndex[$tweak.id] = $tweak
        $entry = [pscustomobject]@{
            Lote = 'test'
            Tipo = 'registro'
            TweakId = $tweak.id
            Ruta = 'HKCU:\Software\GonixPester\Unexpected'
            Nombre = 'CatalogValue'
            Existia = $false
            TipoValor = 'DWord'
        }
        Write-History -Lista @($entry)

        $result = Undo-Lote -Lote 'test'

        $result.Fallos | Should -Be 1
        @((Read-History)).Count | Should -Be 1
    }

    It 'permite deshacer el antiguo tweak de hora tras retirarlo del catálogo' {
        $entry = [pscustomobject]@{
            Tipo = 'registro'
            TweakId = 'set-time-utc'
            Ruta = 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation'
            Nombre = 'RealTimeIsUniversal'
            Existia = $false
            TipoValor = 'DWord'
        }

        { Test-HistoryEntryMatchesCatalog -Entrada $entry } | Should -Not -Throw
    }

    It 'limita el deshacer del antiguo tweak de hora al valor exacto del reloj del BIOS' {
        $entry = [pscustomobject]@{
            Tipo = 'registro'
            TweakId = 'set-time-utc'
            Ruta = 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation'
            Nombre = 'UnexpectedValue'
            Existia = $false
            TipoValor = 'DWord'
        }

        { Test-HistoryEntryMatchesCatalog -Entrada $entry } | Should -Throw
    }

    It 'valida el historial dinámico de Nagle sin depender de que el adaptador esté activo' {
        $tweak = [pscustomobject]@{
            id = 'test-nagle-catalog'
            tipo = 'registro'
            cambiosDinamicos = 'nagle'
        }
        $script:TweakIndex[$tweak.id] = $tweak
        $entry = [pscustomobject]@{
            Tipo = 'registro'
            TweakId = $tweak.id
            Ruta = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\{12345678-1234-1234-1234-123456789012}'
            Nombre = 'TCPNoDelay'
            Existia = $false
            TipoValor = 'DWord'
        }

        { Test-HistoryEntryMatchesCatalog -Entrada $entry } | Should -Not -Throw
    }

    It 'ignora el historial cuyo propietario no es de confianza' {
        Write-History -Lista @([pscustomobject]@{ Lote = 'test'; TweakId = 'unsafe' })
        Mock Test-GonixTrustedHistoryOwner { return $false } -ParameterFilter { $Path -eq (Get-HistoryPath) }

        @(Read-History).Count | Should -Be 0
    }

    It 'elimina al desactivar un valor que no existia antes' {
        $tweak = [pscustomobject]@{
            id = 'test-toggle-remove'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'ToggleNewValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }

        (Invoke-TweakApply -Tweak $tweak).Estado | Should -Be 'ok'
        Save-History
        (Undo-Tweak -TweakId 'test-toggle-remove').Ok | Should -Be 1
        $property = Get-ItemProperty -LiteralPath $script:testKey -Name 'ToggleNewValue' -ErrorAction SilentlyContinue
        @($property).Count | Should -Be 0
    }

    It 'al volver a elegir un tweak activo en el menú lo desactiva' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'MenuToggleValue' -Value 9 -Type DWord
        $tweak = [pscustomobject]@{
            id = 'test-menu-toggle'
            nombre = 'Tweak de prueba'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'MenuToggleValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }
        $script:TweakIndex[$tweak.id] = $tweak
        (Invoke-TweakApply -Tweak $tweak).Estado | Should -Be 'ok'
        Save-History
        Mock Confirm-Gonix { return $true }

        Invoke-TweakSet -Ids @($tweak.id) -Alternar

        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'MenuToggleValue') | Should -Be 9
        @((Read-History) | Where-Object { $_.TweakId -eq $tweak.id }).Count | Should -Be 0
    }

    It 'restablece al valor predeterminado si está activo pero no hay historial' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'ExternalValue' -Value 1 -Type DWord
        $tweak = [pscustomobject]@{
            id = 'test-external-toggle'
            nombre = 'Tweak externo'
            tipo = 'registro'
            riesgo = 'bajo'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'ExternalValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }
        $script:TweakIndex[$tweak.id] = $tweak
        Mock Confirm-Gonix { return $true }

        Invoke-TweakSet -Ids @($tweak.id) -Alternar

        $property = Get-ItemProperty -LiteralPath $script:testKey -Name 'ExternalValue' -ErrorAction SilentlyContinue
        @($property).Count | Should -Be 0
        @((Read-History) | Where-Object { $_.TweakId -eq $tweak.id }).Count | Should -Be 0
    }

    It 'desactiva y reactiva una entrada Run del usuario sin perder el valor original' {
        Set-ItemProperty -LiteralPath $script:testKey -Name 'TestApp' `
            -Value '%LOCALAPPDATA%\Apps\TestApp.exe' -Type ExpandString
        $startupFolder = Join-Path $script:GonixTestDataRoot 'Run-Startup'

        $items = @(Get-StartupItems -RunKey $script:testKey -StartupFolder $startupFolder)
        $item = $items | Where-Object { $_.Nombre -eq 'TestApp' } | Select-Object -First 1
        $item | Should -Not -BeNullOrEmpty
        $item.Estado | Should -Be 'Activado'

        Toggle-StartupItem -Item $item
        (Get-ItemProperty -LiteralPath $script:testKey -Name 'TestApp' -ErrorAction SilentlyContinue) |
            Should -BeNullOrEmpty
        @((Read-History) | Where-Object { $_.Tipo -eq 'inicio-registro' }).Count | Should -Be 1

        $disabled = @(Get-StartupItems -RunKey $script:testKey -StartupFolder $startupFolder) |
            Where-Object { $_.Id -eq $item.Id } | Select-Object -First 1
        $disabled.Estado | Should -Be 'Desactivado'
        Toggle-StartupItem -Item $disabled

        $restaurado = Get-RegState -Ruta $script:testKey -Nombre 'TestApp'
        $restaurado.Valor | Should -Be '%LOCALAPPDATA%\Apps\TestApp.exe'
        $restaurado.Tipo | Should -Be 'ExpandString'
    }

    It 'desactiva un elemento de la carpeta Inicio y lo recupera desde el historial' {
        $startupFolder = Join-Path $script:GonixTestDataRoot 'Startup'
        New-Item -ItemType Directory -Path $startupFolder -Force | Out-Null
        $original = Join-Path $startupFolder 'TestApp.lnk'
        Set-Content -LiteralPath $original -Value 'shortcut test' -Encoding UTF8

        $item = @(Get-StartupItems -RunKey $script:testKey -StartupFolder $startupFolder) |
            Where-Object { $_.Nombre -eq 'TestApp' } | Select-Object -First 1
        Toggle-StartupItem -Item $item

        Test-Path -LiteralPath $original | Should -BeFalse
        Test-Path -LiteralPath "$original.gonix-disabled" | Should -BeTrue
        $lote = Get-Lotes | Select-Object -First 1
        $lote.Nombres | Should -Be 'TestApp'
        (Undo-Lote -Lote $lote.Lote).Fallos | Should -Be 0
        Test-Path -LiteralPath $original | Should -BeTrue
        Test-Path -LiteralPath "$original.gonix-disabled" | Should -BeFalse
    }

    It 'no sobrescribe una entrada Run que se recreó mientras estaba desactivada' {
        Mock Write-Fail {}
        Set-ItemProperty -LiteralPath $script:testKey -Name 'TestApp' -Value 'original.exe' -Type String
        $startupFolder = Join-Path $script:GonixTestDataRoot 'Run-Startup'
        $item = @(Get-StartupItems -RunKey $script:testKey -StartupFolder $startupFolder) |
            Where-Object { $_.Nombre -eq 'TestApp' } | Select-Object -First 1
        Toggle-StartupItem -Item $item

        $disabled = @(Get-StartupItems -RunKey $script:testKey -StartupFolder $startupFolder) |
            Where-Object { $_.Id -eq $item.Id } | Select-Object -First 1
        Set-ItemProperty -LiteralPath $script:testKey -Name 'TestApp' -Value 'new.exe' -Type String
        { Toggle-StartupItem -Item $disabled } | Should -Throw
        (Get-ItemPropertyValue -LiteralPath $script:testKey -Name 'TestApp') | Should -Be 'new.exe'
        @((Read-History) | Where-Object { $_.Tipo -eq 'inicio-registro' }).Count | Should -Be 1
    }

    It 'acepta historial Run de HKLM solo para la ruta permitida' {
        $testRoot = $script:GonixTestDataRoot
        $script:GonixTestDataRoot = $null
        try {
            $allowedPath = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
            $entry = [pscustomobject]@{
                Tipo = 'inicio-registro'
                TweakId = (Get-StartupItemId -Fuente 'registro' -Identidad "$allowedPath|GonixTest")
                Nombre = 'GonixTest'
                Ruta = $allowedPath
                NombreValor = 'GonixTest'
                Existia = $true
                TipoValor = 'String'
                ValorAnterior = 'test.exe'
            }
            { Test-HistoryEntryMatchesCatalog -Entrada $entry } | Should -Not -Throw

            $entry.Ruta = 'HKLM:\Software\Gonix\Unlisted'
            $entry.TweakId = Get-StartupItemId -Fuente 'registro' -Identidad "$($entry.Ruta)|GonixTest"
            { Test-HistoryEntryMatchesCatalog -Entrada $entry } | Should -Throw
        }
        finally { $script:GonixTestDataRoot = $testRoot }
    }

    It 'detecta únicamente tweaks conocidos del historial que ya no están aplicados' {
        $tweak = [pscustomobject]@{
            id = 'test-reverted'
            nombre = 'Tweak revertido'
            tipo = 'registro'
            cambios = @([pscustomobject]@{
                ruta = $script:testKey
                nombre = 'RevertedValue'
                valor = 1
                tipoValor = 'DWord'
            })
        }
        $script:TweakIndex[$tweak.id] = $tweak
        Write-History -Lista @(
            [pscustomobject]@{ TweakId = $tweak.id; Fecha = '2026-01-01'; Tipo = 'registro' }
            [pscustomobject]@{ TweakId = 'unknown'; Fecha = '2026-01-01'; Tipo = 'registro' }
        )

        $reverted = @(Get-GonixRevertedTweaks)
        $reverted.Count | Should -Be 1
        $reverted[0].Id | Should -Be $tweak.id
        $reverted[0].Nombre | Should -Be $tweak.nombre
    }

    It 'desactiva y reactiva una tarea de inicio conservando su XML original' {
        $script:scheduledState = 'Ready'
        $script:scheduledXml = '<Task><Trigger>logon</Trigger></Task>'
        $script:scheduledTaskPath = '\GonixTest\'
        $script:scheduledTaskName = 'TestLogin'
        $startupFolder = Join-Path $script:GonixTestDataRoot 'Task-Startup'
        New-Item -ItemType Directory -Path $startupFolder -Force | Out-Null
        Mock Get-ScheduledTask {
            [pscustomobject]@{
                TaskPath = $script:scheduledTaskPath
                TaskName = $script:scheduledTaskName
                State = $script:scheduledState
                Triggers = @([pscustomobject]@{
                    CimClass = [pscustomobject]@{ CimClassName = 'MSFT_TaskLogonTrigger' }
                })
                Actions = @([pscustomobject]@{ Execute = 'test.exe' })
            }
        }
        Mock Export-ScheduledTask { $script:scheduledXml }
        Mock Disable-ScheduledTask { $script:scheduledState = 'Disabled' }
        Mock Enable-ScheduledTask { $script:scheduledState = 'Ready' }

        $items = @(Get-StartupItems -RunKey $script:testKey -StartupFolder $startupFolder -IncludeScheduledTasks $true)
        $item = $items | Where-Object { $_.TaskName -eq $script:scheduledTaskName } | Select-Object -First 1
        $item | Should -Not -BeNullOrEmpty
        $staleHash = $item.XmlHash
        $item.XmlHash = ('f' * 64)
        { Toggle-StartupItem -Item $item } | Should -Throw
        $item.XmlHash = $staleHash
        Toggle-StartupItem -Item $item
        $script:scheduledState | Should -Be 'Disabled'

        $disabled = @(Get-StartupItems -RunKey $script:testKey -StartupFolder $startupFolder -IncludeScheduledTasks $true) |
            Where-Object { $_.Id -eq $item.Id } | Select-Object -First 1
        $disabled.Estado | Should -Be 'Desactivado'
        Toggle-StartupItem -Item $disabled
        $script:scheduledState | Should -Be 'Ready'
        @((Read-History) | Where-Object { $_.Tipo -eq 'tarea-programada' }).Count | Should -Be 0
    }

    It 'revierte la preferencia de alto rendimiento de un juego y conserva otras opciones' {
        $exePath = Join-Path $script:GonixTestDataRoot 'Game.exe'
        Set-Content -LiteralPath $exePath -Value 'test exe' -Encoding ASCII
        $script:gpuPreferenceExists = $true
        $script:gpuPreferenceValue = 'AllowHighPerformance=1;GpuPreference=1;'
        Mock Get-RegState {
            [pscustomobject]@{
                Existe = $script:gpuPreferenceExists
                Valor = $script:gpuPreferenceValue
                Tipo = 'String'
            }
        }
        Mock Set-RegValue {
            $script:gpuPreferenceExists = $true
            $script:gpuPreferenceValue = [string]$Valor
        }
        Mock Remove-RegValue { $script:gpuPreferenceExists = $false; $script:gpuPreferenceValue = '' }

        $result = Set-GonixPerGameGpuPreference -ExePath $exePath
        $result.YaAplicada | Should -BeFalse
        $script:gpuPreferenceValue | Should -Be 'AllowHighPerformance=1;GpuPreference=2;'
        $entry = @(Read-History) | Where-Object { $_.TweakId -eq $result.Id } | Select-Object -Last 1
        (Undo-Tweak -TweakId $result.Id).Fallos | Should -Be 0
        $script:gpuPreferenceValue | Should -Be 'AllowHighPerformance=1;GpuPreference=1;'
    }

    It 'no revierte una preferencia GPU que el usuario cambió después' {
        $entry = [pscustomobject]@{
            Tipo = 'gpu-preferencia'
            TweakId = (Get-GonixGpuPreferenceId -ExePath 'C:\Games\Game.exe')
            ExePath = 'C:\Games\Game.exe'
            Ruta = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
            NombreValor = 'C:\Games\Game.exe'
            Existia = $false
            ValorAnterior = ''
            TipoAnterior = ''
            ValorNuevo = 'GpuPreference=2;'
            TipoValor = 'String'
        }
        Mock Get-RegState { [pscustomobject]@{ Existe = $true; Valor = 'GpuPreference=1;'; Tipo = 'String' } }
        Mock Remove-RegValue {}

        { Invoke-HistoryUndoEntry -Entrada $entry } | Should -Throw
        Should -Invoke Remove-RegValue -Times 0 -Exactly
    }
}

Describe 'Configuración de línea de comandos' {
    BeforeEach {
        $script:previousConfigIndex = $script:TweakIndex
        $script:previousConfigTweaks = $script:Tweaks
        $script:previousConfigLanguage = $script:GonixLanguageCode
        $script:TweakIndex = @{
            'config-active' = [pscustomobject]@{ id = 'config-active'; nombre = 'Active'; tipo = 'registro' }
            'config-inactive' = [pscustomobject]@{ id = 'config-inactive'; nombre = 'Inactive'; tipo = 'registro' }
        }
        $script:Tweaks = @($script:TweakIndex.Values)
        $script:GonixLanguageCode = 'es-AR'
        $script:configPath = Join-Path $script:GonixTestDataRoot 'gonix-config-test.json'
        Remove-Item -LiteralPath $script:configPath -Force -ErrorAction SilentlyContinue
    }

    AfterEach {
        $script:TweakIndex = $script:previousConfigIndex
        $script:Tweaks = $script:previousConfigTweaks
        $script:GonixLanguageCode = $script:previousConfigLanguage
        Remove-Item -LiteralPath $script:configPath -Force -ErrorAction SilentlyContinue
    }

    It 'exporta solo tweaks activos y no sobrescribe un archivo existente' {
        Mock Test-TweakApplied { $Tweak.id -eq 'config-active' }

        $result = Export-GonixConfig -Path $script:configPath
        $config = Read-JsonObject $script:configPath

        $result.Tweaks | Should -Be 1
        $config.schemaVersion | Should -Be 1
        @($config.tweaks) | Should -Contain 'config-active'
        @($config.tweaks) | Should -Not -Contain 'config-inactive'
        { Export-GonixConfig -Path $script:configPath } | Should -Throw '*ya existe*'
    }

    It 'valida el catálogo antes de pedir confirmación e importar' {
        Set-Content -LiteralPath $script:configPath -Value '{"schemaVersion":1,"language":"en-US","tweaks":["unknown-id"]}' -Encoding UTF8
        Mock Confirm-Gonix { return $true }

        { Invoke-GonixConfigImport -Path $script:configPath } | Should -Throw
        Should -Invoke Confirm-Gonix -Times 0 -Exactly
    }

    It 'rechaza configuraciones de riesgo alto en modo no interactivo' {
        $script:TweakIndex['config-active'] | Add-Member -NotePropertyName riesgo -NotePropertyValue 'alto'
        Set-Content -LiteralPath $script:configPath -Value '{"schemaVersion":1,"language":"en-US","tweaks":["config-active"]}' -Encoding UTF8
        Mock Confirm-Gonix { throw 'Unexpected confirmation' }
        Mock Invoke-TweakSet { throw 'Unexpected changes' }

        { Invoke-GonixConfigImport -Path $script:configPath -NonInteractive } | Should -Throw '*riesgo bajo o medio*'
        Should -Invoke Confirm-Gonix -Times 0 -Exactly
        Should -Invoke Invoke-TweakSet -Times 0 -Exactly
    }

    It 'confirma antes de aplicar y cambia el idioma solo en una importación aprobada' {
        Set-Content -LiteralPath $script:configPath -Value '{"schemaVersion":1,"language":"en-US","tweaks":["config-active"]}' -Encoding UTF8
        $script:importedConfigIds = @()
        $script:importedConfigLanguage = ''
        Mock Confirm-Gonix { return $true }
        Mock Invoke-TweakSet { $script:importedConfigIds = @($Ids) }
        Mock Get-TweakAppliedState { return $true }
        Mock Set-GonixLanguage { $script:importedConfigLanguage = $LanguageCode }
        Mock Apply-GonixCatalogLocalization {}
        Mock Write-Info {}
        Mock Write-Ok {}
        Mock Write-Host {}

        $result = Invoke-GonixConfigImport -Path $script:configPath

        $result | Should -BeTrue
        $script:importedConfigIds | Should -Contain 'config-active'
        $script:importedConfigLanguage | Should -Be 'en-US'
    }
}

Describe 'Administracion de aplicaciones con WinGet' {
    It 'no actualiza aplicaciones si el usuario cancela' {
        Mock Confirm-Gonix { return $false }
        Mock winget.exe { $global:LASTEXITCODE = 0 }
        Mock Write-Warn {}

        Invoke-AppUpdates

        Should -Invoke winget.exe -Times 0 -Exactly
    }

    It 'actualiza todas las aplicaciones solo tras confirmar' {
        Mock Confirm-Gonix { return $true }
        Mock winget.exe { $global:LASTEXITCODE = 0 }
        Mock Write-Ok {}
        Mock Wait-Enter {}

        Invoke-AppUpdates

        Should -Invoke winget.exe -Times 1 -Exactly -ParameterFilter {
            $args -contains 'upgrade' -and $args -contains '--all'
        }
    }

    It 'mantiene accesible la guia de recuperacion cuando WinGet no esta instalado' {
        $script:appMenuChoices = @(
            [string]((Read-JsonArray (Join-Path $script:root 'tweaks\apps.json')).Count + 5)
            '0'
        )
        $script:appMenuChoiceIndex = 0
        Mock Get-Command { return $null } -ParameterFilter { $Name -eq 'winget.exe' }
        Mock Read-Host {
            $answer = $script:appMenuChoices[$script:appMenuChoiceIndex]
            $script:appMenuChoiceIndex++
            return $answer
        }
        Mock Write-Banner {}
        Mock Write-Host {}
        Mock Write-MenuItem {}
        Mock Write-Fail {}
        Mock Write-Info {}
        Mock Confirm-Gonix { return $false }
        Mock Wait-Enter {}

        Show-AppInstaller

        Should -Invoke Confirm-Gonix -Times 1 -Exactly
    }
}

Describe 'Reversión de servicios' {
    BeforeEach {
        Mock Get-ServiceStartup { [pscustomobject]@{ Start = 2; Delayed = $true } }
        Mock Set-ServiceStartup {}
        Mock Stop-Service {}
        Mock Start-Service {}
    }

    It 'conserva detenido un servicio que ya estaba detenido antes del ajuste' {
        Mock Get-Service { [pscustomobject]@{ Status = 'Stopped' } }

        $previous = Set-ServiceTweak -Nombre 'DiagTrack' -Start 4
        Restore-ServiceTweak -Datos $previous

        Should -Invoke Stop-Service -Times 0 -Exactly
        Should -Invoke Start-Service -Times 0 -Exactly
        Should -Invoke Set-ServiceStartup -ParameterFilter { $Start -eq 2 -and $Delayed } -Times 1 -Exactly
    }

    It 'vuelve a iniciar un servicio que Gonix había detenido' {
        Mock Get-Service { [pscustomobject]@{ Status = $script:serviceStatus } }
        Mock Stop-Service { $script:serviceStatus = 'Stopped' }
        $script:serviceStatus = 'Running'

        $previous = Set-ServiceTweak -Nombre 'DiagTrack' -Start 4
        Restore-ServiceTweak -Datos $previous

        Should -Invoke Stop-Service -Times 1 -Exactly
        Should -Invoke Start-Service -Times 1 -Exactly
    }

    It 'intenta recuperar el tipo de inicio cuando falla la detención' {
        Mock Get-Service { [pscustomobject]@{ Status = 'Running' } }
        Mock Stop-Service { throw 'Acceso denegado.' }

        { Set-ServiceTweak -Nombre 'DiagTrack' -Start 4 } | Should -Throw '*Acceso denegado*'
        Should -Invoke Set-ServiceStartup -ParameterFilter { $Start -eq 2 -and $Delayed } -Times 1 -Exactly
    }
}

Describe 'Reparación de red y Windows Update' {
    It 'informa el fallo de un comando de red y omite el mensaje de éxito' {
        Mock Invoke-GonixNetworkCommand { throw 'ipconfig.exe /flushdns (código 1)' }
        Mock Write-Fail {}
        Mock Write-Ok {}

        Repair-NetworkSoft

        Should -Invoke Invoke-GonixNetworkCommand -Times 1 -Exactly
        Should -Invoke Write-Fail -Times 1 -Exactly
        Should -Invoke Write-Ok -Times 0 -Exactly
    }

    It 'restaura Windows Installer si falla el renombrado de una carpeta' {
        Mock Confirm-Gonix { $true }
        Mock Get-Service {
            $status = if ($Name -eq 'msiserver' -and -not $script:installerStopped) { 'Running' } else { 'Stopped' }
            [pscustomobject]@{ Status = $status }
        }
        Mock Stop-Service { $script:installerStopped = $true }
        Mock Start-Service { $script:installerStopped = $false }
        Mock Test-Path { $true } -ParameterFilter { $LiteralPath -match 'SoftwareDistribution|catroot2' }
        Mock Rename-Item { throw 'Carpeta en uso.' }
        Mock Write-Ok {}
        Mock Write-Fail {}
        Mock Write-Log {}
        $script:installerStopped = $false

        Reset-WindowsUpdateComponents

        Should -Invoke Stop-Service -ParameterFilter { $Name -eq 'msiserver' } -Times 1 -Exactly
        Should -Invoke Start-Service -ParameterFilter { $Name -eq 'msiserver' } -Times 1 -Exactly
        Should -Invoke Write-Fail -Times 2 -Exactly
        Should -Invoke Write-Ok -Times 0 -Exactly
    }
}

Describe 'Recuperación de una reparación de Windows Update' {
    BeforeEach {
        $script:wuPath = Get-GonixPendingWindowsUpdatePath
        if (Test-Path -LiteralPath $script:wuPath) { Remove-Item -LiteralPath $script:wuPath -Force }
        $script:wuStates = @{ wuauserv = 'Running'; cryptSvc = 'Paused'; bits = 'Stopped'; msiserver = 'Stopped' }
        Mock Get-Service { [pscustomobject]@{ Status = $script:wuStates[[string]$Name] } }
        Mock Test-Path { $true } -ParameterFilter { $LiteralPath -match 'SoftwareDistribution|catroot2' }
        Mock Stop-Service { $script:wuStates[[string]$Name] = 'Stopped' }
        Mock Start-Service { $script:wuStates[[string]$Name] = 'Running' }
        Mock Suspend-Service { $script:wuStates[[string]$Name] = 'Paused' }
        Mock Rename-Item {}
        Mock Write-Info {}
        Mock Write-Warn {}
        Mock Write-Ok {}
        Mock Write-Fail {}
        Mock Write-Log {}
    }

    It 'muestra las acciones antes de pedir confirmación y permite cancelar sin cambios' {
        Mock Confirm-Gonix {
            Should -Invoke Write-Info -Times 1 -Exactly -ParameterFilter { $T -match 'wuauserv' }
            Should -Invoke Write-Info -Times 1 -Exactly -ParameterFilter { $T -match 'catroot2\.old-' }
            return $false
        }
        Reset-WindowsUpdateComponents
        Should -Invoke Confirm-Gonix -Times 1 -Exactly
        Should -Invoke Stop-Service -Times 0 -Exactly
        Should -Invoke Rename-Item -Times 0 -Exactly
        Should -Invoke Write-Fail -Times 0 -Exactly
        Test-Path -LiteralPath $script:wuPath | Should -BeFalse
    }

    It 'guarda cada servicio antes de detenerlo y restaura los estados Running y Paused' {
        Mock Confirm-Gonix { $true }
        Mock Stop-Service {
            $journal = Read-JsonObject -Ruta $script:wuPath
            $journal.Servicios[-1].Nombre | Should -Be ([string]$Name)
            $journal.Servicios[-1].Estado | Should -Be $script:wuStates[[string]$Name]
            $script:wuStates[[string]$Name] = 'Stopped'
        }
        Reset-WindowsUpdateComponents
        $script:wuStates.wuauserv | Should -Be 'Running'
        $script:wuStates.cryptSvc | Should -Be 'Paused'
        Should -Invoke Start-Service -Times 0 -Exactly -ParameterFilter { $Name -eq 'bits' -or $Name -eq 'msiserver' }
        Should -Invoke Rename-Item -Times 2 -Exactly
        Should -Invoke Write-Fail -Times 0 -Exactly
        Test-Path -LiteralPath $script:wuPath | Should -BeFalse
    }

    It 'reintenta la recuperación incompleta y conserva el registro solo del servicio pendiente' {
        $script:wuStates.wuauserv = 'Stopped'
        $script:wuStates.cryptSvc = 'Stopped'
        $script:wuPauseFails = $true
        Mock Suspend-Service {
            if ($script:wuPauseFails) { throw 'Pausa fallida.' }
            $script:wuStates[[string]$Name] = 'Paused'
        }
        Write-GonixProtectedJson -Path $script:wuPath -Data @{ Version = 1; Servicios = @(
            @{ Nombre = 'wuauserv'; Estado = 'Running'; RestaurandoPausa = $false }
            @{ Nombre = 'cryptSvc'; Estado = 'Paused'; RestaurandoPausa = $false }
        ) }
        { Resolve-GonixWindowsUpdateRepair } | Should -Throw '*Pausa fallida*'
        $pending = Read-JsonObject -Ruta $script:wuPath
        $pending.Servicios.Count | Should -Be 1
        $pending.Servicios[0].Nombre | Should -Be 'cryptSvc'
        $pending.Servicios[0].RestaurandoPausa | Should -BeTrue
        $script:wuPauseFails = $false
        $script:wuStates.wuauserv = 'Stopped'
        Resolve-GonixWindowsUpdateRepair | Should -BeTrue
        $script:wuStates.cryptSvc | Should -Be 'Paused'
        $script:wuStates.wuauserv | Should -Be 'Stopped'
        Should -Invoke Rename-Item -Times 0 -Exactly
        Test-Path -LiteralPath $script:wuPath | Should -BeFalse
    }

    It 'rechaza un servicio que no pertenece a la reparación' {
        Write-GonixProtectedJson -Path $script:wuPath -Data @{ Version = 1; Servicios = @(
            @{ Nombre = 'UnknownService'; Estado = 'Running'; RestaurandoPausa = $false }
        ) }
        { Resolve-GonixWindowsUpdateRepair } | Should -Throw '*servicio o estado inválido*'
        Should -Invoke Start-Service -Times 0 -Exactly
        Test-Path -LiteralPath $script:wuPath | Should -BeTrue
        Remove-Item -LiteralPath $script:wuPath -Force
    }
}

Describe 'Recuperación del inicio manual de servicios' {
    BeforeEach {
        if (Test-Path -LiteralPath (Get-GonixPendingServicePath)) {
            Remove-Item -LiteralPath (Get-GonixPendingServicePath) -Force
        }
        Write-History -Lista @()
        Start-Lote
        $script:manualTweak = @{ id = 'test-manual-service'; tipo = 'accion'; accion = 'maps-manual' }
        $script:manualStart = 2
        $script:manualDelayed = $true
        Mock Get-ServiceStartup { [pscustomobject]@{ Start = $script:manualStart; Delayed = $script:manualDelayed } }
        Mock Set-ServiceStartup {
            $script:manualStart = $Start
            $script:manualDelayed = $Delayed
        }
        Mock Stop-Service { throw 'No se debe detener el servicio.' }
    }

    It 'registra una única entrada y restaura el inicio automático retrasado al deshacer' {
        (Invoke-TweakApply -Tweak $script:manualTweak).Estado | Should -Be 'ok'
        $script:manualStart | Should -Be 3
        @(Read-History).Count | Should -Be 1
        @(Read-History)[0].Datos.Delayed | Should -BeTrue
        $script:Pendientes.Count | Should -Be 0
        (Undo-Tweak -TweakId $script:manualTweak.id).Ok | Should -Be 1
        $script:manualStart | Should -Be 2
        $script:manualDelayed | Should -BeTrue
        Should -Invoke Stop-Service -Times 0 -Exactly
    }

    It 'recupera un cambio aplicado si se interrumpe el guardado del historial' {
        $script:blockManualHistory = $true
        Mock Write-History { throw 'Disco no disponible.' } -ParameterFilter { $script:blockManualHistory }
        (Invoke-TweakApply -Tweak $script:manualTweak).Estado | Should -Be 'error'
        $script:manualStart | Should -Be 3
        Test-Path -LiteralPath (Get-GonixPendingServicePath) | Should -BeTrue
        $script:blockManualHistory = $false
        Resolve-GonixManualServiceChange | Should -Be 'registrado'
        @(Read-History).Count | Should -Be 1
        Should -Invoke Set-ServiceStartup -Times 1 -Exactly
    }

    It 'preserva un modo de inicio externo hasta confirmar el descarte' {
        $script:blockManualHistory = $true
        Mock Write-History { throw 'Disco no disponible.' } -ParameterFilter { $script:blockManualHistory }
        (Invoke-TweakApply -Tweak $script:manualTweak).Estado | Should -Be 'error'
        $script:blockManualHistory = $false
        $script:manualStart = 4
        { Resolve-GonixManualServiceChange } | Should -Throw '*estado distinto*'
        Test-Path -LiteralPath (Get-GonixPendingServicePath) | Should -BeTrue
        Mock Confirm-Gonix { $true }
        Resolve-GonixManualServiceChange -ConfirmarDescarte | Should -Be 'descartado'
        $script:manualStart | Should -Be 4
        @(Read-History).Count | Should -Be 0
        Should -Invoke Set-ServiceStartup -Times 1 -Exactly
    }

    It 'no cambia el servicio si falla el registro previo' {
        Mock Write-GonixProtectedJson { throw 'Disco no disponible.' }
        (Invoke-TweakApply -Tweak $script:manualTweak).Estado | Should -Be 'error'
        $script:manualStart | Should -Be 2
        Should -Invoke Set-ServiceStartup -Times 0 -Exactly
    }
}

Describe 'Reversion de cambios de red' {
    BeforeEach {
        $script:dnsTweak = @{ id = 'set-dns-cloudflare'; nombre = 'DNS de Cloudflare'; tipo = 'accion'; accion = 'dns-cloudflare' }
        $script:TweakIndex[$script:dnsTweak.id] = $script:dnsTweak
        $script:dnsAdapters = @(
            [pscustomobject]@{ Status = 'Up'; Name = 'Ethernet'; ifIndex = 1; InterfaceGuid = '33333333-2222-3333-4444-555555555555' }
            [pscustomobject]@{ Status = 'Up'; Name = 'Wi-Fi'; ifIndex = 2; InterfaceGuid = '44444444-2222-3333-4444-555555555555' }
        )
        $script:dnsServers = @{}
        $script:dnsServers[$script:dnsAdapters[0].InterfaceGuid] = @('192.168.1.1')
        $script:dnsServers[$script:dnsAdapters[1].InterfaceGuid] = @()
        $script:dnsFail = $false
        Mock Get-NetAdapter { $script:dnsAdapters }
        Mock Get-GonixDnsSnapshot {
            $addresses = $script:dnsServers[$Adapter.InterfaceGuid]
            [pscustomobject]@{ Alias = $Adapter.Name; InterfaceGuid = $Adapter.InterfaceGuid; Automatico = $addresses.Count -eq 0; Anterior = $addresses }
        }
        Mock Set-GonixDnsIpv4 {
            if ($script:dnsFail -and $Adapter.ifIndex -eq 2 -and $Servers -contains '1.1.1.1') {
                throw 'Fallo simulado en el segundo adaptador.'
            }
            $script:dnsServers[$Adapter.InterfaceGuid] = $Servers
        }
        Mock Clear-DnsClientCache {}
        Write-History -Lista @()
        Start-Lote
    }

    It 'restaura los DNS de adaptadores ya modificados si otro adaptador falla' {
        $script:dnsFail = $true
        $result = Invoke-TweakApply -Tweak $script:dnsTweak
        $result.Estado | Should -Be 'error'
        $result.Mensaje | Should -Match 'Fallo simulado en el segundo adaptador'
        Should -Invoke Set-GonixDnsIpv4 -Times 3 -Exactly
        $script:dnsServers[$script:dnsAdapters[0].InterfaceGuid] | Should -Be '192.168.1.1'
        $script:dnsServers[$script:dnsAdapters[1].InterfaceGuid].Count | Should -Be 0
        @(Read-History).Count | Should -Be 0
        Test-Path -LiteralPath (Get-GonixPendingDnsPath) | Should -BeFalse
    }

    It 'restaura DNS fijo y automático por GUID después de un cambio de alias e índice' {
        (Invoke-TweakApply -Tweak $script:dnsTweak).Estado | Should -Be 'ok'
        $script:dnsAdapters[1].Name = 'Nuevo alias'
        $script:dnsAdapters[1].ifIndex = 8
        (Undo-Tweak -TweakId $script:dnsTweak.id).Ok | Should -Be 1
        Should -Invoke Set-GonixDnsIpv4 -Times 1 -Exactly -ParameterFilter { $Adapter.ifIndex -eq 8 -and $Servers.Count -eq 0 }
        $script:dnsServers[$script:dnsAdapters[0].InterfaceGuid] | Should -Be '192.168.1.1'
        $script:dnsServers[$script:dnsAdapters[1].InterfaceGuid].Count | Should -Be 0
    }

    It 'solo registra adaptadores modificados al recuperar una aplicación interrumpida' {
        $saved = @($script:dnsAdapters | ForEach-Object { Get-GonixDnsSnapshot -Adapter $_ })
        $entry = @{
            Tipo = 'accion'; OperacionId = [guid]::NewGuid().ToString('N'); Lote = 'interrupted'
            TweakId = $script:dnsTweak.id; Accion = $script:dnsTweak.accion
            Datos = @{ Adaptadores = $saved }
        }
        Write-GonixProtectedJson -Path (Get-GonixPendingDnsPath) -Data @{ Version = 1; Entrada = $entry }
        $script:dnsServers[$script:dnsAdapters[0].InterfaceGuid] = @('1.1.1.1', '1.0.0.1')
        Resolve-GonixDnsChange | Should -Be 'registrado'
        $recovered = @(Read-History)[0].Datos.Adaptadores
        $recovered.Count | Should -Be 1
        $recovered[0].InterfaceGuid | Should -Be $script:dnsAdapters[0].InterfaceGuid
        Should -Invoke Set-GonixDnsIpv4 -Times 0 -Exactly
    }

    It 'conserva un DNS modificado por fuera de Gonix al deshacer' {
        (Invoke-TweakApply -Tweak $script:dnsTweak).Estado | Should -Be 'ok'
        $script:dnsServers[$script:dnsAdapters[1].InterfaceGuid] = @('9.9.9.9')
        (Undo-Tweak -TweakId $script:dnsTweak.id).Ok | Should -Be 0
        $script:dnsServers[$script:dnsAdapters[1].InterfaceGuid] | Should -Be '9.9.9.9'
        @(Read-History).Count | Should -Be 1
        Should -Invoke Set-GonixDnsIpv4 -Times 2 -Exactly
    }
}

Describe 'Compatibilidad de Core Parking' {
    It 'omite la acción y no guarda historial si el plan no expone la opción' {
        Mock Get-ActiveSchemeGuid { return '11111111-2222-3333-4444-555555555555' }
        Mock powercfg.exe { $global:LASTEXITCODE = 0; 'Se encontró el grupo, pero no el ajuste.' }
        Mock Write-Log {}

        Start-Lote
        $tweak = [pscustomobject]@{
            id = 'disable-core-parking'
            nombre = 'Desactivar Core Parking'
            tipo = 'accion'
            accion = 'core-parking-off'
        }
        $result = Invoke-TweakApply -Tweak $tweak

        $result.Estado | Should -Be 'omitido'
        $result.Mensaje | Should -Match 'no expone Core Parking'
        $script:Pendientes.Count | Should -Be 0
        Should -Invoke powercfg.exe -Times 1 -Exactly -ParameterFilter { $args -contains '/qh' }
    }
}

Describe 'Recuperación de Core Parking' {
    BeforeEach {
        $script:parkingScheme = '33333333-2222-3333-4444-555555555555'
        $script:parkingOther = '44444444-2222-3333-4444-555555555555'
        $script:parkingActive = $script:parkingScheme
        $script:parkingValue = 20
        $script:parkingTweak = @{ id = 'disable-core-parking'; tipo = 'accion'; accion = 'core-parking-off' }
        $script:TweakIndex[$script:parkingTweak.id] = $script:parkingTweak
        $script:parkingActivationFails = $false
        Mock Get-ActiveSchemeGuid { $script:parkingActive }
        Mock Get-PowerSchemeGuids { $script:parkingScheme; $script:parkingOther }
        Mock Get-RegState {
            [pscustomobject]@{ Existe = $null -ne $script:parkingValue; Valor = $script:parkingValue; Tipo = 'DWord' }
        } -ParameterFilter { $Nombre -eq 'ACSettingIndex' }
        Mock Remove-RegValue { $script:parkingValue = $null } -ParameterFilter { $Nombre -eq 'ACSettingIndex' }
        Mock powercfg.exe {
            $global:LASTEXITCODE = 0
            if ($args[0] -eq '/qh') {
                $args[2] | Should -Be '54533251-82be-4824-96c1-47b60b740d00'
                'Power Setting GUID: 0cc5b647-c1df-4637-891a-dec35c318583'
            }
            if ($args[0] -eq '-setacvalueindex') {
                $args[1] | Should -Be $script:parkingScheme
                $args[3] | Should -Be '0cc5b647-c1df-4637-891a-dec35c318583'
                if ($args[4] -eq 100) {
                    $pending = Read-JsonObject -Ruta (Get-GonixPendingCoreParkingPath)
                    $pending.Entrada.Datos.Tenia | Should -Be ($null -ne $script:parkingValue)
                }
                $script:parkingValue = $args[4]
            }
            if ($args[0] -eq '-setactive' -and $script:parkingActivationFails -and $script:parkingValue -eq 100) {
                $global:LASTEXITCODE = 1
            }
        }
        Write-History -Lista @()
        Start-Lote
    }

    It 'restaura el valor en el plan original sin volver a activarlo' {
        (Invoke-TweakApply -Tweak $script:parkingTweak).Estado | Should -Be 'ok'
        $script:parkingValue | Should -Be 100
        $script:parkingActive = $script:parkingOther
        (Undo-Tweak -TweakId $script:parkingTweak.id).Ok | Should -Be 1
        $script:parkingValue | Should -Be 20
        Should -Invoke powercfg.exe -Times 1 -Exactly -ParameterFilter { $args -contains '-setactive' }
    }

    It 'restaura la ausencia del valor si falla la activación' {
        $script:parkingValue = $null
        $script:parkingActivationFails = $true
        (Invoke-TweakApply -Tweak $script:parkingTweak).Estado | Should -Be 'error'
        Should -Invoke Remove-RegValue -Times 1 -Exactly -ParameterFilter { $Nombre -eq 'ACSettingIndex' }
        $script:parkingValue | Should -BeNullOrEmpty
        @(Read-History).Count | Should -Be 0
        Test-Path -LiteralPath (Get-GonixPendingCoreParkingPath) | Should -BeFalse
    }

    It 'no modifica el ajuste correcto al leer un historial de la versión anterior' {
        Restore-GonixCoreParking -Data @{ Esquema = $script:parkingScheme; Tenia = $true; Anterior = 10 }
        $script:parkingValue | Should -Be 20
        Should -Invoke powercfg.exe -Times 0 -Exactly
    }

    It 'reconcilia el estado persistente tras una interrupción con valor <Value>' -ForEach @(
        @{ Value = 20; Outcome = 'sin-cambios'; Count = 0 }
        @{ Value = 100; Outcome = 'registrado'; Count = 1 }
        @{ Value = 50; Outcome = 'descartado'; Count = 0 }
    ) {
        $entry = @{
            Tipo = 'accion'; OperacionId = [guid]::NewGuid().ToString('N'); Lote = 'interrupted'
            TweakId = $script:parkingTweak.id; Accion = $script:parkingTweak.accion
            Datos = @{ Esquema = $script:parkingScheme; Ajuste = 'CPMINCORES'; Tenia = $true; Anterior = 20 }
        }
        Write-GonixProtectedJson -Path (Get-GonixPendingCoreParkingPath) -Data @{ Version = 1; Entrada = $entry }
        $script:parkingValue = $Value
        if ($Outcome -eq 'descartado') {
            { Resolve-GonixCoreParkingChange } | Should -Throw '*cambió fuera de Gonix*'
            Test-Path -LiteralPath (Get-GonixPendingCoreParkingPath) | Should -BeTrue
        }
        Mock Confirm-Gonix { $true }
        Resolve-GonixCoreParkingChange -ConfirmarDescarte | Should -Be $Outcome
        @(Read-History).Count | Should -Be $Count
        $script:parkingValue | Should -Be $Value
        Test-Path -LiteralPath (Get-GonixPendingCoreParkingPath) | Should -BeFalse
        Should -Invoke powercfg.exe -Times 0 -Exactly
    }
}

Describe 'Reversión del plan Máximo rendimiento' {
    BeforeEach {
        if (Test-Path -LiteralPath (Get-GonixPendingPowerPath)) {
            Remove-Item -LiteralPath (Get-GonixPendingPowerPath) -Force
        }
        Write-History -Lista @()
        Start-Lote
    }

    It 'guarda el identificador antes de duplicar y recupera el plan aunque falle la activación' {
        $script:powerPrevious = '11111111-2222-3333-4444-555555555555'
        $script:powerActive = $script:powerPrevious
        $script:powerPlans = @($script:powerPrevious)
        $script:powerDuplicate = $null
        $tweak = @{ id = 'test-ultimate-recovery'; tipo = 'accion'; accion = 'plan-ultimate' }
        Mock Get-ActiveSchemeGuid { $script:powerActive }
        Mock Get-PowerSchemeGuids { $script:powerPlans }
        Mock powercfg.exe {
            switch ($args[0]) {
                '-duplicatescheme' {
                    $intent = Read-JsonObject -Ruta (Get-GonixPendingPowerPath)
                    $intent.Entrada.Datos.Nuevo | Should -Be $args[2]
                    $script:powerDuplicate = $args[2]
                    $script:powerPlans += $script:powerDuplicate
                    $global:LASTEXITCODE = 0
                }
                '-setactive' { $global:LASTEXITCODE = 1 }
                '-delete' { $global:LASTEXITCODE = 0 }
            }
        }

        (Invoke-TweakApply -Tweak $tweak).Estado | Should -Be 'error'
        @(Read-History).Count | Should -Be 1
        @(Read-History)[0].Datos.Nuevo | Should -Be $script:powerDuplicate
        $script:powerActive = 'bbbbbbbb-2222-3333-4444-555555555555'
        $script:powerPlans += $script:powerActive
        (Undo-Tweak -TweakId $tweak.id).Ok | Should -Be 1
        Should -Invoke powercfg.exe -Times 1 -Exactly -ParameterFilter { $args -contains '-setactive' }
        Should -Invoke powercfg.exe -Times 1 -Exactly -ParameterFilter { $args -contains '-delete' -and $args -contains $script:powerDuplicate }
    }

    It 'reconcilia el plan pendiente sin cambiar el plan activo: <Case>' -ForEach @(
        @{ Case = 'interrupción antes de duplicar'; Duplicated = $false; Outcome = 'sin-cambios'; ExpectedCount = 0 }
        @{ Case = 'interrupción después de duplicar'; Duplicated = $true; Outcome = 'registrado'; ExpectedCount = 1 }
    ) {
        $previous = '11111111-2222-3333-4444-555555555555'
        $duplicate = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'
        $tweak = @{ id = 'test-pending-power'; tipo = 'accion'; accion = 'plan-ultimate' }
        $script:TweakIndex[$tweak.id] = $tweak
        $script:observablePlans = @($previous)
        if ($Duplicated) { $script:observablePlans += $duplicate }
        Mock Get-PowerSchemeGuids { $script:observablePlans }
        Mock powercfg.exe { throw 'La recuperación no debe modificar los planes.' }
        $entry = @{
            Tipo = 'accion'; OperacionId = [guid]::NewGuid().ToString('N'); Lote = 'interrupted'
            TweakId = $tweak.id; Accion = $tweak.accion
            Datos = @{ Anterior = $previous; Nuevo = $duplicate }
        }
        Write-GonixProtectedJson -Path (Get-GonixPendingPowerPath) -Data @{ Version = 1; Entrada = $entry }

        Resolve-GonixUltimatePowerPlan | Should -Be $Outcome
        @(Read-History).Count | Should -Be $ExpectedCount
        Test-Path -LiteralPath (Get-GonixPendingPowerPath) | Should -BeFalse
        Should -Invoke powercfg.exe -Times 0 -Exactly
    }

    It 'no intenta borrar el plan duplicado si ya no está instalado' {
        $previous = '11111111-2222-3333-4444-555555555555'
        $duplicate = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'
        Mock Get-PowerSchemeGuids { return @($previous) }
        Mock Get-ActiveSchemeGuid { return $previous }
        Mock powercfg.exe { $global:LASTEXITCODE = 0 }

        $undo = $script:Acciones['plan-ultimate'].Undo
        & $undo @{ Anterior = $previous; Nuevo = $duplicate }

        Should -Invoke powercfg.exe -Times 0 -Exactly -ParameterFilter { $args -contains '-delete' }
        Should -Invoke powercfg.exe -Times 0 -Exactly -ParameterFilter { $args -contains '-setactive' }
    }

    It 'mantiene el plan activo si el plan anterior ya no existe' {
        $active = '11111111-2222-3333-4444-555555555555'
        $duplicate = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'
        Mock Get-PowerSchemeGuids { return @($active, $duplicate) }
        Mock Get-ActiveSchemeGuid { return $active }
        Mock powercfg.exe { $global:LASTEXITCODE = 0 }
        Mock Write-Warn {}

        $undo = $script:Acciones['plan-ultimate'].Undo
        & $undo @{ Anterior = '99999999-8888-7777-6666-555555555555'; Nuevo = $duplicate }

        Should -Invoke Write-Warn -Times 1 -Exactly
        Should -Invoke powercfg.exe -Times 0 -Exactly -ParameterFilter { $args -contains '-setactive' }
        Should -Invoke powercfg.exe -Times 1 -Exactly -ParameterFilter {
            $args -contains '-delete' -and $args -contains $duplicate
        }
    }
}

Describe 'Administracion de funciones opcionales de Windows' {
    BeforeEach {
        Mock Test-Admin { return $true }
        Mock Get-GonixOptionalFeatureDefinitions { [pscustomobject]@{ FeatureName = 'TestFeature' } }
        if (Test-Path -LiteralPath (Get-GonixPendingFeaturePath)) {
            Remove-Item -LiteralPath (Get-GonixPendingFeaturePath) -Force
        }
        Write-History -Lista @()
    }

    It 'guarda el modulo de mantenimiento en UTF-8 con BOM para Windows PowerShell 5.1' {
        $path = Join-Path $script:root 'lib\Mantenimiento.ps1'
        $bytes = [IO.File]::ReadAllBytes($path)

        ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and
            $bytes[1] -eq 187 -and $bytes[2] -eq 191) | Should -BeTrue
    }

    It 'se puede abrir desde el menu de mantenimiento' {
        $script:maintenanceChoices = @('7', '0')
        $script:maintenanceChoiceIndex = 0
        Mock Read-Host {
            $answer = $script:maintenanceChoices[$script:maintenanceChoiceIndex]
            $script:maintenanceChoiceIndex++
            return $answer
        }
        Mock Write-Banner {}
        Mock Write-Host {}
        Mock Write-MenuItem {}
        Mock Write-Warn {}
        Mock Show-OptionalFeatureManager {}
        Mock Wait-Enter {}

        Show-MaintenanceMenu

        Should -Invoke Show-OptionalFeatureManager -Times 1 -Exactly
    }

    It 'no cambia una función si el usuario cancela' {
        Mock Get-WindowsOptionalFeature { [pscustomobject]@{ State = 'Disabled' } }
        Mock Confirm-Gonix { return $false }
        Mock Enable-WindowsOptionalFeature {}
        Mock Write-Warn {}

        $result = Invoke-GonixOptionalFeatureChange -FeatureName 'TestFeature' -Nombre 'Función de prueba'

        $result.Changed | Should -BeFalse
        Should -Invoke Enable-WindowsOptionalFeature -Times 0 -Exactly
    }

    It 'guarda el estado anterior en el historial al habilitar una función' {
        Mock Get-WindowsOptionalFeature { [pscustomobject]@{ State = 'Disabled' } }
        Mock Confirm-Gonix { return $true }
        Mock Enable-WindowsOptionalFeature {
            $script:featureIntentAtWrite = Read-JsonObject -Ruta (Get-GonixPendingFeaturePath)
            [pscustomobject]@{ RestartNeeded = $true }
        }
        Mock Save-History {}
        Mock Write-Log {}
        Mock Write-Ok {}
        Mock Write-Warn {}

        Start-Lote
        $result = Invoke-GonixOptionalFeatureChange -FeatureName 'TestFeature' -Nombre 'Función de prueba'

        $result.Changed | Should -BeTrue
        $result.RestartNeeded | Should -BeTrue
        $script:Pendientes.Count | Should -Be 1
        $script:Pendientes[0].Tipo | Should -Be 'windows-feature'
        $script:Pendientes[0].EstadoAnterior | Should -Be 'Disabled'
        $script:featureIntentAtWrite.Entrada.EstadoAnterior | Should -Be 'Disabled'
        Test-Path -LiteralPath (Get-GonixPendingFeaturePath) | Should -BeFalse
        Should -Invoke Enable-WindowsOptionalFeature -Times 1 -Exactly -ParameterFilter {
            $FeatureName -eq 'TestFeature' -and $NoRestart -and $All
        }
    }

    It 'intenta revertir el cambio si no puede guardar el historial' {
        $script:featureState = 'Disabled'
        Mock Get-WindowsOptionalFeature { [pscustomobject]@{ State = $script:featureState } }
        Mock Confirm-Gonix { return $true }
        Mock Enable-WindowsOptionalFeature { $script:featureState = 'Enabled'; [pscustomobject]@{ RestartNeeded = $false } }
        Mock Disable-WindowsOptionalFeature { $script:featureState = 'Disabled'; [pscustomobject]@{ RestartNeeded = $false } }
        Mock Save-History { throw 'Disco no disponible.' }
        Mock Write-Log {}

        Start-Lote
        { Invoke-GonixOptionalFeatureChange -FeatureName 'TestFeature' -Nombre 'Función de prueba' } |
            Should -Throw

        Should -Invoke Enable-WindowsOptionalFeature -Times 1 -Exactly
        Should -Invoke Disable-WindowsOptionalFeature -Times 1 -Exactly -ParameterFilter {
            $FeatureName -eq 'TestFeature' -and $NoRestart
        }
        $script:Pendientes.Count | Should -Be 0
        Test-Path -LiteralPath (Get-GonixPendingFeaturePath) | Should -BeFalse
    }

    It 'recupera una función interrumpida después de que Windows completa el reinicio' {
        $script:featureState = 'Disabled'
        Mock Get-WindowsOptionalFeature { [pscustomobject]@{ State = $script:featureState } }
        Mock Confirm-Gonix { $true }
        Mock Enable-WindowsOptionalFeature {
            $script:featureState = 'EnablePending'
            throw 'Interrupted while enabling the feature.'
        }
        Mock Disable-WindowsOptionalFeature { throw 'Recovery must not modify the feature.' }

        { Invoke-GonixOptionalFeatureChange -FeatureName 'TestFeature' -Nombre 'Función de prueba' } | Should -Throw
        Resolve-GonixOptionalFeatureChange | Should -Be 'reinicio-pendiente'
        { Start-Lote } | Should -Throw '*Reiniciá Windows*'
        Test-Path -LiteralPath (Get-GonixPendingFeaturePath) | Should -BeTrue
        @(Read-History).Count | Should -Be 0
        $script:featureState = 'Enabled'

        Resolve-GonixOptionalFeatureChange | Should -Be 'registrado'
        @(Read-History).Count | Should -Be 1
        @(Read-History)[0].EstadoAnterior | Should -Be 'Disabled'
        Test-Path -LiteralPath (Get-GonixPendingFeaturePath) | Should -BeFalse
        Should -Invoke Enable-WindowsOptionalFeature -Times 1 -Exactly
        Should -Invoke Disable-WindowsOptionalFeature -Times 0 -Exactly
    }

    It 'no toca una función si no puede guardar su estado previo' {
        Mock Get-WindowsOptionalFeature { [pscustomobject]@{ State = 'Disabled' } }
        Mock Confirm-Gonix { $true }
        Mock Write-GonixProtectedJson { throw 'Disco no disponible.' }
        Mock Enable-WindowsOptionalFeature { throw 'Unexpected change.' }

        { Invoke-GonixOptionalFeatureChange -FeatureName 'TestFeature' -Nombre 'Función de prueba' } | Should -Throw '*Disco no disponible*'
        Should -Invoke Enable-WindowsOptionalFeature -Times 0 -Exactly
    }

    It 'conserva una función en un estado externo hasta que se confirma el descarte' {
        $script:featureState = 'Disabled'
        Mock Get-WindowsOptionalFeature { [pscustomobject]@{ State = $script:featureState } }
        Mock Confirm-Gonix { $true }
        Mock Enable-WindowsOptionalFeature {
            $script:featureState = 'DisabledWithPayloadRemoved'
            throw 'Interrupted after another component changed the feature.'
        }
        Mock Disable-WindowsOptionalFeature {}

        { Invoke-GonixOptionalFeatureChange -FeatureName 'TestFeature' -Nombre 'Función de prueba' } | Should -Throw
        { Resolve-GonixOptionalFeatureChange } | Should -Throw '*estado distinto*'
        Test-Path -LiteralPath (Get-GonixPendingFeaturePath) | Should -BeTrue
        Resolve-GonixOptionalFeatureChange -ConfirmarDescarte | Should -Be 'descartado'
        @(Read-History).Count | Should -Be 0
        $script:featureState | Should -Be 'DisabledWithPayloadRemoved'
        Should -Invoke Disable-WindowsOptionalFeature -Times 0 -Exactly
    }

    It 'restaura el estado anterior de una función desde el historial' {
        Mock Get-GonixOptionalFeatureDefinitions {
            @([pscustomobject]@{ FeatureName = 'TestFeature' })
        }
        Mock Get-WindowsOptionalFeature { [pscustomobject]@{ State = 'Enabled' } }
        Mock Disable-WindowsOptionalFeature { [pscustomobject]@{ RestartNeeded = $false } }
        Mock Write-Log {}

        $entry = [pscustomobject]@{
            Tipo = 'windows-feature'
            TweakId = 'windows-feature:TestFeature'
            FeatureName = 'TestFeature'
            EstadoAnterior = 'Disabled'
        }
        Invoke-HistoryUndoEntry -Entrada $entry

        Should -Invoke Disable-WindowsOptionalFeature -Times 1 -Exactly -ParameterFilter {
            $FeatureName -eq 'TestFeature' -and $NoRestart
        }
    }
}

Describe 'Seguridad basica del proyecto' {
    It 'lee una versión semántica del archivo VERSION' {
        Get-GonixVersion | Should -Match '^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$'
    }

    It 'genera el paquete portable de WinGet con sus archivos y hash correctos' {
        $outputDirectory = Join-Path $script:GonixTestDataRoot 'winget-package'
        $launcherPath = Join-Path $script:GonixTestDataRoot 'GonixLauncher.exe'
        [System.IO.File]::WriteAllText($launcherPath, 'launcher-test')

        $result = & (Join-Path $script:root 'packaging\Build-WinGetPackage.ps1') `
            -RepositoryRoot $script:root `
            -Version '1.0.1' `
            -LauncherPath $launcherPath `
            -OutputDirectory $outputDirectory

        $versionManifest = Get-Content -LiteralPath $result.VersionManifestPath -Raw -Encoding ASCII
        $installerManifest = Get-Content -LiteralPath $result.InstallerManifestPath -Raw -Encoding ASCII
        $localeManifest = Get-Content -LiteralPath $result.LocaleManifestPath -Raw -Encoding ASCII

        $versionManifest | Should -Match 'PackageIdentifier: Gonix\.Gonix'
        $versionManifest | Should -Match 'PackageVersion: 1\.0\.1'
        $versionManifest | Should -Match 'DefaultLocale: en-US'
        $versionManifest | Should -Match 'ManifestType: version'
        $installerManifest | Should -Match 'PackageIdentifier: Gonix\.Gonix'
        $installerManifest | Should -Match 'PackageVersion: 1\.0\.1'
        $installerManifest | Should -Match 'PortableCommandAlias: gonix'
        $installerManifest | Should -Match 'InstallerUrl: https://github\.com/ggonn-arg/gonix/releases/download/v1\.0\.1/gonix-winget\.zip'
        $installerManifest | Should -Match "InstallerSha256: $($result.Sha256)"
        $localeManifest | Should -Match 'Publisher: Gonix \(ggonn-arg\)'
        $localeManifest | Should -Match 'PackageLocale: en-US'
        $localeManifest | Should -Match 'ManifestType: defaultLocale'
        (Get-FileHash -LiteralPath $result.ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant() |
            Should -Be $result.Sha256

        @(
            $result.VersionManifestPath
            $result.InstallerManifestPath
            $result.LocaleManifestPath
        ) | ForEach-Object { Test-Path -LiteralPath $_ | Should -BeTrue }

        $expanded = Join-Path $outputDirectory 'expanded'
        Expand-Archive -LiteralPath $result.ArchivePath -DestinationPath $expanded
        foreach ($item in @('GonixLauncher.exe', 'Gonix.ps1', 'lib\Helpers.ps1', 'tweaks\apps.json')) {
            Test-Path -LiteralPath (Join-Path $expanded $item) | Should -BeTrue
        }
    }

    It 'limita la ACL de datos a Administradores y SYSTEM' {
        $script:capturedAcl = $null
        Mock Get-Acl { New-Object System.Security.AccessControl.DirectorySecurity }
        Mock Set-Acl { $script:capturedAcl = $AclObject }

        Set-GonixProtectedAcl -Path 'C:\Gonix-Test' -Directory

        $script:capturedAcl.AreAccessRulesProtected | Should -BeTrue
        $script:capturedAcl.GetOwner([Security.Principal.SecurityIdentifier]).Value | Should -Be 'S-1-5-32-544'
        $sids = @($script:capturedAcl.Access | ForEach-Object { $_.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value })
        $sids.Count | Should -Be 2
        $sids | Should -Contain 'S-1-5-32-544'
        $sids | Should -Contain 'S-1-5-18'
    }

    It 'el lanzador descarga el Release y comprueba su SHA-256 antes de ejecutar' {
        $launcher = Get-Content -LiteralPath (Join-Path $script:root 'Lanzador.ps1') -Raw -Encoding UTF8
        $launcher | Should -Match '/releases/latest'
        $launcher | Should -Match 'gonix\.zip'
        $launcher | Should -Match 'gonix\.zip\.sha256'
        $launcher | Should -Match 'Get-FileHash.*SHA256'
        $launcher | Should -Match 'SecurityProtocolType\]::Tls12'
        $launcher | Should -Not -Match 'EncodedCommand|FromBase64String|Verb RunAs|ExecutionPolicy\s+Bypass'
        $launcher | Should -Not -Match 'api\.github\.com|/commits/main|archive/\$ref\.zip'
        ($launcher -split "`n" | Where-Object { $_ -match 'Invoke-Expression|irm .*\\|.*iex' }).Count | Should -Be 0
    }

    It 'pide abrir PowerShell como administrador antes de descargar o iniciar Gonix' {
        $launcher = Get-Content -LiteralPath (Join-Path $script:root 'Lanzador.ps1') -Raw -Encoding UTF8
        $inline = $launcher.Replace('if (-not $esAdmin) {', 'if ($true) {')
        Mock Invoke-WebRequest { throw 'Unexpected download' }
        Mock Start-Process { throw 'Unexpected process' }
        Mock Write-Host {}
        $previousCode = $global:LASTEXITCODE
        try {
            $inline | Invoke-Expression
            $global:LASTEXITCODE | Should -Be 1
        }
        finally { $global:LASTEXITCODE = $previousCode }

        Should -Invoke Write-Host -Times 1 -Exactly -ParameterFilter { $Object -like '*PowerShell como administrador*' }
        Should -Invoke Invoke-WebRequest -Times 0 -Exactly
        Should -Invoke Start-Process -Times 0 -Exactly
    }


    It 'procesa las descargas del comando de instalación y limpia sus temporales: <Case>' -ForEach @(
        @{ Case = 'ZIP válido'; Failure = ''; ExpectedCode = 23 }
        @{ Case = 'SHA-256 incorrecto'; Failure = 'hash'; ExpectedCode = 1 }
        @{ Case = 'descarga interrumpida'; Failure = 'download'; ExpectedCode = 1 }
        @{ Case = 'redireccionamiento inesperado'; Failure = 'redirect'; ExpectedCode = 1 }
    ) {
        $launcher = Get-Content -LiteralPath (Join-Path $script:root 'Lanzador.ps1') -Raw -Encoding UTF8
        $script:releaseWorkspace = Join-Path $TestDrive ('gonix-' + [guid]::NewGuid().ToString('N'))
        $script:releaseArchive = Join-Path $TestDrive 'launcher-fixture.zip'
        $script:launcherFailure = $Failure
        $script:launchedContents = $null
        $fixtureEntry = Join-Path $TestDrive 'Gonix.ps1'
        Set-Content -LiteralPath $fixtureEntry -Value '# Local launcher fixture' -Encoding ASCII
        Compress-Archive -LiteralPath $fixtureEntry -DestinationPath $script:releaseArchive -Force
        $isolatedWorkspace = @'
            $workspace = $script:releaseWorkspace
            $tempDirectory = Get-Item -LiteralPath (Split-Path -Parent $workspace)
            New-Item -ItemType Directory -Path $workspace | Out-Null
'@
        $workspaceBlock = '(?ms)^            \$systemTemp = .*?^            \$workspace = \$workspacePath\r?$'
        $launcher | Should -Match $workspaceBlock
        $inline = $launcher.Replace('if (-not $esAdmin) {', 'if ($false) {')
        $inline = [regex]::Replace($inline, $workspaceBlock, [Text.RegularExpressions.MatchEvaluator]{ param($match) $isolatedWorkspace })
        $script:launcherHttpBody = $inline
        Mock Invoke-RestMethod {
            if ([string]$Uri -cne 'https://ggonn-arg.github.io/gonix/win.txt') { throw 'Unexpected launcher URL.' }
            $script:launcherHttpBody
        }
        Mock Invoke-WebRequest {
            if ($Method -eq 'Head') {
                if ([string]$Uri -cne 'https://github.com/ggonn-arg/gonix/releases/latest/download/gonix.zip') {
                    throw 'Unexpected release lookup'
                }
                $location = if ($script:launcherFailure -eq 'redirect') { 'https://example.invalid/gonix.zip' }
                else { 'https://github.com/ggonn-arg/gonix/releases/download/v1.0.4/gonix.zip' }
                @{ Headers = @{ Location = $location } }
            }
            elseif ([string]$Uri -ceq 'https://github.com/ggonn-arg/gonix/releases/download/v1.0.4/gonix.zip.sha256') {
                $digest = if ($script:launcherFailure -eq 'hash') { '0' * 64 }
                else { (Get-FileHash -LiteralPath $script:releaseArchive -Algorithm SHA256).Hash }
                Set-Content -LiteralPath $OutFile -Value "$digest  gonix.zip" -Encoding ASCII
            }
            elseif ([string]$Uri -ceq 'https://github.com/ggonn-arg/gonix/releases/download/v1.0.4/gonix.zip') {
                Copy-Item -LiteralPath $script:releaseArchive -Destination $OutFile
                if ($script:launcherFailure -eq 'download') { throw 'Connection interrupted' }
            }
            else { throw 'Unexpected download URL' }
        }
        Mock Read-Host { '' }
        Mock Start-Process {
            $entryPoint = [regex]::Match($ArgumentList[0], '-File "([^"]+)"').Groups[1].Value
            $script:launchedContents = Get-Content -LiteralPath $entryPoint -Raw
            [pscustomobject]@{ ExitCode = 23 }
        }

        $previousCode = $global:LASTEXITCODE
        try {
            irm https://ggonn-arg.github.io/gonix/win.txt | iex
            $global:LASTEXITCODE | Should -Be $ExpectedCode
        }
        finally { $global:LASTEXITCODE = $previousCode }
        Should -Invoke Invoke-RestMethod -Times 1 -Exactly

        if ($Failure) {
            Should -Invoke Start-Process -Times 0 -Exactly
            Test-Path -LiteralPath (Join-Path $script:releaseWorkspace 'package') | Should -BeFalse
        }
        else {
            Should -Invoke Start-Process -Times 1 -Exactly
            $script:launchedContents | Should -Match '# Local launcher fixture'
        }
        if ($Failure -eq 'redirect') {
            Should -Invoke Invoke-WebRequest -Times 0 -Exactly -ParameterFilter { $Method -ne 'Head' }
        }
        Test-Path -LiteralPath $script:releaseWorkspace | Should -BeFalse
    }

    It 'previsualiza un cambio del registro sin aplicar ni guardar historial' {
        Mock Get-TweakById {
            [pscustomobject]@{
                id = 'preview-test'; nombre = 'Preview'; tipo = 'registro'; riesgo = 'bajo'
                cambios = @([pscustomobject]@{ ruta = $script:testKey; nombre = 'DryRunProbe'; valor = 2; tipoValor = 'DWord' })
            }
        }
        Mock Get-RegState { [pscustomobject]@{ Existe = $true; Valor = 1; Tipo = 'DWord' } }
        Mock Set-RegValue { throw 'DryRun wrote registry' }
        Mock Write-History { throw 'DryRun wrote history' }

        $plan = Get-GonixTweakPlan -Ids 'preview-test'
        $plan.Estado | Should -Be 'Pendiente'
        $plan.Cambios[0].ValorActual | Should -Be 1
        $plan.Cambios[0].ValorPropuesto | Should -Be 2
        Should -Invoke Set-RegValue -Times 0 -Exactly
        Should -Invoke Write-History -Times 0 -Exactly
    }

    It 'restaura desde el cambio más nuevo y se detiene ante el primer error' {
        Mock Read-History {
            @(
                [pscustomobject]@{ TweakId = 'oldest'; Lote = 'first' }
                [pscustomobject]@{ TweakId = 'blocked'; Lote = 'second' }
                [pscustomobject]@{ TweakId = 'newest'; Lote = 'third' }
            )
        }
        Mock Invoke-HistoryUndoEntry { if ($Entrada.TweakId -eq 'blocked') { throw 'Blocked' } }
        Mock Write-History { $script:remainingUndo = @($Lista.TweakId) }

        $result = Undo-Lote -All
        $result.Ok | Should -Be 1
        $result.Fallos | Should -Be 1
        $result.Total | Should -Be 3
        ($script:remainingUndo -join ',') | Should -Be 'oldest,blocked'
        Should -Invoke Invoke-HistoryUndoEntry -ParameterFilter { $Entrada.TweakId -eq 'oldest' } -Times 0 -Exactly
    }

    It 'no usa Invoke-Expression en los scripts activos' {
        $matches = Get-ChildItem -Path $script:root -Recurse -Filter *.ps1 |
            Where-Object { $_.FullName -notlike (Join-Path $script:root 'Tests') + '*' } |
            Select-String -Pattern 'Invoke-Expression'
        @($matches).Count | Should -Be 0
    }

    It 'todos los archivos JSON siguen siendo JSON valido' {
        $invalid = @()
        Get-ChildItem -Path $script:root -Recurse -Filter *.json | ForEach-Object {
            try {
                Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop | Out-Null
            } catch {
                $invalid += $_.FullName
            }
        }
        @($invalid).Count | Should -Be 0
    }

    It 'conserva el logo y los menus dinamicos principales' {
        $ui = Get-Content -LiteralPath (Join-Path $script:root 'lib\UI.ps1') -Raw -Encoding UTF8
        $ui | Should -Match 'Optimizador de Windows 11'
        $ui | Should -Match 'function Show-MainMenu'
        $ui | Should -Match 'function Show-TweaksMenu'
        $ui | Should -Match 'function Show-GamingAdvisor'
        $ui | Should -Match 'function Show-ApplicationsMenu'
        $ui | Should -Match 'function Show-StartupMenu'
        $ui | Should -Match 'function Show-GonixSupport'
        $ui | Should -Match 'Asistente Gaming'
        $ui | Should -Match 'OPTIMIZAR'
        $ui | Should -Match 'APLICACIONES'
        $ui | Should -Match 'MANTENIMIENTO'
        $ui | Should -Match 'Elegir ajustes manualmente'
        $ui | Should -Match '\$script:InfoSistema'
        $ui | Should -Match '\$script:InfoGPU'
        $ui | Should -Match "Write-MenuItem '9' 'Detectar ajustes revertidos'"
        $ui | Should -Match 'Get-TweaksByCategory'
        $mainMenu = [regex]::Match($ui, '(?s)function Show-MainMenu \{(.*?)function Show-LanguageMenu').Groups[1].Value
        $menuNumbers = [regex]::Matches($mainMenu, "Write-MenuItem '(\d)'") | ForEach-Object { $_.Groups[1].Value }
        ($menuNumbers -join ',') | Should -Be '1,2,3,4,5,6,7,8,9,0'
        $mainMenu | Should -Match "Write-MenuItem 'K' 'Apoyar Gonix \(voluntario\)'"
        $mainMenu | Should -Match "Write-MenuItem 'L' 'Cambiar idioma'"
        $mainMenu | Should -Match "'k' \{ Show-GonixSupport \}"
        $mainMenu | Should -Match "'l' \{ Show-LanguageMenu \}"
    }

    It 'despide al usuario actual por su nombre en español e inglés' {
        $settingsPath = Get-GonixSettingsPath
        $settingsExisted = Test-Path -LiteralPath $settingsPath
        $previousSettings = if ($settingsExisted) { Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 } else { $null }
        $previousLocale = $script:GonixLocale
        $previousLanguage = $script:GonixLanguageCode
        $script:goodbyeOutput = New-Object System.Collections.ArrayList
        $userName = [Environment]::UserName
        $languages = @(
            [pscustomobject]@{ Code = 'es-AR'; Expected = ('   ' + [char]0xA1 + "Chau, $userName!") }
            [pscustomobject]@{ Code = 'en-US'; Expected = "   Bye, $userName!" }
        )
        Mock Write-Banner {}
        Mock Show-SystemInfo {}
        Mock Write-MenuItem {}
        Mock Read-GonixInput { '0' }
        Mock Write-Host { [void]$script:goodbyeOutput.Add([string]$Object) }

        try {
            foreach ($language in $languages) {
                Set-GonixLanguage -LanguageCode $language.Code
                $script:goodbyeOutput.Clear()

                Show-MainMenu

                [string]$script:goodbyeOutput[$script:goodbyeOutput.Count - 1] | Should -Be $language.Expected
            }
        }
        finally {
            $script:GonixLocale = $previousLocale
            $script:GonixLanguageCode = $previousLanguage
            if ($settingsExisted) {
                Set-Content -LiteralPath $settingsPath -Value $previousSettings -Encoding UTF8
            }
            else {
                Remove-Item -LiteralPath $settingsPath -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'muestra las especificaciones locales bajo el titulo del banner' {
        $infoAnterior = $script:InfoSistema
        $gpuAnterior = $script:InfoGPU
        $script:InfoSistema = 'Windows 11 Pro | CPU de prueba | RAM: 16 GB'
        $script:InfoGPU = 'GPU de prueba'
        $script:bannerLines = New-Object System.Collections.ArrayList
        Mock Clear-Host {}
        Mock Write-Host { [void]$script:bannerLines.Add([string]$Object) }

        try {
            Write-Banner
            ($script:bannerLines -join "`n") | Should -Match '(?s)Windows 11 Pro.*CPU de prueba.*RAM: 16 GB.*GPU: GPU de prueba'
        }
        finally {
            $script:InfoSistema = $infoAnterior
            $script:InfoGPU = $gpuAnterior
        }
    }

    It 'ofrece ambos enlaces y solo los abre cuando se eligen' {
        $script:supportSelections = @('1', '2', '0')
        $script:supportSelectionIndex = 0
        $script:openedSupportUrls = New-Object System.Collections.ArrayList
        Mock Read-Host {
            $answer = $script:supportSelections[$script:supportSelectionIndex]
            $script:supportSelectionIndex++
            return $answer
        }
        Mock Write-Banner {}
        Mock Write-Host {}
        Mock Start-Process { [void]$script:openedSupportUrls.Add($FilePath) }
        Mock Wait-Enter {}

        Show-GonixSupport

        @($script:openedSupportUrls).Count | Should -Be 2
        $script:openedSupportUrls[0] | Should -Be 'https://ko-fi.com/gonix'
        $script:openedSupportUrls[1] | Should -Be 'https://ceneka.net/gonnsttar'
        Should -Invoke Start-Process -Times 2 -Exactly
    }

    It 'publica la plataforma de apoyo en GitHub Sponsors' {
        $funding = Get-Content -LiteralPath (Join-Path $script:root '.github\FUNDING.yml') -Raw -Encoding UTF8
        $funding | Should -Match '(?m)^ko_fi:\s*gonix\s*$'
        $funding | Should -Match '(?m)^\s+-\s+https://ceneka\.net/gonnsttar\s*$'
    }

    It 'todos los perfiles apuntan a tweaks existentes' {
        $ids = @{}
        Get-ChildItem -LiteralPath (Join-Path $script:root 'tweaks') -Filter *.json |
            Where-Object { $_.Name -notin @('apps.json','bloatware.json') } |
            ForEach-Object {
                $items = Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($item in $items) {
                    if ($item.id) { $ids[$item.id] = $true }
                }
            }

        $invalid = @()
        Get-ChildItem -LiteralPath (Join-Path $script:root 'profiles') -Filter *.json | ForEach-Object {
            $profile = Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($id in @($profile.tweaks)) {
                if (-not $ids.ContainsKey($id)) { $invalid += "$($_.Name): $id" }
            }
        }
        @($invalid).Count | Should -Be 0
    }

    It 'cada idioma tiene traducciones para todos los perfiles y tweaks' {
        $profileIds = @(Get-ChildItem -LiteralPath (Join-Path $script:root 'profiles') -Filter *.json |
            ForEach-Object { $_.BaseName })
        $requiredText = New-Object System.Collections.Generic.List[string]
        $sourceFiles = @(Get-ChildItem -LiteralPath (Join-Path $script:root 'lib') -Filter *.ps1 |
            ForEach-Object { $_.FullName })
        $textPatterns = @(
            "(?m)\bTF\s+'([^']*)'",
            '(?m)\bTF\s+"([^"]*)"',
            "(?m)\bT\s+'([^']*)'",
            "(?m)\b(?:Write-Info|Write-Ok|Write-Warn|Write-Fail|Read-GonixInput|Confirm-Gonix)\s+'([^']*)'",
            "(?m)\bWrite-MenuItem\s+'[^']+'\s+'([^']*)'",
            "(?m)\bWrite-Host\s+'([^']*)'"
        )
        foreach ($sourceFile in $sourceFiles) {
            $source = Get-Content -LiteralPath $sourceFile -Raw -Encoding UTF8
            foreach ($pattern in $textPatterns) {
                foreach ($match in [regex]::Matches($source, $pattern)) {
                    $key = $match.Groups[1].Value.Trim()
                    if ($key -and [regex]::IsMatch($key, '\p{L}')) { $requiredText.Add($key) }
                }
            }
        }
        foreach ($category in Read-JsonArray (Join-Path $script:root 'tweaks\apps.json')) {
            $requiredText.Add([string]$category.categoria)
            foreach ($app in $category.apps) { $requiredText.Add([string]$app.nombre) }
        }
        foreach ($app in Read-JsonArray (Join-Path $script:root 'tweaks\bloatware.json')) {
            $requiredText.Add([string]$app.nombre)
            if ($app.aviso) { $requiredText.Add([string]$app.aviso) }
        }
        $requiredText = @($requiredText | Select-Object -Unique)
        $tweakIds = @()
        $tweakSource = @{}
        Get-ChildItem -LiteralPath (Join-Path $script:root 'tweaks') -Filter *.json |
            Where-Object { $_.Name -notin @('apps.json','bloatware.json') } |
            ForEach-Object {
                $items = Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                $tweakIds += @($items | ForEach-Object { $_.id })
                foreach ($item in $items) { $tweakSource[$item.id] = $item.descripcion }
            }
        $profileSource = @{}
        Get-ChildItem -LiteralPath (Join-Path $script:root 'profiles') -Filter *.json |
            ForEach-Object {
                $profile = Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                $profileSource[$_.BaseName] = $profile.descripcion
            }

        foreach ($language in Get-GonixLanguages) {
            $locale = Read-JsonObject (Join-Path $script:root "locales\$($language.Code).json")
            $locale.code | Should -Be $language.Code
            if ($language.Code -ne 'es-AR') {
                foreach ($key in @(
                    'Cambiar idioma',
                    ('Eleg' + [char]0xED + ' un idioma'),
                    '--- Idioma de Gonix ---',
                    'Idioma cambiado a {0}.',
                    'No se pudo cambiar el idioma: {0}',
                    'Error inesperado: {0}',
                    'Enter para salir',
                    '{0} ({1} ajustes)',
                    'PC: {0} | GPU: {1}'
                )) {
                    $locale.text.PSObject.Properties[$key] | Should -Not -BeNullOrEmpty -Because "$($language.Code): $key"
                }
                foreach ($key in $requiredText) {
                    $locale.text.PSObject.Properties[$key] | Should -Not -BeNullOrEmpty -Because "$($language.Code): $key"
                }
            }
            foreach ($id in $profileIds) {
                $entry = $locale.profiles.PSObject.Properties[$id]
                $entry | Should -Not -BeNullOrEmpty
                $entry.Value.nombre | Should -Not -BeNullOrEmpty
                $entry.Value.descripcion | Should -Not -BeNullOrEmpty
                if ($language.Code -eq 'es-AR') {
                    $entry.Value.descripcion | Should -Be $profileSource[$id] -Because "es-AR: profile $id"
                }
                else {
                    $entry.Value.descripcion | Should -Not -Be $profileSource[$id] -Because "$($language.Code): profile $id"
                }
            }
            foreach ($id in $tweakIds) {
                $entry = $locale.tweaks.PSObject.Properties[$id]
                $entry | Should -Not -BeNullOrEmpty
                $entry.Value.nombre | Should -Not -BeNullOrEmpty
                $entry.Value.descripcion | Should -Not -BeNullOrEmpty
                if ($language.Code -eq 'es-AR') {
                    $entry.Value.descripcion | Should -Be $tweakSource[$id] -Because "es-AR: tweak $id"
                }
                else {
                    $entry.Value.descripcion | Should -Not -Be $tweakSource[$id] -Because "$($language.Code): tweak $id"
                }
            }
            foreach ($text in $locale.text.PSObject.Properties) {
                $sourcePlaceholders = @([regex]::Matches($text.Name, '\{(\d+)(?:[^}]*)\}') |
                    ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique) -join ','
                $targetPlaceholders = @([regex]::Matches([string]$text.Value, '\{(\d+)(?:[^}]*)\}') |
                    ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique) -join ','
                $targetPlaceholders | Should -Be $sourcePlaceholders
            }
        }
    }

    It 'guarda el idioma elegido y traduce las etiquetas de la interfaz' {
        $settingsPath = Get-GonixSettingsPath
        $settingsExisted = Test-Path -LiteralPath $settingsPath
        $previousSettings = if ($settingsExisted) { Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 } else { $null }
        $previousLanguage = $script:GonixLanguageCode
        $previousLocale = $script:GonixLocale
        $previousTweaks = $script:Tweaks
        $previousProfiles = $script:Perfiles
        try {
            Set-GonixLanguage -LanguageCode 'en-US'
            $script:GonixLanguageCode | Should -Be 'en-US'
            (Read-JsonObject $settingsPath).language | Should -Be 'en-US'
            Initialize-GonixLocalization
            $script:GonixLanguageCode | Should -Be 'en-US'
            (T 'Cambiar idioma') | Should -Not -Be 'Cambiar idioma'

            $script:Tweaks = @(Read-JsonArray (Join-Path $script:root 'tweaks\rendimiento.json') |
                Where-Object { $_.id -eq 'enable-game-mode' })
            $profile = Read-JsonObject (Join-Path $script:root 'profiles\gaming.json')
            $profile | Add-Member -NotePropertyName GonixId -NotePropertyValue 'gaming' -Force
            $script:Perfiles = @($profile)
            Apply-GonixCatalogLocalization
            $english = Read-JsonObject (Join-Path $script:root 'locales\en-US.json')
            $script:Tweaks[0].nombre | Should -Be $english.tweaks.'enable-game-mode'.nombre
            $script:Perfiles[0].nombre | Should -Be $english.profiles.gaming.nombre
        }
        finally {
            $script:GonixLanguageCode = $previousLanguage
            $script:GonixLocale = $previousLocale
            $script:Tweaks = $previousTweaks
            $script:Perfiles = $previousProfiles
            if ($settingsExisted) {
                Set-Content -LiteralPath $settingsPath -Value $previousSettings -Encoding UTF8
            }
            else {
                Remove-Item -LiteralPath $settingsPath -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'formatea numeros segun el idioma seleccionado' {
        $previousLanguage = $script:GonixLanguageCode
        try {
            $script:GonixLanguageCode = 'en-US'
            (TF '{0:N1}' @([decimal]1.5)) | Should -Be '1.5'
            $script:GonixLanguageCode = 'es-AR'
            (TF '{0:N1}' @([decimal]1.5)) | Should -Be '1,5'
        }
        finally {
            $script:GonixLanguageCode = $previousLanguage
        }
    }

    It 'usa una frase de consentimiento de riesgo alto según el idioma' {
        $previousLanguage = $script:GonixLanguageCode
        $expected = [ordered]@{
            'es-AR' = 'ACEPTO'
            'en-US' = 'I ACCEPT'
        }
        try {
            foreach ($code in $expected.Keys) {
                $script:GonixLanguageCode = $code
                (Get-GonixConsentPhrase) | Should -Be $expected[$code]
            }
            foreach ($code in $expected.Keys) {
                $script:GonixLanguageCode = $code
                (Test-GonixConsentResponse 'ACEPTO') | Should -BeTrue
                (Test-GonixConsentResponse 'I ACCEPT') | Should -BeTrue
            }
        }
        finally {
            $script:GonixLanguageCode = $previousLanguage
        }
    }

    It 'solo ofrece español e inglés y rechaza idiomas retirados' {
        $languages = @(Get-GonixLanguages)
        $languages.Count | Should -Be 2
        @($languages.Code) | Should -Contain 'es-AR'
        @($languages.Code) | Should -Contain 'en-US'
        { Set-GonixLanguage -LanguageCode 'zh-CN' } | Should -Throw
    }

    It 'ignora una preferencia guardada para un idioma retirado' {
        $settingsPath = Get-GonixSettingsPath
        $previousSettings = if (Test-Path -LiteralPath $settingsPath) {
            Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8
        } else {
            $null
        }
        $previousLanguage = $script:GonixLanguageCode
        $previousLocale = $script:GonixLocale
        $previousCulture = [Threading.Thread]::CurrentThread.CurrentUICulture
        try {
            [Threading.Thread]::CurrentThread.CurrentUICulture =
                [Globalization.CultureInfo]::GetCultureInfo('en-US')
            [pscustomobject]@{ language = 'zh-CN' } |
                ConvertTo-Json | Set-Content -LiteralPath $settingsPath -Encoding UTF8
            Mock Write-Warn {}

            Initialize-GonixLocalization

            $script:GonixLanguageCode | Should -Be 'en-US'
            $script:GonixLocale.code | Should -Be 'en-US'
        }
        finally {
            [Threading.Thread]::CurrentThread.CurrentUICulture = $previousCulture
            $script:GonixLanguageCode = $previousLanguage
            $script:GonixLocale = $previousLocale
            if ($null -ne $previousSettings) {
                Set-Content -LiteralPath $settingsPath -Value $previousSettings -Encoding UTF8
            }
            else {
                Remove-Item -LiteralPath $settingsPath -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'detecta inglés si Windows usa un idioma no compatible y español si es una variante de español' {
        $previousCulture = [Threading.Thread]::CurrentThread.CurrentUICulture
        try {
            [Threading.Thread]::CurrentThread.CurrentUICulture =
                [Globalization.CultureInfo]::GetCultureInfo('ru-RU')
            Get-DetectedGonixLanguage | Should -Be 'en-US'
            [Threading.Thread]::CurrentThread.CurrentUICulture =
                [Globalization.CultureInfo]::GetCultureInfo('es-MX')
            Get-DetectedGonixLanguage | Should -Be 'es-AR'
        }
        finally {
            [Threading.Thread]::CurrentThread.CurrentUICulture = $previousCulture
        }
    }

    It 'omite máximo rendimiento y Core Parking en un Ryzen 9 X3D de dos CCD' {
        $script:ProtegeRyzenX3DDualCcd = $true
        try {
            foreach ($id in @('ultimate-performance-plan', 'disable-core-parking')) {
                $tweak = [pscustomobject]@{
                    id = $id
                    nombre = $id
                    tipo = 'accion'
                    accion = if ($id -eq 'ultimate-performance-plan') { 'plan-ultimate' } else { 'core-parking-off' }
                }
                (Invoke-TweakApply -Tweak $tweak).Estado | Should -Be 'omitido'
            }
            @($script:Pendientes).Count | Should -Be 0
        }
        finally {
            $script:ProtegeRyzenX3DDualCcd = $false
        }
    }

    It 'conserva los temporales modificados en las últimas 24 horas' {
        $cleanupRoot = Join-Path $script:GonixTestDataRoot 'cleanup'
        New-Item -ItemType Directory -Path $cleanupRoot -Force | Out-Null
        $oldFile = Join-Path $cleanupRoot 'old.tmp'
        $recentFile = Join-Path $cleanupRoot 'recent.tmp'
        Set-Content -LiteralPath $oldFile -Value 'old'
        Set-Content -LiteralPath $recentFile -Value 'recent'
        [IO.File]::SetLastWriteTime($oldFile, (Get-Date).AddHours(-25))
        [IO.File]::SetLastWriteTime($recentFile, (Get-Date).AddHours(-23))

        Clear-FolderContents -Ruta $cleanupRoot

        Test-Path -LiteralPath $oldFile | Should -BeFalse
        Test-Path -LiteralPath $recentFile | Should -BeTrue
    }

    It 'el perfil Recomendado solo incluye ajustes de riesgo bajo' {
        $catalog = @{}
        Get-ChildItem -LiteralPath (Join-Path $script:root 'tweaks') -Filter *.json |
            Where-Object { $_.Name -notin @('apps.json','bloatware.json') } |
            ForEach-Object {
                $items = Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($item in $items) { $catalog[$item.id] = $item }
            }
        $profile = Read-JsonObject (Join-Path $script:root 'profiles\recomendado.json')

        foreach ($id in @($profile.tweaks)) {
            $catalog.ContainsKey($id) | Should -BeTrue
            $catalog[$id].riesgo | Should -Be 'bajo'
        }
    }

    It 'separa Gaming de los ajustes de alto riesgo' {
        $profile = Read-JsonObject (Join-Path $script:root 'profiles\gaming.json')
        $profile.tweaks | Should -Contain 'disable-telemetry'
        $profile.tweaks | Should -Contain 'disable-start-suggestions'
        $profile.tweaks | Should -Contain 'enable-end-task'
        $profile.tweaks | Should -Contain 'enable-game-mode'
        $profile.tweaks | Should -Contain 'disable-nagle-algorithm'
        $profile.tweaks | Should -Contain 'disable-usb-selective-suspend'
        $profile.tweaks | Should -Contain 'gpu-scheduling'
        $profile.tweaks | Should -Not -Contain 'ultimate-performance-plan'
        $profile.tweaks | Should -Not -Contain 'disable-core-parking'
        $profile.tweaks | Should -Not -Contain 'win32-priority-separation'

        $advanced = Read-JsonObject (Join-Path $script:root 'profiles\gaming-avanzado.json')
        $advanced.tweaks | Should -Contain 'ultimate-performance-plan'
        $advanced.tweaks | Should -Contain 'disable-core-parking'
        $advanced.tweaks | Should -Contain 'win32-priority-separation'
        $advanced.tweaks | Should -Contain 'disable-fso'
        @($advanced.tweaks | Select-Object -Unique).Count | Should -Be $advanced.tweaks.Count
    }

    It 'marca Nagle como experimental y de riesgo medio' {
        $catalog = Read-JsonArray (Join-Path $script:root 'tweaks\rendimiento.json')
        $nagle = $catalog | Where-Object { $_.id -eq 'disable-nagle-algorithm' }
        $nagle.experimental | Should -BeTrue
        $nagle.riesgo | Should -Be 'medio'
        (Get-RiskSuffix $nagle) | Should -Match 'experimental'
    }

    It 'solo pone Spooler en Manual sin impresoras y guarda la reversión' {
        $script:serviceStartCalls = New-Object System.Collections.ArrayList
        Mock Get-CimInstance { @() }
        Mock Get-ServiceStartup { [pscustomobject]@{ Start = 2; Delayed = $false } }
        Mock Set-ServiceStartup {
            [void]$script:serviceStartCalls.Add([pscustomobject]@{ Name = $Nombre; Start = $Start })
        }

        $action = $script:Acciones['spooler-manual-no-printers']
        $data = & $action.Apply
        $data.Servicio | Should -Be 'Spooler'
        $data.Start | Should -Be 2
        $script:serviceStartCalls[0].Start | Should -Be 3

        & $action.Undo $data
        $script:serviceStartCalls[1].Start | Should -Be 2
        $script:serviceStartCalls[1].Name | Should -Be 'Spooler'
    }

    It 'no cambia Spooler cuando encuentra una impresora ni SysMain sin SSD' {
        $script:serviceStartCalls = New-Object System.Collections.ArrayList
        Mock Get-CimInstance {
            switch ($ClassName) {
                'Win32_Printer' { [pscustomobject]@{ Name = 'Printer'; DriverName = 'Test' } }
                'MSFT_PhysicalDisk' { [pscustomobject]@{ MediaType = 3 } }
            }
        }
        Mock Get-ServiceStartup { [pscustomobject]@{ Start = 2; Delayed = $false } }
        Mock Set-ServiceStartup {
            [void]$script:serviceStartCalls.Add([pscustomobject]@{ Name = $Nombre; Start = $Start })
        }

        $spooler = & $script:Acciones['spooler-manual-no-printers'].Apply
        $spooler.NoAplicable | Should -BeTrue
        Test-GonixServiceCondition -Condition 'ssd-present' | Should -BeFalse
        @($script:serviceStartCalls).Count | Should -Be 0
    }

    It 'no administra servicios explícitamente excluidos' {
        $core = Get-Content -LiteralPath (Join-Path $script:root 'lib\Core.ps1') -Raw -Encoding UTF8
        foreach ($service in @(
            'XblAuthManager','XblGameSave','XboxGipSvc','XboxNetApiSvc','WSearch','wuauserv',
            'TabletInputService','WinDefend','Audiosrv','Dhcp','Dnscache','bthserv'
        )) {
            $core | Should -Not -Match ([regex]::Escape("'$service'"))
        }
    }

    It 'omite Máximo rendimiento y Core Parking en notebooks' {
        $previousLaptopState = $script:EsPortatil
        $script:EsPortatil = $true
        Mock Write-Warn {}
        Mock Write-Log {}
        try {
            foreach ($id in @('ultimate-performance-plan', 'disable-core-parking')) {
                $accion = if ($id -eq 'ultimate-performance-plan') { 'plan-ultimate' } else { 'core-parking-off' }
                $tweak = [pscustomobject]@{
                    id = $id
                    nombre = $id
                    tipo = 'accion'
                    accion = $accion
                }
                $result = Invoke-TweakApply -Tweak $tweak
                $result.Estado | Should -Be 'omitido'
            }
            @((Read-History) | Where-Object { $_.TweakId -in @('ultimate-performance-plan', 'disable-core-parking') }).Count |
                Should -Be 0
        }
        finally {
            $script:EsPortatil = $previousLaptopState
        }
    }

    It 'reconoce Intel Arc como compatible con la recomendación de HAGS' {
        $diagnostico = [pscustomobject]@{
            ModoJuego = 'Activado'
            CapturaJuego = 'Grabación en segundo plano desactivada'
            GPU = @([pscustomobject]@{ Nombre = 'Intel(R) Arc(TM) A770 Graphics' })
            HAGS = 'Desactivada'
            TipoEquipo = 'Escritorio'
            EsPortatil = $false
            PlanEnergia = 'Balanced'
        }

        $recomendaciones = @(Get-GamingRecommendations -Diagnostico $diagnostico)
        @($recomendaciones | Where-Object { $_.Titulo -match 'HAGS' -and $_.Nivel -eq 'MEDIO' }).Count |
            Should -Be 1
    }

    It 'los perfiles de oficina y notebook incluyen la base Recomendado sin añadir energía avanzada' {
        $base = @(Read-JsonObject (Join-Path $script:root 'profiles\recomendado.json')).tweaks
        foreach ($nombre in @('oficina', 'notebook')) {
            $profile = Read-JsonObject (Join-Path $script:root "profiles\$nombre.json")
            foreach ($id in $base) {
                $profile.tweaks | Should -Contain $id
            }
            $profile.tweaks | Should -Not -Contain 'ultimate-performance-plan'
            $profile.tweaks | Should -Not -Contain 'disable-core-parking'
        }
        $oficina = Read-JsonObject (Join-Path $script:root 'profiles\oficina.json')
        $oficina.tweaks | Should -Contain 'disable-activity-history'
        $oficina.tweaks | Should -Contain 'disable-startup-delay'
        $notebook = Read-JsonObject (Join-Path $script:root 'profiles\notebook.json')
        $notebook.tweaks | Should -Contain 'disable-background-apps'
    }

    It 'el diagnóstico Gaming informa el equipo sin modificarlo' {
        Mock Get-CimInstance {
            switch ($ClassName) {
                'Win32_OperatingSystem' {
                    [pscustomobject]@{ Caption = 'Windows 11 Pro'; BuildNumber = '26100' }
                }
                'Win32_Processor' {
                    [pscustomobject]@{ Name = 'CPU de prueba'; NumberOfCores = 8; NumberOfLogicalProcessors = 16 }
                }
                'Win32_ComputerSystem' {
                    [pscustomobject]@{ PCSystemType = 1; TotalPhysicalMemory = 16GB }
                }
                'Win32_VideoController' {
                    [pscustomobject]@{ Name = 'GPU de prueba'; DriverVersion = '1.2.3' }
                }
            }
        }
        Mock Get-RegState {
            param([string]$Ruta, [string]$Nombre)
            $valor = switch ($Nombre) {
                'AllowAutoGameMode' { 1 }
                'AutoGameModeEnabled' { 1 }
                'GameDVR_Enabled' { 0 }
                'AppCaptureEnabled' { 0 }
                'HwSchMode' { 2 }
                default { $null }
            }
            [pscustomobject]@{ Existe = ($null -ne $valor); Valor = $valor }
        }
        Mock powercfg.exe { $global:LASTEXITCODE = 0; 'Power Scheme GUID: test (Balanced)' }
        Mock Set-RegValue {}

        $report = Get-GamingDiagnostic

        $report.Windows | Should -Match '^Windows 11 Pro .+ 26100\)$'
        $report.CPU | Should -Match '^CPU de prueba \(8 .+ / 16 hilos\)$'
        $report.RAMGB | Should -Be 16
        $report.GPU[0].Nombre | Should -Be 'GPU de prueba'
        $report.ModoJuego | Should -Be 'Activado'
        $report.CapturaJuego | Should -Match '^Grabaci.n en segundo plano desactivada$'
        $report.HAGS | Should -Be 'Activada'
        $report.PlanEnergia | Should -Match 'Balanced'
        Should -Invoke Set-RegValue -Times 0 -Exactly
    }

    It 'detecta frecuencia actual y máxima por monitor sin mezclar pantallas' {
        Mock Get-CimInstance {
            if ($ClassName -eq 'WmiMonitorCurrentMode') {
                [pscustomobject]@{ InstanceName = 'DISPLAY-A'; CurrentRefreshRate = 60 }
            }
            elseif ($ClassName -eq 'WmiMonitorListedSupportedSourceModes') {
                [pscustomobject]@{
                    InstanceName = 'DISPLAY-A'
                    MonitorSourceModes = @(
                        [pscustomobject]@{ VerticalRefreshRateNumerator = 60; VerticalRefreshRateDenominator = 1 }
                        [pscustomobject]@{ VerticalRefreshRateNumerator = 144; VerticalRefreshRateDenominator = 1 }
                    )
                }
            }
        }

        $display = @(Get-GonixDisplayRefreshInfo)
        $display.Count | Should -Be 1
        $display[0].CurrentHz | Should -Be 60
        $display[0].MaximumHz | Should -Be 144
    }

    It 'advierte sobre pantalla a 60 Hz, un módulo RAM y fecha vieja de driver sin aplicar cambios' {
        $diagnostico = [pscustomobject]@{
            ModoJuego = 'Activado'
            CapturaJuego = 'Grabación en segundo plano desactivada'
            GPU = @([pscustomobject]@{
                Nombre = 'GPU de prueba'
                Driver = '1.0'
                DriverDate = (Get-Date).AddYears(-2)
            })
            Pantallas = @([pscustomobject]@{ CurrentHz = 60; MaximumHz = 144 })
            ModulosRAM = 1
            HAGS = 'Desactivada'
            TipoEquipo = 'Escritorio'
            EsPortatil = $false
            PlanEnergia = 'Balanced'
        }

        $recommendations = @(Get-GamingRecommendations -Diagnostico $diagnostico)
        @($recommendations | Where-Object { $_.Titulo -match 'frecuencia' }).Count | Should -Be 1
        @($recommendations | Where-Object { $_.Titulo -match 'memoria' }).Count | Should -Be 1
        @($recommendations | Where-Object { $_.Titulo -match 'controlador' }).Count | Should -Be 1
        $recommendations[-1].Nivel | Should -Be 'INFO'
    }

    It 'genera un diagnóstico copiable sin incluir números de serie' {
        $report = Copy-GamingDiagnostic -Diagnostico ([pscustomobject]@{
            Windows = 'Windows 11'
            CPU = 'Test CPU'
            TipoEquipo = 'Escritorio'
            RAMGB = 16
            ModulosRAM = 2
            GPU = @([pscustomobject]@{
                Nombre = 'Test GPU'
                Driver = '1.2'
                DriverDate = [datetime]'2025-01-01'
                SerialNumber = 'must-not-appear'
            })
            Pantallas = @([pscustomobject]@{ CurrentHz = 144 })
        })

        $report | Should -Match 'Windows 11'
        $report | Should -Match 'Test GPU'
        $report | Should -Match '144 Hz'
        $report | Should -Not -Match 'must-not-appear'
    }

    It 'detecta placa y discos y los muestra debajo del banner' {
        Mock Get-CimInstance {
            switch ($ClassName) {
                'Win32_BaseBoard' {
                    [pscustomobject]@{
                        Manufacturer = 'Gonix Test'
                        Product = 'Board 1'
                        Name = 'Board'
                    }
                }
                'Win32_DiskDrive' {
                    @(
                        [pscustomobject]@{ Model = 'Test SSD'; Size = 1000GB }
                        [pscustomobject]@{ Model = 'Test HDD'; Size = 2000GB }
                    )
                }
            }
        }
        Mock Clear-Host {}
        $script:capturedBanner = New-Object System.Collections.ArrayList
        Mock Write-Host { [void]$script:capturedBanner.Add([string]$Object) }
        $oldValues = @{
            InfoSistema = $script:InfoSistema
            InfoGPU = $script:InfoGPU
            InfoPlaca = $script:InfoPlaca
            InfoAlmacenamiento = $script:InfoAlmacenamiento
        }
        try {
            $parts = Get-GonixHardwareParts
            $script:InfoSistema = 'PC test'
            $script:InfoGPU = 'GPU test'
            $script:InfoPlaca = $parts.Placa
            $script:InfoAlmacenamiento = $parts.Almacenamiento

            Write-Banner

            $parts.Placa | Should -Be 'Gonix Test Board 1'
            $parts.Almacenamiento | Should -Match 'Test SSD \(1000 GB\)'
            $parts.Almacenamiento | Should -Match 'Test HDD \(2000 GB\)'
            ($script:capturedBanner -join "`n") | Should -Match 'Placa: Gonix Test Board 1'
            ($script:capturedBanner -join "`n") | Should -Match 'Test SSD \(1000 GB\)'
        }
        finally {
            $script:InfoSistema = $oldValues.InfoSistema
            $script:InfoGPU = $oldValues.InfoGPU
            $script:InfoPlaca = $oldValues.InfoPlaca
            $script:InfoAlmacenamiento = $oldValues.InfoAlmacenamiento
        }
    }

    It 'advierte sobre HAGS en una GPU no compatible y recomienda Modo Juego si no está activo' {
        $diagnostico = [pscustomobject]@{
            ModoJuego = 'Configuración mixta'
            CapturaJuego = 'Grabación en segundo plano desactivada'
            GPU = @([pscustomobject]@{ Nombre = 'Radeon HD 5450' })
            HAGS = 'Activada'
            TipoEquipo = 'Escritorio'
            EsPortatil = $false
            PlanEnergia = 'Power Scheme GUID: test (Balanced)'
        }

        $recomendaciones = @(Get-GamingRecommendations -Diagnostico $diagnostico)

        $hags = @($recomendaciones | Where-Object { $_.Titulo -match 'HAGS' })
        $hags.Count | Should -Be 1 -Because 'una GPU no compatible debe avisar sobre HAGS'
        $hags[0].Nivel | Should -Match '^PRECAUCI' -Because 'HAGS no compatible debe tener nivel preventivo'
    }

    It 'marca HAGS como riesgo medio y energía como alto en notebooks' {
        $diagnostico = [pscustomobject]@{
            ModoJuego = 'Activado'
            CapturaJuego = 'Grabación en segundo plano desactivada'
            GPU = @([pscustomobject]@{ Nombre = 'NVIDIA GeForce GTX 1660 Ti' })
            HAGS = 'Desactivada'
            TipoEquipo = 'Portátil'
            EsPortatil = $true
            PlanEnergia = 'Power Scheme GUID: test (Balanced)'
        }

        $recomendaciones = @(Get-GamingRecommendations -Diagnostico $diagnostico)

        $hags = @($recomendaciones | Where-Object { $_.Titulo -match 'HAGS' })
        $hags[0].Nivel | Should -Be 'MEDIO'
        $energia = @($recomendaciones | Where-Object { $_.Titulo -match 'Energ' })
        $energia[0].Nivel | Should -Be 'ALTO'
        $energia[0].Advertencia | Should -Match 'No lo recomiendo con bater'
    }

    It 'Read-JsonArray carga los objetos individuales en Windows PowerShell' {
        foreach ($categoria in @('privacidad','sistema','rendimiento','avanzado')) {
            $items = @(Read-JsonArray (Join-Path $script:GonixRoot "tweaks\$categoria.json"))
            @($items).Count | Should -BeGreaterThan 0
            foreach ($item in $items) {
                $item.id | Should -Not -BeNullOrEmpty
            }
        }
    }
}
}
