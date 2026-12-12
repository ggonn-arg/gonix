# Gonix

[English](README.md) · **Español**

Gonix es un optimizador y debloater gratuito y de código abierto para Windows 11, desarrollado con Windows PowerShell. Permite ajustar la privacidad y otras opciones de Windows, quitar algunas apps preinstaladas, administrar paquetes con WinGet y revisar o deshacer los cambios compatibles.

![Windows PowerShell 5.1](https://img.shields.io/badge/Windows%20PowerShell-5.1-blue.svg)
![Windows 11](https://img.shields.io/badge/Windows-11-0078D4.svg)
![Licencia MIT](https://img.shields.io/badge/licencia-MIT-green.svg)

[Sitio oficial](https://ggonn-arg.github.io/gonix/es/) · [Guía de uso](https://ggonn-arg.github.io/gonix/es/guia/) · [Privacidad](https://ggonn-arg.github.io/gonix/es/privacidad/) · [Versión v1.1.0](https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0)

Esta guía cubre la [versión publicada v1.1.0](https://github.com/ggonn-arg/gonix/tree/v1.1.0).

## Índice

[Requisitos](#requisitos) · [Instalación](#instalación) · [Funciones](#qué-podés-hacer) · [Perfiles](#perfiles) · [Simulación y diagnóstico](#simulación-diagnóstico-y-recuperación) · [Reversión](#cómo-funciona-deshacer) · [Soporte](#seguridad-y-transparencia)

## Capturas de Gonix v1.1.0

![Menú principal de Gonix v1.1.0 con opciones de ajustes, aplicaciones y mantenimiento](docs/capturas/menu.webp)

[Abrí la galería de capturas](https://ggonn-arg.github.io/gonix/es/#capturas). Las imágenes corresponden a la aplicación publicada y pueden contener texto en ambos idiomas.

<a name="limitaciones-conocidas"></a>

## Requisitos

- Gonix está pensado para Windows 11. En Windows 10, algunos ajustes no están disponibles o no tienen efecto. Revisá los requisitos que muestra cada ajuste.
- Usá Windows PowerShell 5.1. Aplicar cambios, importar configuraciones y restaurar el historial requiere permisos de administrador. Las vistas previas de perfiles e importaciones y el diagnóstico se pueden ejecutar sin elevar permisos.
- Instalar o actualizar aplicaciones requiere WinGet. Las políticas de una organización pueden prevalecer sobre los ajustes locales. Los ajustes por usuario se aplican a la cuenta que ejecuta Gonix, incluso si se usa otra cuenta para elevar permisos.

## Instalación

### Opción 1 · Descargar y verificar la versión publicada

1. Descargá `gonix.zip` y `gonix.zip.sha256` del mismo [release v1.1.0](https://github.com/ggonn-arg/gonix/releases/tag/v1.1.0).
2. Compará el SHA-256 del ZIP que descargaste con el valor del archivo de suma correspondiente. Si difieren, descartá el ZIP y volvé a descargarlo desde el release.

   ```powershell
   Get-FileHash -LiteralPath .\gonix.zip -Algorithm SHA256
   ```

3. Para verificar la procedencia de la compilación, iniciá sesión con GitHub CLI y comprobá la certificación del mismo archivo y tag. Para otro release, usá su tag exacto. Para el ZIP portable de WinGet, usá su nombre en el comando de certificación y compará el SHA-256 con el valor que GitHub muestra para ese archivo.

   ```powershell
   gh auth login
   gh attestation verify .\gonix.zip --repo ggonn-arg/gonix --signer-workflow ggonn-arg/gonix/.github/workflows/release.yml --source-ref refs/tags/v1.1.0
   ```

4. Extraé el ZIP verificado, abrí `Gonix.bat` y aceptá el aviso de administrador de Windows.

### Opción 2 · Desde PowerShell

[Revisá el lanzador publicado](https://ggonn-arg.github.io/gonix/win.txt) antes de ejecutarlo con permisos de administrador. El comando descarga y ejecuta ese script. El lanzador descarga el último ZIP estable, verifica su SHA-256 y abre Gonix.

```powershell
irm https://ggonn-arg.github.io/gonix/win.txt | iex
```

Para elegir v1.1.0 y verificar la procedencia antes de abrirlo, guardá el script revisado como `Lanzador.ps1` y ejecutá lo siguiente desde Windows PowerShell como administrador. Para verificar la procedencia, el lanzador espera encontrar GitHub CLI en `Program Files\GitHub CLI`.

```powershell
.\Lanzador.ps1 -ReleaseTag v1.1.0 -VerifyProvenance
```

### Opción 3 · WinGet

Consultá la versión en la fuente de WinGet antes de instalar o actualizar. Puede diferir de la de GitHub Releases. Instalá o actualizá solo si la fuente ofrece el paquete y la versión que buscás.

```powershell
winget show --id Gonix.Gonix --exact --source winget
winget install --id Gonix.Gonix --exact --source winget
winget upgrade --id Gonix.Gonix --exact --source winget
```

<a name="opción-3--descargar-el-código-fuente"></a>

### Opción 4 · Descargar el código fuente

Descargá el ZIP desde el [tag v1.1.0](https://github.com/ggonn-arg/gonix/tree/v1.1.0), extraelo, revisá el código y abrí `Gonix.bat`. Usá el tag para obtener el código de la versión publicada.

<a name="cómo-se-usan-los-menús"></a>

## Qué podés hacer

| Función | Qué ofrece v1.1.0 |
| --- | --- |
| Ajustes de Windows | 45 ajustes de privacidad, sistema, rendimiento y opciones avanzadas. En el menú de ajustes individuales, usá `B` para buscar por nombre, descripción o ID y `d 3` para ver el detalle del ajuste 3. Revisá el riesgo y si requiere reiniciar o cerrar sesión. |
| Administrar aplicaciones | Catálogo de 55 entradas. WinGet permite buscar, instalar y actualizar paquetes. Las entradas corresponden al release y su disponibilidad puede cambiar. Consultá el ID exacto con `winget show --id <ID> --exact --source winget`, reemplazando `<ID>` por el ID del catálogo. |
| Apps preinstaladas | Revisá las apps de Windows que figuran instaladas y confirmá qué querés quitar. Para recuperar una app, consultá Microsoft Store o la ayuda de Microsoft para tu versión de Windows. |
| Inicio | Revisá entradas de inicio del registro, la carpeta Inicio del usuario y las tareas programadas admitidas. Revisá el alcance antes de cambiar una entrada que afecta a todo el equipo. |
| Mantenimiento | Limpiá temporales y la papelera, ejecutá SFC o DISM, repará opciones de red o de Windows Update, pausá o reanudá las actualizaciones o administrá funciones opcionales compatibles. Cada acción tiene sus propias opciones de recuperación. |
| Juegos | Revisá ajustes de Windows, datos del hardware y fechas de controladores informadas por Windows. Gonix incluye una preferencia de GPU por juego en equipos compatibles. Para medir el rendimiento, usá la misma carga antes y después de un cambio. |

### Idiomas

La versión publicada ofrece español latinoamericano e inglés. Usá `L` en el menú principal para cambiar el idioma. Gonix guarda tu elección en `%APPDATA%\Gonix\settings.json`.

<a name="niveles-de-riesgo"></a>

## Perfiles

| Perfil | Qué revisar |
| --- | --- |
| Recomendado | Ajustes de privacidad y uso cotidiano de riesgo bajo. |
| Gaming | Ajustes para juegos además de los del perfil Recomendado. |
| Gaming avanzado | Cambios de energía y Core Parking de riesgo alto, con confirmación y restricciones de hardware. |
| Oficina | Historial de actividad y comportamiento en segundo plano o al iniciar. |
| Notebook | Ajustes de apps en segundo plano, conservando la hibernación y evitando forzar un plan de alto consumo. |
| Privacidad total | Cambios de privacidad más amplios, incluidos ajustes que pueden afectar la ubicación y otras funciones de Windows. |

Empezá por la vista previa de Recomendado. Algunos ajustes dependen del hardware o de funciones de Windows. Los cambios de energía de riesgo alto pueden aumentar el consumo y la temperatura. Gonix ofrece crear un punto de restauración de Windows antes de cambios grandes. El punto de restauración y el historial de Gonix son mecanismos separados.

<a name="exportar-e-importar-una-configuración"></a>

## Simulación, diagnóstico y recuperación

Ejecutá estos ejemplos desde la carpeta extraída de Gonix. `-DryRun` muestra una vista previa de un perfil o una importación. `-Diagnostics` genera un informe local. `-Baseline` compara las lecturas admitidas con un informe anterior, incluidas muestras de CPU y memoria. Revisá los informes antes de compartirlos.

```powershell
.\Gonix.ps1 -DryRun -Profile recomendado
.\Gonix.ps1 -Diagnostics > before.json
.\Gonix.ps1 -Diagnostics -Baseline .\before.json
```

La exportación crea un archivo de configuración y respeta los archivos existentes. Revisá la vista previa antes de importar. La importación aplica los ajustes que figuran en el archivo y pide confirmación. Los ajustes activos que quedan fuera del archivo siguen aplicados.

```powershell
.\Gonix.ps1 -ExportConfig .\gonix-config.json
.\Gonix.ps1 -DryRun -ImportConfig .\gonix-config.json
.\Gonix.ps1 -ImportConfig .\gonix-config.json
```

## Cómo funciona "Deshacer"

- Abrí **Historial y deshacer** para revertir un lote registrado. En el menú de ajustes individuales, volver a seleccionar un ajuste activo puede restaurar el valor guardado. Si Gonix ofrece el valor predeterminado de Windows porque no tiene un valor guardado, el restablecimiento puede reemplazar una personalización anterior.
- `.\Gonix.ps1 -RestoreAll` pide confirmación e intenta revertir los cambios guardados en orden inverso. Si un cambio falla, Gonix conserva las entradas que todavía requieren atención.
- Las apps preinstaladas eliminadas, los paquetes instalados con WinGet, los archivos borrados y las reparaciones tienen vías de recuperación separadas. Usá Windows, WinGet o la fuente original de la app según corresponda.
- Antes de desinstalar, revisá y deshacé los cambios que quieras revertir. Si usaste el ZIP, quitá la carpeta extraída. Si instalaste con WinGet, usá `winget uninstall --id Gonix.Gonix --exact`. Gonix conserva el historial por separado en `%ProgramData%\Gonix`.

## Preguntas frecuentes

- **Un ajuste todavía no se aplica.** Abrí su detalle con `d N`, reemplazando `N` por el número del ajuste. Cerrá sesión o reiniciá si el ajuste lo requiere.
- **Un ajuste muestra `[??]`.** Gonix no pudo determinar su estado actual. Revisá el ajuste y el historial registrado antes de aplicarlo o restablecerlo.
- **WinGet no encuentra un paquete.** Revisá App Installer y consultá el ID exacto en la fuente correspondiente antes de intentar instalarlo.
- **Una política vuelve a cambiar.** Revisá si hubo una actualización de Windows o si la organización administra esa política antes de volver a aplicar el ajuste.

## Estructura del proyecto

`Gonix.ps1` es el script principal, `Gonix.bat` abre la aplicación de consola y `Lanzador.ps1` descarga las versiones publicadas. Los módulos están en [`lib/`](lib/), los ajustes y perfiles en [`tweaks/`](tweaks/) y [`profiles/`](profiles/), y las traducciones en [`locales/`](locales/).

<a name="aviso-legal"></a>
<a name="autor"></a>

## Seguridad y transparencia

La aplicación guarda el registro de operaciones y el historial de reversión de forma local. El lanzador se conecta a GitHub. WinGet y Windows Update usan sus propios servicios. El sitio público administra sus estadísticas por separado. Consultá la [privacidad de la aplicación](PRIVACY.md#español) y la [privacidad del sitio](https://ggonn-arg.github.io/gonix/es/privacidad/).

- [Seguridad y reporte privado de vulnerabilidades](SECURITY.md#español) · [Verificación de la descarga](#opción-1--descargar-y-verificar-la-versión-publicada)
- [Contribuir](CONTRIBUTING.md#español) · [Reportar un error o proponer una mejora](https://github.com/ggonn-arg/gonix/issues/new/choose) · [Código de conducta](CODE_OF_CONDUCT.md#español)
- [Notas de versiones](CHANGELOG.md#español) · [Hoja de ruta](ROADMAP.md#español) · [Protocolo de medición](BENCHMARKS.md#español)
- [Código y catálogos de la versión publicada](https://github.com/ggonn-arg/gonix/tree/v1.1.0) · [Licencia MIT](LICENSE)

Gonix es mantenido por [ggonn-arg](https://github.com/ggonn-arg).

## Apoyar Gonix

Si Gonix te resulta útil, podés apoyar su desarrollo en [Ko-fi](https://ko-fi.com/gonix) o [Ceneka](https://ceneka.net/gonnsttar). Los aportes son voluntarios y todas las funciones están disponibles gratuitamente.
