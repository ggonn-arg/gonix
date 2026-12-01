# Gonix

**Optimizador de Windows 11 para la consola.** Aplica ajustes de privacidad y rendimiento, instala programas con winget y limpia el sistema, desde un menú simple. Cada cambio se guarda en un historial para que puedas deshacerlo.

![Versión](https://img.shields.io/badge/versión-1.0.0-blue.svg)
![PowerShell](https://img.shields.io/badge/Windows%20PowerShell-5.1-blue.svg)
![Windows](https://img.shields.io/badge/Windows-11-0078D4.svg)
![Licencia](https://img.shields.io/badge/licencia-MIT-green.svg)

¿Te sirve Gonix? Podés apoyar su desarrollo de forma voluntaria en [Ko-fi](https://ko-fi.com/gonix) o [Ceneka](https://ceneka.net/gonnsttar). Gonix seguirá siendo gratis; los enlaces se abren solo si los elegís y no miden cuántas veces usás la app.

```text
   ██████╗  ██████╗ ███╗   ██╗██╗██╗  ██╗
  ██╔════╝ ██╔═══██╗████╗  ██║██║╚██╗██╔╝
  ██║  ███╗██║   ██║██╔██╗ ██║██║ ╚███╔╝
  ██║   ██║██║   ██║██║╚██╗██║██║ ██╔██╗
  ╚██████╔╝╚██████╔╝██║ ╚████║██║██╔╝ ██╗
   ╚═════╝  ╚═════╝ ╚═╝  ╚═══╝╚═╝╚═╝  ╚═╝
        [ Optimizador de Windows 11 ]
```

---

## Índice

- [Apoyar Gonix](#apoyar-gonix)
- [Instalación](#instalación)
- [Idiomas](#idiomas)
- [Qué podés hacer](#qué-podés-hacer)
- [Perfiles](#perfiles)
- [Cómo funciona "Deshacer"](#cómo-funciona-deshacer)
- [Seguridad y transparencia](#seguridad-y-transparencia)
- [Preguntas frecuentes](#preguntas-frecuentes)
- [Agregar tus propios tweaks](#agregar-tus-propios-tweaks)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Aviso legal](#aviso-legal)

---

## Apoyar Gonix

Si Gonix te resulta útil, podés [apoyarlo en Ko-fi](https://ko-fi.com/gonix) o [Ceneka](https://ceneka.net/gonnsttar). No hace falta pagar para usar ninguna función: el apoyo es voluntario y no agrega anuncios ni medición de uso.

También podés encontrar el botón **Sponsor** en GitHub.

---

## Instalación

**Requisitos:** Windows 11 (también corre en Windows 10, con algunos tweaks sin efecto), Windows PowerShell 5.1 y permisos de administrador.

### Opción 1: una línea (sin instalar nada)

Abrí **PowerShell** y pegá:

```powershell
irm https://ggonn-arg.github.io/gonix/win.txt | iex
```

La URL es pública y gratuita. Después de subir estos cambios a `main`, en GitHub abrí **Settings → Pages** y elegí **GitHub Actions** como fuente. Cuando termine el workflow **Publish Gonix PowerShell launcher**, el comando queda disponible. Si el primer intento falló antes de configurar Pages, podés volver a ejecutarlo desde **Actions → Publish Gonix PowerShell launcher → Run workflow**. Cada cambio posterior de `Lanzador.ps1` en `main` se publica automáticamente. El lanzador solicita elevación a administrador y descarga `gonix.zip` junto con `gonix.zip.sha256` del último Release; verifica el SHA-256 antes de extraerlo. Usa TLS 1.2 para las conexiones HTTPS.

Los Releases se generan al publicar un tag semántico `vMAJOR.MINOR.PATCH[-prerelease]` (por ejemplo, `v1.0.1`). El workflow ejecuta Pester y PSScriptAnalyzer, toma esa versión para el archivo `VERSION` del paquete y publica ambos archivos. El lanzador no usa el ZIP de `main` como alternativa: si no hay un Release con los dos archivos, se detiene y muestra el motivo.

El workflow también prepara un paquete portable y un manifiesto para WinGet en las versiones estables. Que aparezcan en el catálogo oficial requiere enviar y obtener la aprobación de una solicitud al repositorio de paquetes de WinGet; hasta entonces, la instalación de una línea sigue siendo la opción publicada.

Como alternativa mientras Pages se publica, podés obtener el lanzador directamente desde la API de GitHub:

```powershell
irm -Uri 'https://api.github.com/repos/ggonn-arg/gonix/contents/Lanzador.ps1?ref=main' -Headers @{Accept='application/vnd.github.raw+json';'User-Agent'='Gonix'} | iex
```

Descarga Gonix a una carpeta temporal, lo ejecuta y borra los archivos descargados al cerrar. El historial de cambios **no** se borra: se guarda en `%ProgramData%\Gonix`.

### Opción 2: descargar el ZIP

1. En GitHub: **Code → Download ZIP**, y extraé la carpeta.
2. Doble clic en `Gonix.bat`. Pide permisos de administrador solo.

### Opción 3: revisar el código antes de usarlo

Podés descargar el ZIP desde GitHub, revisar los scripts y después ejecutar `Gonix.bat` como administrador.

> Ejecutar un script de internet con permisos de administrador exige confianza. Podés leer todo el código antes de usarlo: es texto plano, sin binarios.

---

## Idiomas

Gonix ofrece español latinoamericano e inglés. Al iniciar, detecta el idioma de Windows: si no es español, usa inglés. También podés cambiar el idioma desde el menú principal con **L → Cambiar idioma**. La preferencia manual queda guardada en `%APPDATA%\Gonix\settings.json`.

---

## Qué podés hacer

| Menú | Para qué sirve |
|---|---|
| **Aplicar un perfil** | Aplica un conjunto de ajustes con un solo paso (Recomendado, Gaming, Gaming avanzado, Oficina, Notebook, Privacidad total). Antes de aplicar te muestra la lista. |
| **Elegir ajustes manualmente** | 46 ajustes en 4 categorías: Privacidad, Sistema, Rendimiento y Zona de peligro. Cada uno muestra si ya está aplicado y su nivel de riesgo. |
| **Ver recomendaciones para juegos** | Revisa Modo Juego, captura, HAGS, pantallas, memoria y fechas de drivers; en notebooks con varias GPU permite guardar una preferencia de alto rendimiento por juego. No mide FPS. |
| **Apps preinstaladas** | Desinstala 17 apps de Windows que quizás no uses (Skype, Noticias, Clipchamp, etc.). |
| **Administrar aplicaciones** | Instala 55 programas, lista las aplicaciones instaladas, busca y actualiza apps con WinGet, refresca sus fuentes y ofrece ayuda para recuperar App Installer. También administra reversiblemente Run del usuario/equipo, la carpeta Inicio del usuario y tareas ajenas a Windows que se activan al iniciar o iniciar sesión. |
| **Ver historial y deshacer cambios** | Revierte los cambios de cualquier operación anterior. |
| **Detectar ajustes revertidos** | Compara el historial con el estado actual y ofrece reaplicar solo los ajustes seleccionados, después de confirmarlos. |
| **Configurar actualizaciones de Windows** | Pausa las actualizaciones por 7, 14 o 35 días, o las reanuda. |
| **Limpiar y reparar Windows** | Temporales y papelera, SFC, DISM, reparación de red y de Windows Update; también permite administrar algunas funciones opcionales de Windows cuando el equipo las admite. |
| **Crear un punto de restauración** | Crea un punto de restauración de Windows antes de cambiar nada. |

### Cómo se usan los menús

- Escribí el **número** del tweak para activarlo o desactivarlo. Si aparece `[ON]` y Gonix guardó el valor previo, elegirlo otra vez lo restaura. Podés elegir varios: `1,3,5-7`.
- `d 3` muestra el **detalle** del tweak 3: qué clave cambia, su valor actual y el nuevo.
- `A` aplica todos los pendientes de **riesgo bajo** de la categoría.
- Marcas en la lista: `[ON]` ya aplicado, `[  ]` pendiente, `[??]` no se puede detectar (si Gonix lo aplicó, el historial permite reconocerlo).
- Colores: blanco = riesgo bajo, amarillo = medio, rojo = alto.

### Niveles de riesgo

| Nivel | Significado |
|---|---|
| **Bajo** | Cambia una preferencia o política. No afecta la estabilidad. |
| **Medio** | Puede desactivar una función que quizás uses (por ejemplo, la ubicación) o depende de tu hardware. |
| **Alto** | Puede causar calor, consumo o inestabilidad. Pide escribir `ACEPTO`; aparece en la **Zona de peligro** y en perfiles con ajustes avanzados. |

---

## Perfiles

| Perfil | Pensado para | Qué hace |
|---|---|---|
| **Recomendado** | Cualquier PC | Menos anuncios y rastreo, extensiones de archivo visibles. Solo riesgo bajo. |
| **Gaming** | Jugar | Incluye la base Recomendado y ajustes de juego de riesgo bajo o medio. |
| **Gaming avanzado** | Usuarios con experiencia | Agrega cambios de energía y Core Parking de riesgo alto; requiere confirmación explícita y ofrece un punto de restauración. Se omiten los ajustes de energía y Core Parking en notebooks y Ryzen X3D de dos CCD. |
| **Oficina** | Trabajar | Incluye la base Recomendado y suma ajustes de historial de actividad y procesos de inicio. |
| **Notebook** | Portátiles | Incluye la base Recomendado y limita algunas apps en segundo plano sin desactivar hibernación ni forzar planes de alto consumo. |
| **Privacidad total** | Máxima privacidad | Todos los tweaks de privacidad, incluidos ubicación y muestras de Defender. Algunas funciones online dejan de funcionar. |

El perfil Gaming no promete una cantidad fija de FPS: el resultado depende del hardware, los controladores, las temperaturas y cada juego. El perfil avanzado incluye opciones de efecto variable y alto consumo/calor; Gonix pide escribir `ACEPTO` y ofrece crear un punto de restauración antes de aplicarlas. La Game Bar sigue disponible, aunque se desactiva la grabación en segundo plano.

El **Asistente Gaming** evita repetir la información del encabezado y se centra en recomendaciones concretas. Revisa si la pantalla está usando una frecuencia inferior a la que reporta como compatible, detecta la cantidad de módulos de RAM y las fechas de drivers GPU cuando Windows las informa. Una fecha vieja es solo una invitación a verificarla con el fabricante: no se descargan ni instalan drivers. La detección no puede confirmar XMP/EXPO ni el modo de canales; verificá eso en UEFI y en la documentación del equipo. En notebooks con varias GPU, **G** permite seleccionar el ejecutable de un juego para guardar la preferencia de alto rendimiento de Windows; la selección se puede deshacer desde el historial y no garantiza que todos los drivers la respeten. Presioná **C** para copiar un diagnóstico básico; no incluye números de serie. Gonix no mide FPS; compará la misma escena antes y después y anotá FPS promedio y 1% lows.

### Exportar e importar una configuración

Desde PowerShell, ejecutá Gonix con `-ExportConfig` o `-ImportConfig`:

```powershell
.\Gonix.ps1 -ExportConfig .\gonix-config.json
.\Gonix.ps1 -ImportConfig .\gonix-config.json
```

La exportación no sobrescribe un archivo existente. La importación valida el esquema y los IDs contra el catálogo, muestra lo que va a aplicar y pide confirmación; agrega los ajustes incluidos, pero no desactiva los que ya estén activos y no figuren en el archivo. Los ajustes de riesgo alto conservan sus confirmaciones habituales.

Para comprobar un ajuste, usá el benchmark del juego con la misma escena y configuración antes y después de cambiar un solo tweak. Gonix no mide ni calcula FPS automáticamente.

Los tweaks que ya están aplicados se omiten solos.

---

## Cómo funciona "Deshacer"

- Antes de cada cambio, Gonix guarda el valor anterior en `%ProgramData%\Gonix\historial.json`.
- Al volver a seleccionar un tweak activo desde el menú individual, Gonix revierte solo ese tweak y restaura el valor anterior; los demás cambios del mismo lote quedan aplicados.
- Si un tweak ya estaba activo antes de usar Gonix y no hay historial, Gonix ofrece restablecer el valor predeterminado documentado de Windows. Esto no recupera personalizaciones previas y no se puede deshacer desde el historial; para estados que no puede detectar, pregunta si querés aplicarlo o restablecerlo.
- Los cambios de una misma operación forman un **lote**. Desde **Historial y deshacer** elegís un lote y se revierte completo.
- Si algo no se puede revertir, Gonix te lo dice y lo deja en el historial para reintentar.
- El historial **nunca se ejecuta como código**: el deshacer solo usa acciones internas de Gonix.
- Para operaciones grandes, Gonix te ofrece crear un **punto de restauración** antes de aplicar.

**Lo que no se puede deshacer desde Gonix:** la limpieza de temporales, la desinstalación de apps preinstaladas (se reinstalan desde Microsoft Store), las reparaciones (SFC, DISM, red) y las apps instaladas con winget.

---

## Seguridad y transparencia

- **Todo es visible.** Los tweaks están en archivos JSON legibles dentro de `tweaks\`. No hay binarios ni código ofuscado.
- **Firma de código:** Gonix todavía no está firmado. Se está preparando una solicitud al programa gratuito de SignPath Foundation para proyectos de código abierto; requiere aprobación y, si se concede, el certificado identificará a la fundación como editor.
- **No ejecuta comandos de internet** aparte de descargar el propio Gonix y usar winget cuando se lo pedís.
- **Registro de actividad:** cada operación queda en `%ProgramData%\Gonix\gonix.log`.
- **Qué cambia y qué no:** modifica claves del registro, servicios y planes de energía documentados. No instala drivers, no desactiva Windows Defender ni el firewall, y no toca BitLocker.
- **Sin garantías de resultados:** algunos tweaks tienen un efecto pequeño o dependen de tu hardware. Cada descripción lo aclara.

### Limitaciones conocidas

- Los cambios en `HKCU` se aplican al usuario que ejecuta Gonix. Si elevás con una cuenta de administrador distinta a la tuya, se aplican a *esa* cuenta.
- Desactivar entradas de `HKLM\Run` afecta a todos los usuarios del equipo. El gestor solo ofrece tareas programadas con disparadores de inicio o inicio de sesión y excluye `\Microsoft\Windows`; cada operación se confirma y se guarda para deshacer.
- Algunos ajustes requieren reiniciar o cerrar sesión. Gonix te avisa al terminar.
- Windows puede revertir algunas políticas con actualizaciones grandes. Si pasa, volvé a aplicarlas.
- En PCs administradas por una organización, las políticas de grupo pueden pisar estos cambios.
- En Windows PowerShell clásico, una fuente de consola limitada puede mostrar algunos caracteres de forma incorrecta; Windows Terminal suele ofrecer mejor compatibilidad con UTF-8.

---

## Preguntas frecuentes

**¿Es seguro?**
Los tweaks de riesgo bajo son preferencias y políticas estándar de Windows y se pueden deshacer. Aun así, creá un punto de restauración antes de aplicar muchos cambios: Gonix te lo ofrece.

**¿Por qué no apaga Windows Update del todo?**
Porque deja el equipo sin parches de seguridad. La pausa tiene fecha de vencimiento, igual que la de Configuración.

**¿Por qué no incluye "Eliminar Edge" ni "Desactivar BitLocker"?**
Eliminar Edge puede romper componentes de Windows y apps que usan WebView2, y desactivar BitLocker descifra el disco: son decisiones que conviene tomar a mano. Gonix sí desactiva la ejecución de Edge en segundo plano.

**¿Funciona en Windows 10?**
Corre, pero algunos tweaks son específicos de Windows 11 y no tendrán efecto.

**¿Un tweak muestra `[??]`?**
Es una acción cuyo estado no se puede leer directamente (por ejemplo, planes de energía). Igual se puede aplicar y deshacer.

**Después de aplicar un tweak no veo el cambio.**
Probá cerrar sesión y volver a entrar, o reiniciar. El detalle (`d N`) indica cuáles lo necesitan.

---

## Agregar tus propios tweaks

Todo el menú se genera desde los JSON, así que agregar un tweak es agregar un bloque. Ejemplo en `tweaks\sistema.json`:

```json
{
  "id": "mi-tweak",
  "nombre": "Nombre corto y claro",
  "descripcion": "Qué hace y qué efecto tiene.",
  "categoria": "sistema",
  "riesgo": "bajo",
  "requiere": "sesion",
  "tipo": "registro",
  "cambios": [
    {
      "ruta": "HKCU:\\Software\\Ejemplo",
      "nombre": "MiValor",
      "valor": 1,
      "tipoValor": "DWord"
    }
  ]
}
```

- `categoria`: `privacidad`, `sistema`, `rendimiento` o `avanzado`. Debe coincidir con el archivo.
- `riesgo`: `bajo`, `medio` o `alto`.
- `requiere`: `reinicio`, `sesion` o `null`.
- Para **borrar** un valor, usá `"eliminar": true` en lugar de `valor`.
- Si un cambio borrado debe poder restablecerse sin historial, definí también `restablecer` con su `valor` y `tipoValor`; opcionalmente, `validarExiste` puede exigir que exista un archivo antes de escribirlo.
- Para acciones más complejas (servicios, planes de energía, DNS), usá `"tipo": "accion"` y agregá un manejador con `Apply`, `Undo` y, opcionalmente, `Test` en `lib\Core.ps1`.
- Para sumarlo a un perfil, agregá su `id` en `profiles\<perfil>.json`.
- Para que el tweak aparezca traducido, agregá su nombre y descripción por `id` en `locales\es-AR.json` y `locales\en-US.json`.

Al iniciar, Gonix avisa si un perfil menciona un tweak que no existe.

---

## Estructura del proyecto

```text
Gonix/
├── Gonix.ps1            Punto de entrada
├── Gonix.bat            Doble clic para abrir
├── Lanzador.ps1         Descarga y ejecuta (modo "una línea")
├── lib/
│   ├── Helpers.ps1      Mensajes, registro, servicios
│   ├── Backup.ps1       Historial, deshacer, punto de restauración
│   ├── Core.ps1         Motor de tweaks y acciones internas
│   ├── Mantenimiento.ps1  Limpieza, reparación, Windows Update, apps
│   └── UI.ps1           Menús
├── locales/             Catálogos; actualmente solo español e inglés están habilitados
├── tweaks/              Tweaks (JSON), apps de winget y apps preinstaladas
└── profiles/            Perfiles (JSON)
```

---

## Aviso legal

Gonix modifica el registro y la configuración de Windows. Se entrega **tal cual, sin garantías** (licencia MIT). Usalo bajo tu responsabilidad y creá un punto de restauración antes de aplicar cambios importantes.

## Autor

Creado por **Gonzalo** ([@ggonn-arg](https://github.com/ggonn-arg)). Las sugerencias y los *issues* son bienvenidos.

Licencia [MIT](LICENSE).
