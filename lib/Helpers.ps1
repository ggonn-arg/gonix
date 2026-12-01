# ============================================================
#  Helpers.ps1 - Utilidades comunes (mensajes, registro, servicios)
# ============================================================

function Get-GonixVersion {
    if (-not $script:GonixRoot) { return 'dev' }
    $versionPath = Join-Path $script:GonixRoot 'VERSION'
    if (-not (Test-Path -LiteralPath $versionPath -PathType Leaf)) {
        throw "No se encontró el archivo de versión: $versionPath"
    }
    $version = (Get-Content -LiteralPath $versionPath -Raw -Encoding ASCII).Trim()
    if ($version -notmatch '^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$') {
        throw "Versión inválida en $versionPath"
    }
    return $version
}

$script:GonixLocale = $null
$script:GonixLanguageCode = 'es-AR'

function Get-GonixLanguages {
    @(
        [pscustomobject]@{ Code = 'es-AR'; NativeName = 'Español (Latinoamérica)' }
        [pscustomobject]@{ Code = 'en-US'; NativeName = 'English' }
    )
}

function Get-DetectedGonixLanguage {
    $culture = [Globalization.CultureInfo]::CurrentUICulture.Name
    switch -Regex ($culture) {
        '^en' { return 'en-US' }
        '^es' { return 'es-AR' }
        default { return 'en-US' }
    }
}

function Get-GonixConsentPhrase {
    switch ($script:GonixLanguageCode) {
        'en-US' { return 'I ACCEPT' }
        default { return 'ACEPTO' }
    }
}

function Test-GonixConsentResponse {
    param([AllowNull()][string]$Response)
    $valid = @((Get-GonixConsentPhrase), 'ACEPTO', 'I ACCEPT')
    return ($valid -contains ([string]$Response).Trim())
}

function Get-GonixSettingsPath {
    $directory = if ($env:GONIX_TEST_DATA_ROOT) {
        $env:GONIX_TEST_DATA_ROOT
    } else {
        Join-Path $env:APPDATA 'Gonix'
    }
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }
    return (Join-Path $directory 'settings.json')
}

function Initialize-GonixLocalization {
    $language = Get-DetectedGonixLanguage
    $settingsPath = Get-GonixSettingsPath
    if (Test-Path -LiteralPath $settingsPath) {
        try {
            $settings = Read-JsonObject $settingsPath
            if ($settings.language -and @((Get-GonixLanguages).Code) -contains [string]$settings.language) {
                $language = [string]$settings.language
            }
            elseif ($settings.language) {
                Write-Warn (TF "Idioma guardado no compatible: '{0}'. Se usará el idioma de Windows." @($settings.language))
            }
        }
        catch {
            Write-Warn (TF 'No se pudo leer la preferencia de idioma: {0}. Se usará el idioma de Windows.' @($_.Exception.Message))
        }
    }

    $localePath = Join-Path (Join-Path $script:GonixRoot 'locales') "$language.json"
    $locale = Read-JsonObject $localePath
    if ([string]$locale.code -ne $language) {
        throw "El archivo de idioma '$localePath' no declara el código esperado."
    }
    $script:GonixLanguageCode = $language
    $script:GonixLocale = $locale
}

function Set-GonixLanguage {
    param([Parameter(Mandatory = $true)][string]$LanguageCode)
    if (@((Get-GonixLanguages).Code) -notcontains $LanguageCode) {
        throw "Idioma no compatible: '$LanguageCode'."
    }
    $localePath = Join-Path (Join-Path $script:GonixRoot 'locales') "$LanguageCode.json"
    $locale = Read-JsonObject $localePath
    if ([string]$locale.code -ne $LanguageCode) {
        throw "El archivo de idioma '$localePath' no declara el código esperado."
    }

    $settingsPath = Get-GonixSettingsPath
    $settings = [pscustomobject]@{ language = $LanguageCode }
    $settings | ConvertTo-Json | Set-Content -LiteralPath $settingsPath -Encoding UTF8
    $script:GonixLanguageCode = $LanguageCode
    $script:GonixLocale = $locale
}

