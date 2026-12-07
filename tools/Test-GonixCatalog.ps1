#Requires -Version 7.4
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$tweakSchema = Join-Path $root 'schemas/tweaks.schema.json'
$profileSchema = Join-Path $root 'schemas/profile.schema.json'
$allIds = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

foreach ($category in 'privacidad', 'sistema', 'rendimiento', 'avanzado') {
    $file = Join-Path $root "tweaks/$category.json"
    $json = Get-Content -LiteralPath $file -Raw -Encoding UTF8
    if (-not (Test-Json -Json $json -SchemaFile $tweakSchema)) { throw "Invalid tweak catalog: $file" }
    foreach ($tweak in ($json | ConvertFrom-Json)) {
        if ($tweak.categoria -cne $category) { throw "Invalid category for $($tweak.id) in $file" }
        if (-not $allIds.Add($tweak.id)) { throw "Duplicate tweak ID: $($tweak.id)" }
    }
}

foreach ($file in Get-ChildItem -LiteralPath (Join-Path $root 'profiles') -Filter '*.json') {
    $json = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
    if (-not (Test-Json -Json $json -SchemaFile $profileSchema)) { throw "Invalid profile: $($file.Name)" }
    $profile = $json | ConvertFrom-Json
    foreach ($id in $profile.tweaks) {
        if (-not $allIds.Contains($id)) { throw "Unknown tweak $id in $($file.Name)" }
    }
}
