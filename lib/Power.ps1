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
