# Gonix changelog

**English** · [Español](#español)

## v1.1.0

- Recovers interrupted catalog registry changes using a pending record. Conflicts require confirmation before discarding the record. Recovered changes appear in history.
- Recovers interrupted changes to Windows optional features, including those waiting for a restart.
- Recovers interrupted changes to the catalog’s services set to Manual and retains their previous startup mode for undo.
- Recovers the Ultimate Performance plan when interrupted between creation and activation. Undo preserves a power plan selected later by the user.
- Corrects Windows identifiers for Core Parking and recovers changes for the original plan. Undo restores the recorded value while preserving the active plan.
- Recovers Cloudflare DNS changes per adapter. Undo restores each adapter’s original automatic or static IPv4 DNS mode.
- Previews the services and folders affected by Windows Update repair. On restart, Gonix recovers services left pending by an interruption.

## v1.0.4

- Adds verifiable ZIP provenance, CycloneDX inventories, scoped GitHub Actions permissions, and manual download instructions.
- Runs the installation command from an elevated Windows PowerShell session. The launcher uses a protected temporary directory and checks SHA-256. Provenance verification is optional.
- Adds profile and import previews, comparable diagnostics, and restoration of recorded changes.
- Adds console and web setting search, history filters, and catalog validation in CI.

See the [published release notes](https://github.com/ggonn-arg/gonix/releases).

## Español

### Cambios de Gonix

### 1.1.0

- Recuperación de ajustes del registro interrumpidos con un registro previo y confirmación para descartar conflictos. Los ajustes recuperados aparecen en el historial.
- Recuperación de cambios interrumpidos en funciones opcionales de Windows, incluidos los cambios pendientes de reinicio.
- Recuperación de cambios a inicio manual en los servicios del catálogo, conservando el modo previo para deshacerlos.
- Recuperación del plan Máximo rendimiento incluso si se interrumpe entre la creación y la activación. Deshacer conserva un plan elegido después por el usuario.
- Identificadores de Windows corregidos para Core Parking y recuperación por plan de energía. Deshacer restaura el valor original y conserva el plan activo.
- Recuperación de la aplicación de DNS de Cloudflare por adaptador. Al deshacer, Gonix restaura el modo IPv4 original, automático o fijo.
- Vista previa de la reparación de Windows Update con los servicios y carpetas que se van a modificar. Al reiniciar Gonix, se recuperan los servicios que quedaron pendientes.

### 1.0.4

- Procedencia verificable de los ZIP, inventarios CycloneDX, permisos acotados en GitHub Actions y descarga manual documentada.
- El comando de instalación se ejecuta desde PowerShell abierto como administrador. El lanzador usa una carpeta temporal protegida, verifica el SHA-256 del paquete y admite la verificación de procedencia.
- Simulación de perfiles e importaciones, diagnósticos comparables y restauración de los cambios registrados.
- Búsqueda de ajustes en consola y web, filtros del historial y validación de catálogos en CI.

Las notas de las versiones publicadas están en [GitHub Releases](https://github.com/ggonn-arg/gonix/releases).