function T {
    param([AllowEmptyString()][string]$Text)
    if (-not $script:GonixLocale -or -not $script:GonixLocale.text -or [string]::IsNullOrEmpty($Text)) {
        return $Text
    }
    $match = [regex]::Match($Text, '^(\s*)(.*?)(\s*)$')
    $translation = $script:GonixLocale.text.PSObject.Properties[$match.Groups[2].Value]
    if ($translation) { return $match.Groups[1].Value + [string]$translation.Value + $match.Groups[3].Value }
    return $Text
}

function TF {
    param([string]$Template, [object[]]$Arguments = @())
    $culture = [Globalization.CultureInfo]::GetCultureInfo($script:GonixLanguageCode)
    return [string]::Format($culture, (T $Template), $Arguments)
}

function Get-GonixLocalizedCatalogEntry {
    param(
        [Parameter(Mandatory = $true)][ValidateSet('profiles','tweaks')][string]$Kind,
        [Parameter(Mandatory = $true)][string]$Id
    )
    if (-not $script:GonixLocale -or -not $script:GonixLocale.$Kind) { return $null }
    $entry = $script:GonixLocale.$Kind.PSObject.Properties[$Id]
    if ($entry) { return $entry.Value }
    return $null
}

function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Carpeta de datos persistente (historial y log). No se borra al cerrar Gonix.
function Get-DataDir {
    $d = if ($env:GONIX_TEST_DATA_ROOT) {
        $env:GONIX_TEST_DATA_ROOT
    } else {
        Join-Path $env:ProgramData 'Gonix'
    }
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
    if (-not $env:GONIX_TEST_DATA_ROOT) {
        $directory = Get-Item -LiteralPath $d -Force -ErrorAction Stop
        if (-not $directory.PSIsContainer -or ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "La carpeta de datos de Gonix no es un directorio seguro: '$d'."
        }
        Set-GonixProtectedAcl -Path $d -Directory
    }
    return $d
}

function Set-GonixProtectedAcl {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [switch]$Directory
    )
    $acl = Get-Acl -LiteralPath $Path -ErrorAction Stop
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($rule in @($acl.Access)) { [void]$acl.RemoveAccessRuleSpecific($rule) }

    $administrators = New-Object Security.Principal.SecurityIdentifier('S-1-5-32-544')
    $system = New-Object Security.Principal.SecurityIdentifier('S-1-5-18')
    $acl.SetOwner($administrators)
    $inheritance = if ($Directory) {
        [Security.AccessControl.InheritanceFlags]::ContainerInherit -bor
            [Security.AccessControl.InheritanceFlags]::ObjectInherit
    } else {
        [Security.AccessControl.InheritanceFlags]::None
    }
    $propagation = [Security.AccessControl.PropagationFlags]::None
    $allow = [Security.AccessControl.AccessControlType]::Allow
    foreach ($sid in @($administrators, $system)) {
        $access = New-Object Security.AccessControl.FileSystemAccessRule(
            $sid,
            [Security.AccessControl.FileSystemRights]::FullControl,
            $inheritance,
            $propagation,
            $allow
        )
        [void]$acl.AddAccessRule($access)
    }
    Set-Acl -LiteralPath $Path -AclObject $acl -ErrorAction Stop
}

function Test-GonixTrustedHistoryOwner {
    param([Parameter(Mandatory = $true)][string]$Path)
    if ($env:GONIX_TEST_DATA_ROOT) { return $true }

    $ownerSid = (Get-Acl -LiteralPath $Path -ErrorAction Stop).GetOwner(
        [Security.Principal.SecurityIdentifier]
    ).Value
    if ($ownerSid -in @('S-1-5-32-544', 'S-1-5-18')) { return $true }

    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ($ownerSid -eq $identity.User.Value -and (Test-Admin))
}

