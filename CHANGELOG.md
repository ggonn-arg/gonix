# Cambios de Gonix

## 1.1.0

- Recuperación de ajustes del registro interrumpidos con un registro previo y confirmación para descartar conflictos. Los ajustes recuperados aparecen en el historial.
- Recuperación de cambios interrumpidos en funciones opcionales de Windows, incluidos los cambios pendientes de reinicio.
- Recuperación de cambios a inicio manual en los servicios del catálogo, conservando el modo previo para deshacerlos.
- Recuperación del plan Máximo rendimiento incluso si se interrumpe entre la creación y la activación. Deshacer conserva un plan elegido después por el usuario.
- Identificadores de Windows corregidos para Core Parking y recuperación por plan de energía. Deshacer restaura el valor original y conserva el plan activo.
- Recuperación de la aplicación de DNS de Cloudflare por adaptador. Al deshacer, Gonix restaura el modo IPv4 original, automático o fijo.
- Vista previa de la reparación de Windows Update con los servicios y carpetas que se van a modificar. Al reiniciar Gonix, se recuperan los servicios que quedaron pendientes.

## 1.0.4

- Procedencia verificable de los ZIP, inventarios CycloneDX, permisos acotados en GitHub Actions y descarga manual documentada.
- El comando de instalación se ejecuta desde PowerShell abierto como administrador. El lanzador usa una carpeta temporal protegida, verifica el SHA-256 del paquete y admite la verificación de procedencia.
- Simulación de perfiles e importaciones, diagnósticos comparables y restauración de los cambios registrados.
- Búsqueda de ajustes en consola y web, filtros del historial y validación de catálogos en CI.

Las notas de las versiones publicadas están en [GitHub Releases](https://github.com/ggonn-arg/gonix/releases).
