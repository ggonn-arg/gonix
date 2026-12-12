# Contributing to Gonix

**English** · [Español](#español)

Use an issue to report a bug or propose a change. Include the expected result and what you checked on Windows. Report vulnerabilities privately using the [security policy](SECURITY.md).

## Settings and profiles

Use a unique ID in the relevant `tweaks/` catalog. Describe the change, its risk, compatibility, side effects, restart requirements, and available evidence. Keep published IDs readable by older history files. Update both active catalogs and verify application and reversal in a disposable VM. Profiles in `profiles/` reference catalog IDs and follow the [JSON schemas](schemas/).

## Translations

The active application catalogs are `locales/en-US.json` and `locales/es-AR.json`. Preserve keys and placeholders such as `{0}` and `{1}`. Translate setting and profile names and descriptions. Check related screens, prompts, and confirmation messages. Keep both README files equivalent and use the matching [English](https://ggonn-arg.github.io/gonix/guide/) or [Spanish](https://ggonn-arg.github.io/gonix/es/guia/) web guides.

## Local verification

Use the repository’s existing Pester and PSScriptAnalyzer checks for application changes. Run the catalog schema checker with PowerShell 7.4 or later. Exercise Windows changes and Pester tests that use the registry in a disposable VM. Document the Windows builds, PowerShell versions, and cases tested.

For website changes, run `node tools/test-gonix-i18n.cjs` and `node tools/build-chat-catalog.cjs --check`. The catalog check requires the stable commit recorded in the manifest. Use `node tools/preview-gonix.cjs` for a [loopback preview](http://127.0.0.1:4173/gonix/) with analytics disabled. Stop it with Ctrl+C.

## Verify a release candidate

The Gonix release workflow can validate a package when run manually or from a `release-check/**` branch. Review both ZIPs, checksums, inventories, and attestations in the workflow artifacts. Release publication uses version tags and requires the package checks to pass.

Use a disposable VM snapshot with Defender active to check the launcher. Confirm the command from an unelevated console asks for administrator rights. Repeat from an elevated Windows PowerShell session, confirm it opens the expected package, and close Gonix without applying settings.

## Español

Usá un issue para proponer cambios o informar fallos. Indicá el resultado esperado y qué probaste en Windows. Reportá vulnerabilidades por un canal privado según la [política de seguridad](SECURITY.md#español).

### Ajustes y perfiles

Usá un ID único en el catálogo correspondiente de `tweaks/`. Describí el cambio, su riesgo, compatibilidad, efectos secundarios, requisitos de reinicio y evidencia disponible. Conservá los ID publicados para que Gonix pueda leer historiales previos. Actualizá ambos catálogos activos y verificá la aplicación y la reversión en una VM descartable. Los perfiles de `profiles/` referencian ID del catálogo y siguen los [esquemas JSON](schemas/).

### Traducciones

Los catálogos activos de la aplicación son `locales/en-US.json` y `locales/es-AR.json`. Conservá las claves y los marcadores como `{0}` y `{1}`. Traducí los nombres y las descripciones de ajustes y perfiles. Revisá las pantallas, preguntas y avisos de confirmación relacionados. Mantené ambos README equivalentes y usá las guías web en [inglés](https://ggonn-arg.github.io/gonix/guide/) o [español](https://ggonn-arg.github.io/gonix/es/guia/) según corresponda.

### Verificación local

Usá las comprobaciones existentes de Pester y PSScriptAnalyzer para cambios de la aplicación. Ejecutá el verificador de esquemas del catálogo con PowerShell 7.4 o superior. Probá en una VM descartable los cambios de Windows y las pruebas de Pester que usan el registro. Documentá las compilaciones de Windows, las versiones de PowerShell y los casos verificados.

<a name="web"></a>

Para cambios web, ejecutá `node tools/test-gonix-i18n.cjs` y `node tools/build-chat-catalog.cjs --check`. La verificación del catálogo requiere el commit estable registrado en su manifiesto. Usá `node tools/preview-gonix.cjs` para una [vista previa local](http://127.0.0.1:4173/gonix/) con Analytics desactivado. Cerrala con Ctrl+C.

### Verificar una versión

El workflow de releases de Gonix puede validar un paquete con una ejecución manual o desde una rama `release-check/**`. Revisá ambos ZIP, las sumas, los inventarios y las certificaciones en los artefactos del workflow. La publicación en Releases usa tags de versión y exige que pasen las comprobaciones del paquete.

Usá un snapshot de una VM descartable con Defender activo para comprobar el lanzador. Confirmá que el comando desde una consola sin elevar solicite permisos de administrador. Repetí desde Windows PowerShell como administrador, confirmá que abra el paquete esperado y cerrá Gonix sin aplicar ajustes.