function Write-Log {
    param([string]$Mensaje)
    try {
        $l = Join-Path (Get-DataDir) 'gonix.log'
        Add-Content -LiteralPath $l -Value ('{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Mensaje) -Encoding UTF8
    } catch {}
}

# ---------- Mensajes ----------
function Write-Ok   { param([string]$T) Write-Host "   [OK] $(T $T)" -ForegroundColor Green }
function Write-Warn { param([string]$T) Write-Host "   [!]  $(T $T)" -ForegroundColor Yellow }
function Write-Fail { param([string]$T) Write-Host "   [X]  $(T $T)" -ForegroundColor Red }
function Write-Info { param([string]$T) Write-Host "   $(T $T)" -ForegroundColor DarkGray }

function Write-MenuItem {
    param([string]$Tecla, [string]$Texto, [string]$Color = 'White')
    Write-Host ('   [{0}] ' -f $Tecla) -ForegroundColor Cyan -NoNewline
    Write-Host (T $Texto) -ForegroundColor $Color
}

function Read-GonixInput {
    param([string]$Prompt)
    return (Read-Host (T $Prompt))
}

function Confirm-Gonix {
    param([string]$Pregunta)
    $respuesta = switch ($script:GonixLanguageCode) {
        'en-US' { '(y/n)' }
        default { '(s/n)' }
    }
    $r = [string](Read-GonixInput "   $(T $Pregunta) $respuesta")
    $r = $r.Trim()
    return ($r -match '^(s|si|sí|sì|y|yes|sim|oui|o|ja|j|是|हाँ|हां)$')
}

function Wait-Enter { [void](Read-GonixInput '   Enter para continuar') }

# Convierte "1,3,5-7" en índices base 0 válidos (sin repetir, dentro de 1..Max)
function ConvertTo-Indices {
    param([string]$Texto, [int]$Max)
    $res = New-Object System.Collections.Generic.List[int]
    foreach ($p in ($Texto -split '[,\s]+')) {
        if ($p -match '^(\d{1,4})-(\d{1,4})$') {
            $a = [int]$Matches[1]; $b = [int]$Matches[2]
            for ($i = $a; $i -le $b; $i++) {
                if ($i -ge 1 -and $i -le $Max -and -not $res.Contains($i - 1)) { $res.Add($i - 1) }
            }
        }
        elseif ($p -match '^\d{1,4}$') {
            $n = [int]$p
            if ($n -ge 1 -and $n -le $Max -and -not $res.Contains($n - 1)) { $res.Add($n - 1) }
        }
    }
    return , @($res.ToArray())
}

# ---------- JSON (siempre UTF-8, con o sin BOM) ----------
function Convert-JsObject {
    param($Value)

    if ($null -eq $Value) { return $null }
    if ($Value -is [System.Collections.Generic.Dictionary[string,object]]) {
        $properties = [ordered]@{}
        foreach ($key in $Value.Keys) {
            $properties[$key] = Convert-JsObject $Value[$key]
        }
        return [pscustomobject]$properties
    }
    if ($Value -is [System.Collections.IDictionary]) {
        $properties = [ordered]@{}
        foreach ($key in $Value.Keys) {
            $properties[$key] = Convert-JsObject $Value[$key]
        }
        return [pscustomobject]$properties
    }
    if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string]) {
        $items = New-Object System.Collections.Generic.List[object]
        foreach ($item in $Value) {
            $items.Add((Convert-JsObject $item))
        }
        return $items.ToArray()
    }
    return $Value
}

function Read-JsonArray {
    param([string]$Ruta)
    $raw = Get-Content -LiteralPath $Ruta -Raw -Encoding UTF8
    try {
        Add-Type -AssemblyName System.Web.Extensions -ErrorAction Stop
        $serializer = New-Object System.Web.Script.Serialization.JavaScriptSerializer
        $serializer.MaxJsonLength = [int]::MaxValue
        $value = $serializer.DeserializeObject($raw)
        $result = New-Object System.Collections.Generic.List[object]
        foreach ($item in @($value)) {
            $result.Add((Convert-JsObject $item))
        }
        return $result.ToArray()
    }
    catch {
        throw "No se pudo leer JSON desde '$Ruta': $($_.Exception.Message)"
    }
}

function Read-JsonObject {
    param([string]$Ruta)
    $raw = Get-Content -LiteralPath $Ruta -Raw -Encoding UTF8
    return ($raw | ConvertFrom-Json)
}

