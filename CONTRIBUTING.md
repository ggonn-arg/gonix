# Contribuir a Gonix

Usá un issue para proponer cambios o informar fallos. Para vulnerabilidades seguí la [política de seguridad](SECURITY.md). Indicá el resultado esperado y qué probaste en Windows.

## Ajustes y perfiles

Agregá un identificador único al JSON de la categoría correspondiente en `tweaks/`. Documentá qué se modifica, el riesgo, la compatibilidad, los efectos secundarios, los requisitos de reinicio y la evidencia disponible. Conservá los identificadores publicados para que Gonix pueda interpretar historiales previos. Incluí las traducciones de los catálogos activos y verificá la aplicación y la reversión en una VM descartable.

Los perfiles de `profiles/` enumeran identificadores del catálogo. Los [esquemas JSON](schemas/) definen la estructura. Los valores previos de registro y otros datos de reversión se guardan en el historial. El motor comprueba las entradas antes de usarlas.

## Traducciones

Los catálogos activos están en `locales/es-AR.json` y `locales/en-US.json`. Conservá las claves y los marcadores como `{0}` y `{1}`. Traducí el texto, los nombres y las descripciones de los ajustes y perfiles. Probá las pantallas y las confirmaciones antes de proponer la activación de un idioma.

## Verificación local

```powershell
Invoke-Pester -Path ./Tests/Gonix.Tests.ps1 -Output Detailed
Invoke-ScriptAnalyzer -Path . -Recurse -Severity Error
pwsh -NoProfile -File ./tools/Test-GonixCatalog.ps1
node tools/build-chat-catalog.cjs
node tools/build-chat-catalog.cjs --check
```

El repositorio usa Pester 5.7.1, PSScriptAnalyzer 1.23.0 y PowerShell 7.4 o superior para validar esquemas. Pester usa claves de prueba de HKCU. Si tocás operaciones de Windows, detallá las compilaciones de Windows y versiones de PowerShell que verificaste.

## Verificar una versión

El workflow **Gonix release** admite una ejecución manual con la versión a empaquetar. Los pushes a ramas `release-check/**` también ejecutan la validación. Consultá los ZIP y los inventarios en los artefactos de Actions. La publicación en Releases se activa con los tags `v*` y exige que la validación del paquete y sus certificaciones haya pasado.

Para validar el comando de instalación usá un snapshot de una VM descartable con Defender activo. Comprobá que, en una consola común, el comando indique que necesita PowerShell como administrador. Abrí Windows PowerShell con «Ejecutar como administrador», aceptá el aviso de Windows y comprobá que el comando abra el paquete esperado. Cerrá Gonix sin aplicar ajustes.
