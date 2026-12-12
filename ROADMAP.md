# Gonix roadmap

**English** · [Español](#español)

Version headings below group planned milestones. Use [GitHub Releases](https://github.com/ggonn-arg/gonix/releases) for a list of published changes. Milestones require application, undo, and recovery testing appropriate to the change.

## v1.0.4 · Verifiable distribution

This milestone introduced ZIP attestations and CycloneDX inventories, scoped publishing permissions, commit-pinned actions, and instructions for downloading and reporting vulnerabilities. The launcher requires an administrator PowerShell session, protects its temporary directory, and can verify build provenance. The release-check workflow can validate packages without publishing a release.

Still open in the historical milestone are clean Windows installation checks with Defender active, an audit of installation and JSON inputs, and branch and tag protection settings.

## v1.1.0 · Stability and recovery

Published work includes profile and import previews, instance locking, full history restoration, and recovery for registry, optional-feature, service startup, power plan, Core Parking, DNS, and Windows Update changes. The candidate test record covers PowerShell 5.1 and 7 and a local launcher check. Clean Windows installation tests, broader maintenance recovery, history migration, and work on compatibility and conflicts remain open.

Use the existing launcher smoke test in a disposable Windows VM for candidate validation. Provide the ZIP with `-PackagePath`, the expected tag with `-ExpectedReleaseTag v1.1.0`, and `-RequireDefender` when checking Defender coverage. It uses a simulated download and records the Windows build and Defender result.

## v1.2.0 · Architecture and testing

The roadmap records the extraction of diagnostics and portions of the Windows functionality from the core and CI checks for catalogs, profiles, and active translations. The ongoing work covers separating the interface from the engine, reviewing the remaining operations, consolidating error and log formats, and documenting public functions and parameters.

## v1.3.0 · Measurable performance

Diagnostics comparison and the measurement protocol are available. Remaining work includes auditing the value and trade-offs of individual tweaks, measuring CPU, RAM, boot time, frame rates, and 1% lows under controlled conditions, and adjusting recommendations by hardware and storage.

## v1.4.0 · User experience

The roadmap records setting search, history filters, custom profiles, and noninteractive import for eligible settings. Favorites, broader status reporting, contextual help, keyboard and small-terminal accessibility, and expanded web and language coverage remain roadmap work.

## v2.0.0 · Consolidation

The launcher supports selecting a published tag and verifying provenance. Planned work covers WinGet distribution and updates, internal APIs, possible extensions and code signing, preliminary languages, documentation and support, and GitHub Discussions. Scope and delivery depend on verification and maintainer review.

## Español

### Hoja de ruta de Gonix

Las versiones son hitos previstos. Cada hito requiere pruebas de aplicación, reversión y recuperación según los cambios que incluya.

### 1.0.4 · Seguridad y distribución verificable

- [x] Preparar la certificación de procedencia de los ZIP estándar y WinGet, manteniendo el SHA-256.
- [x] Fijar las acciones directas a commits y dar permiso de publicación solo al job que lo necesita.
- [x] Documentar la descarga verificable y los reportes de seguridad.
- [x] Retirar la activación de mecanismos de prueba por variable de entorno.
- [x] Requerir que PowerShell ya esté abierto como administrador, proteger la carpeta temporal, ofrecer verificación de procedencia antes de ejecutar y endurecer las rutas del historial.
- [ ] Probar el comando desde PowerShell como administrador y los permisos del historial en instalaciones limpias con Defender activo.
- [x] Probar localmente el flujo del lanzador con un ZIP válido, un SHA-256 incorrecto y una descarga interrumpida.
- [ ] Auditar instalación, elevación, entradas JSON e importaciones.
- [x] Generar y certificar un inventario CycloneDX por paquete.
- [x] Preparar una ejecución manual y una rama `release-check/**` para verificar los ZIP y sus inventarios en GitHub Actions sin crear un release.
- [x] Verificar en GitHub Actions el arranque con un perfil simulado, los ZIP y sus certificaciones e inventarios. El análisis puntual de Defender registró cero detecciones asociadas.
- [ ] Configurar la protección de `main` y de los tags de publicación.

### 1.1.0 · Estabilidad y recuperación

- [x] Vista previa de perfiles e importaciones, exclusión de instancias simultáneas y restauración del historial completo.
- [x] Comprobar que Windows registre el punto de restauración. Configurar pruebas y cobertura en PowerShell 5.1 y 7 para bloquear publicaciones fallidas.
- [ ] Ampliar la vista previa a operaciones de mantenimiento y acciones internas. Comprobar compatibilidad, conflictos, aplicación y reversión.
- [x] Recuperar ajustes interrumpidos del registro del catálogo y probar reintentos y conflictos con cambios externos.
- [x] Recuperar cambios interrumpidos en funciones opcionales de Windows, incluidos los estados pendientes de reinicio.
- [x] Recuperar cambios interrumpidos a inicio manual en los servicios del catálogo.
- [x] Recuperar el plan Máximo rendimiento aunque se interrumpa su creación o activación.
- [x] Recuperar y deshacer Core Parking en el plan original, conservando el plan activo elegido por el usuario.
- [x] Recuperar la aplicación de DNS de Cloudflare por adaptador y restaurar su modo IPv4 original.
- [x] Mostrar los servicios y las carpetas que cambiará la reparación de Windows Update. Recuperar los servicios después de una interrupción.
- [ ] Extender la recuperación a otras acciones internas y de mantenimiento. Probar migraciones del historial, Windows 10 y 11 en instalaciones limpias, y equipos de distintas configuraciones.

La candidata 1.1.0 pasó 123 pruebas en PowerShell 5.1 y 7 y la prueba local del lanzador con Microsoft Defender activo. Las pruebas en instalaciones limpias se omitieron para este ciclo y quedan pendientes.

Para validar el arranque del candidato en cada instalación limpia, ejecutar `Tests/Invoke-GonixLauncherSmoke.ps1` desde Windows PowerShell como administrador con `-PackagePath` apuntando al ZIP, `-ExpectedReleaseTag v1.1.0` y `-RequireDefender`. El script prueba el comando `irm` con una descarga simulada del ZIP candidato, comprueba el perfil recomendado y registra la compilación de Windows y el resultado de Defender.

### 1.2.0 · Arquitectura y pruebas

- [x] Extraer diagnóstico y hardware, inicio, red, servicios y funciones de energía de `lib/Core.ps1`.
- [ ] Completar la separación de la interfaz y el motor. Revisar registro, aplicaciones y las acciones que siguen en el núcleo.
- [ ] Consolidar constantes, gestión de errores y formato de logs. Revisar duplicaciones, nombres, variables compartidas, funciones extensas y código obsoleto.
- [x] Definir esquemas para tweaks y perfiles. Validar el catálogo, perfiles y traducciones activas en CI.
- [ ] Documentar funciones públicas, arquitectura y parámetros de ejecución.

### 1.3.0 · Rendimiento medible

- [ ] Auditar la utilidad de los ajustes, en especial TCP, Nagle, Network Throttling, SysMain, Core Parking y prioridades de CPU. Retirar los obsoletos o contraproducentes según evidencia.
- [ ] Registrar cambios exactos, riesgos, efectos secundarios, compatibilidad, referencias y beneficios esperados por ajuste.
- [x] Exportar diagnósticos y comparar lecturas de CPU y RAM. Documentar el protocolo de medición.
- [ ] Medir RAM y CPU en reposo, inicio, FPS promedio y 1% lows en condiciones controladas.
- [ ] Ajustar recomendaciones por hardware, SSD o HDD y tipo de equipo.

### 1.4.0 · Experiencia

- [x] Incorporar búsqueda de ajustes, filtros de historial y catálogo web generado con estadísticas.
- [x] Guardar perfiles personalizados con exclusiones y volver a abrirlos desde el menú.
- [ ] Incorporar favoritos.
- [x] Permitir la importación no interactiva de ajustes de riesgo bajo y medio desde una consola elevada.
- [ ] Mejorar resúmenes previos y posteriores, estado de ajustes, riesgo, reinicio pendiente y progreso.
- [ ] Mejorar navegación por teclado, compatibilidad con terminales pequeñas, errores, ayuda contextual y accesibilidad. Incorporar modos compacto, básico y avanzado.
- [ ] Mantener la identidad visual del sitio. Agregar capturas reales, última versión, verificación, problemas conocidos y documentación por perfil.
- [ ] Ampliar el soporte web, los idiomas, la comparación de versiones y la publicación de benchmarks. Revisar SEO, rendimiento y accesibilidad.

### 2.0.0 · Consolidación

- [x] Permitir elegir una versión publicada, incluida una beta o una versión anterior, y verificar su procedencia.
- [ ] Completar la distribución en WinGet y ofrecer actualizaciones verificables desde Gonix.
- [ ] Documentar la API interna y evaluar extensiones si hay demanda y Authenticode comercial si resulta viable.
- [x] Sincronizar las estadísticas del README. Agregar changelog, guía de contribución y traducción, código de conducta, plantillas y privacidad.
- [ ] Completar los idiomas preliminares y ampliar FAQ y limitaciones.
- [ ] Habilitar GitHub Discussions y documentar cómo agregar y validar ajustes.