# ---------- Registro ----------
function ConvertTo-RegistryValue {
    param($Valor, [string]$Tipo = 'DWord')
    switch ($Tipo) {
        'DWord' {
            $n = [int64]$Valor
            if ($n -gt [int32]::MaxValue) { $n = $n - 4294967296 }   # 4294967295 -> -1 (0xFFFFFFFF)
            return [int32]$n
        }
        'QWord'       { return [int64]$Valor }
        'Binary'      { return , [byte[]]@($Valor) }
        'MultiString' { return , [string[]]@($Valor) }
        default       { return [string]$Valor }
    }
}

function Get-RegState {
    param([string]$Ruta, [string]$Nombre)
    $r = [pscustomobject]@{ Existe = $false; Valor = $null; Tipo = $null }
    try {
        if (-not (Test-Path -LiteralPath $Ruta)) { return $r }
        $k = Get-Item -LiteralPath $Ruta -ErrorAction Stop
        if (@($k.GetValueNames()) -contains $Nombre) {
            $r.Existe = $true
            $r.Valor  = $k.GetValue($Nombre, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            $r.Tipo   = $k.GetValueKind($Nombre).ToString()
        }
    } catch {}
    return $r
}

function Test-RegValueEqual {
    param($Actual, $Deseado, [string]$Tipo = 'DWord')
    $d = ConvertTo-RegistryValue -Valor $Deseado -Tipo $Tipo
    if ($d -is [array]) { return ((@($Actual) -join ',') -eq (@($d) -join ',')) }
    return ($Actual -eq $d)
}

function Set-RegValue {
    param([string]$Ruta, [string]$Nombre, $Valor, [string]$Tipo = 'DWord')
    if (-not (Test-Path -LiteralPath $Ruta)) { New-Item -Path $Ruta -Force -ErrorAction Stop | Out-Null }
    $v = ConvertTo-RegistryValue -Valor $Valor -Tipo $Tipo
    Set-ItemProperty -LiteralPath $Ruta -Name $Nombre -Value $v -Type $Tipo -Force -ErrorAction Stop
}

function Remove-RegValue {
    param([string]$Ruta, [string]$Nombre)
    if (Test-Path -LiteralPath $Ruta) {
        Remove-ItemProperty -LiteralPath $Ruta -Name $Nombre -Force -ErrorAction SilentlyContinue
    }
}

# ---------- Servicios (lee/restaura el modo de inicio real, incluido "retrasado") ----------
function Get-ServiceStartup {
    param([string]$Nombre)
    $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$Nombre"
    if (-not (Test-Path -LiteralPath $k)) { return $null }
    $p = Get-ItemProperty -LiteralPath $k
    $start = [int]$p.Start
    $delayed = $false
    if ($start -eq 2 -and ($p.PSObject.Properties.Name -contains 'DelayedAutostart') -and [int]$p.DelayedAutostart -eq 1) { $delayed = $true }
    return [pscustomobject]@{ Start = $start; Delayed = $delayed }
}

function Set-ServiceStartup {
    param([string]$Nombre, [int]$Start, [bool]$Delayed = $false)
    $modo = switch ($Start) {
        2 { if ($Delayed) { 'delayed-auto' } else { 'auto' } }
        3 { 'demand' }
        4 { 'disabled' }
        default { throw "Modo de inicio no soportado: $Start" }
    }
    & sc.exe config $Nombre start= $modo | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "sc.exe config falló para $Nombre (código $LASTEXITCODE)" }
}

# ---------- Planes de energía ----------
function Get-ActiveSchemeGuid {
    $out = (& powercfg.exe /getactivescheme) -join ' '
    if ($out -match '([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})') { return $Matches[1] }
    throw 'No se pudo leer el plan de energía activo.'
}

function Get-PowerSchemeGuids {
    $salida = @(& powercfg.exe /list 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "powercfg devolvió el código $LASTEXITCODE al listar los planes." }
    return @([regex]::Matches(($salida -join "`n"), '[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') |
        ForEach-Object { $_.Value } | Select-Object -Unique)
}
