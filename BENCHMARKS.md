# Measuring a Gonix profile

**English** · [Español](#español)

Record the Gonix version, profile and exclusions, Windows build, drivers, CPU, GPU, memory, disk, and power plan. To measure one setting, change it separately and repeat the test.

1. Use a VM snapshot or a test machine you can restore. Save a baseline with `-Diagnostics` and list the apps and services running.
2. Sample idle CPU and memory for the same interval after each boot. Repeat and report the median and spread. For boot times, keep the method consistent and state whether Windows restarted or started from power off.
3. Use the same game benchmark or scene, resolution, quality, frame cap, and cache conditions. Use a frame-time tool and report average FPS and 1% lows, including how you calculated the percentile.
4. Apply the profile, restart if required, and repeat the measurements. Alternate the order of conditions where possible and verify that you can revert the settings.
5. Run `-Diagnostics -Baseline .\antes.json` if that is the name of your saved report. Share raw results, repetitions, and side effects. Gonix samples CPU and memory. Use the protocol’s separate measurements for FPS and boot time.

## Settings under review

| Setting | Documented behavior | What to measure |
| --- | --- | --- |
| Nagle | Winsock documents `TCP_NODELAY` for TCP sockets. Gonix writes interface settings and marks the option experimental. [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/winsock/ipproto-tcp-socket-options) | Latency and throughput for an app sending small TCP messages, with its socket options recorded. |
| Core Parking | Windows documents `CPMinCores` as the minimum percentage of unparked logical processors. A value of 100% disables parking. Gonix restricts the setting on laptops and some Ryzen X3D systems. [Microsoft Learn](https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-core-parking-cpmincores) | Frame time, power draw, and temperature under the same load. |
| SysMain | Gonix sets the service startup mode to Manual when the catalog condition is met. | Cold and warm start and app launch times, reported separately for HDDs and SSDs. |
| Network Throttling | Gonix sets `NetworkThrottlingIndex` in the multimedia configuration. Its effect on current builds needs measurement. | Throughput, latency, and CPU load under repeatable traffic on the tested build. |
| Processor priority | Gonix changes `Win32PrioritySeparation`. Windows documents thread priorities. [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/procthread/scheduling-priorities) | Foreground responsiveness and throughput of a background task running alongside it. |

Include the machine and workload with each result. Report figures after repeated, reproducible measurements.

## Español

### Cómo medir un perfil de Gonix

Registrá la versión de Gonix, el perfil y sus exclusiones, la compilación de Windows, drivers, CPU, GPU, RAM, disco y plan de energía. Conservá estos datos con los resultados. Para aislar el efecto de un ajuste, cambialo individualmente y repetí la prueba.

1. Prepará una VM con snapshot o un equipo cuyos cambios puedas revertir. Guardá el diagnóstico inicial con `-Diagnostics` y anotá qué aplicaciones y servicios están abiertos.
2. Medí CPU y memoria en reposo durante el mismo intervalo después de cada arranque. Tomá varias muestras y reportá mediana y dispersión. Para tiempos de arranque usá el mismo método y especificá si es reinicio o encendido desde apagado.
3. En juegos, repetí el mismo benchmark o recorrido, con resolución, calidad, límite de FPS y estado de caché equivalentes. Usá un medidor de tiempos por cuadro. Reportá FPS promedio y 1% lows, indicando cómo calculaste el percentil.
4. Aplicá el perfil, reiniciá cuando corresponda y repetí las mediciones. Alterná el orden de condiciones en las repeticiones cuando puedas y verificá la reversión al terminar.
5. Generá un diagnóstico comparativo con `-Diagnostics -Baseline .\antes.json` y adjuntá los resultados crudos, número de repeticiones y efectos secundarios. Las lecturas de Gonix son muestras de CPU y memoria. Para FPS y arranque se usan las mediciones del protocolo.

### Ajustes de rendimiento en revisión

| Ajuste | Comportamiento que se puede documentar | Medición necesaria |
| --- | --- | --- |
| Nagle | Winsock documenta `TCP_NODELAY` para sockets TCP. El ajuste de Gonix escribe valores por interfaz y se ofrece como experimental. [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/winsock/ipproto-tcp-socket-options) | Latencia y caudal de una aplicación TCP que envíe mensajes pequeños, con sus opciones de socket registradas. |
| Core Parking | Windows documenta que `CPMinCores` controla el mínimo de procesadores lógicos activos y que 100 % desactiva el estacionamiento. Gonix aplica restricciones para notebooks y determinados Ryzen X3D. [Microsoft Learn](https://learn.microsoft.com/en-us/windows-hardware/customize/power-settings/options-for-core-parking-cpmincores) | Tiempos por cuadro, consumo y temperatura bajo la misma carga. |
| SysMain | Gonix cambia el inicio del servicio a Manual cuando cumple la condición del catálogo. | Arranques y aperturas en frío y en caliente, con resultados separados para HDD y SSD. |
| Network Throttling | Gonix escribe `NetworkThrottlingIndex` en la configuración multimedia. Su efecto en las compilaciones actuales está pendiente de medición. | Caudal, latencia y carga de CPU durante tráfico reproducible en la compilación probada. |
| Prioridad del procesador | Gonix cambia `Win32PrioritySeparation`. Windows documenta el sistema de prioridades de hilos. [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/procthread/scheduling-priorities) | Respuesta del primer plano y rendimiento de una tarea de fondo ejecutada al mismo tiempo. |

Cada resultado debe identificar el equipo y la carga. Las cifras se agregan cuando haya mediciones repetidas y reproducibles.
