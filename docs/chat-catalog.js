// Generado por tools/build-chat-catalog.cjs a partir de tweaks/ y profiles/.
window.gonixChatCatalog = {
  "tweaks": [
    {
      "id": "disable-telemetry",
      "nombre": "Reducir la telemetría",
      "descripcion": "Solicita el nivel Requerido de datos de diagnóstico; no apaga la telemetría por completo. El nivel apagado solo está disponible en Enterprise, Education y Server, y esto no controla los datos de otras aplicaciones.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-start-suggestions",
      "nombre": "Quitar sugerencias y anuncios del Inicio",
      "descripcion": "Oculta las apps sugeridas y los consejos en el menú Inicio y en Configuración.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-consumer-features",
      "nombre": "Bloquear instalación automática de apps sugeridas",
      "descripcion": "Evita que Windows instale apps promocionadas (juegos, redes sociales) en segundo plano.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-widgets",
      "nombre": "Desactivar Widgets",
      "descripcion": "Oculta el panel de noticias y clima de la barra de tareas y evita que corra en segundo plano.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-windows-search-bing",
      "nombre": "Quitar Bing de la búsqueda",
      "descripcion": "La búsqueda del Inicio muestra solo resultados locales, sin sugerencias web.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-copilot",
      "nombre": "Desactivar Copilot",
      "descripcion": "Aplica la política que oculta y desactiva Windows Copilot.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-windows-recall",
      "nombre": "Desactivar Recall (análisis de IA)",
      "descripcion": "Evita que Windows guarde capturas periódicas de pantalla. Solo aplica a equipos Copilot+.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-advertising-id",
      "nombre": "Desactivar ID de publicidad",
      "descripcion": "Las apps no pueden usar tu identificador para mostrarte anuncios personalizados.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-tailored-experiences",
      "nombre": "Desactivar experiencias personalizadas",
      "descripcion": "Windows no usa tus datos de diagnóstico para darte consejos y anuncios a medida.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-online-speech-privacy",
      "nombre": "Desactivar reconocimiento de voz en línea",
      "descripcion": "La voz se procesa en el equipo y no se envía a Microsoft. Los comandos de voz en la nube dejan de funcionar.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-feedback",
      "nombre": "Desactivar solicitudes de comentarios",
      "descripcion": "Windows deja de pedirte opiniones y encuestas.",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-activity-history",
      "nombre": "Desactivar historial de actividad",
      "descripcion": "Evita que Windows registre y sincronice las apps y archivos que abrís (Cronología).",
      "categoria": "privacidad",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-location-tracking",
      "nombre": "Bloquear acceso a la ubicación",
      "descripcion": "Aplica la política de Windows para impedir que las apps usen la ubicación. Puede desactivar el clima automático, los mapas, 'Buscar mi dispositivo' y la zona horaria automática.",
      "categoria": "privacidad",
      "riesgo": "medio",
      "requiere": null
    },
    {
      "id": "disable-defender-samples",
      "nombre": "No enviar muestras de Defender a Microsoft",
      "descripcion": "Defender no sube archivos sospechosos para análisis. La protección en tiempo real sigue activa.",
      "categoria": "privacidad",
      "riesgo": "medio",
      "requiere": null
    },
    {
      "id": "disable-hibernation",
      "nombre": "Desactivar hibernación",
      "descripcion": "Libera varios GB (hiberfil.sys) y desactiva también el Inicio rápido. No recomendado en notebooks si usás hibernar.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-gamedvr",
      "nombre": "Desactivar grabación en segundo plano (GameDVR)",
      "descripcion": "Evita la captura de juego en segundo plano, que puede bajar los FPS.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-background-apps",
      "nombre": "Desactivar apps en segundo plano",
      "descripcion": "Las apps de la Tienda no corren cuando no las usás. Algunas pueden dejar de avisarte de novedades (Correo, Calendario).",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-animations",
      "nombre": "Desactivar animaciones de ventanas",
      "descripcion": "Minimizar y maximizar sin animación. Se nota más en equipos lentos.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "set-visual-effects-performance",
      "nombre": "Efectos visuales: mejor rendimiento",
      "descripcion": "Prioriza velocidad sobre estética (sin transparencias ni sombras). Cambia bastante el aspecto de Windows.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-onedrive-startup",
      "nombre": "Quitar OneDrive del inicio",
      "descripcion": "OneDrive deja de arrancar con Windows (no se desinstala). Podés abrirlo a mano cuando lo necesites.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-startup-delay",
      "nombre": "Eliminar retraso de arranque de apps",
      "descripcion": "Las apps de inicio arrancan sin la espera artificial de unos segundos.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "set-dns-cloudflare",
      "nombre": "DNS de Cloudflare (1.1.1.1)",
      "descripcion": "Cambia el DNS IPv4 de tus adaptadores físicos activos a Cloudflare. No garantiza menor ping y puede interferir con DNS corporativo o VPN. Se guarda el DNS anterior para revertirlo.",
      "categoria": "sistema",
      "riesgo": "medio",
      "requiere": null
    },
    {
      "id": "enable-end-task",
      "nombre": "'Finalizar tarea' en el clic derecho de la barra",
      "descripcion": "Permite cerrar apps colgadas con clic derecho sobre su icono de la barra de tareas.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "show-file-extensions",
      "nombre": "Mostrar extensiones de archivo",
      "descripcion": "Muestra el .exe, .pdf, .txt al final de los nombres. Ayuda a detectar archivos falsos.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-mouse-acceleration",
      "nombre": "Desactivar aceleración del mouse",
      "descripcion": "Movimiento 1:1 del puntero, ideal para juegos de puntería. Hay que cerrar sesión para notarlo.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-sticky-keys",
      "nombre": "Desactivar atajos de accesibilidad del teclado",
      "descripcion": "Evita los carteles de Teclas especiales, Filtro y Alternancia al apretar Shift o mantener teclas.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": "sesion"
    },
    {
      "id": "disable-diagtrack",
      "nombre": "Desactivar servicio de telemetría (DiagTrack)",
      "descripcion": "Detiene el servicio 'Experiencias del usuario conectado y telemetría'. Windows puede reactivarlo con grandes actualizaciones.",
      "categoria": "sistema",
      "riesgo": "medio",
      "requiere": null
    },
    {
      "id": "disable-maps-broker",
      "nombre": "Servicio de mapas descargados en manual",
      "descripcion": "El servicio de mapas offline solo arranca cuando una app lo pide.",
      "categoria": "sistema",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "enable-game-mode",
      "nombre": "Activar Modo Juego de Windows",
      "descripcion": "Permite que Windows aplique el Modo Juego automáticamente mientras jugás. No garantiza más FPS; el resultado depende del equipo y del juego.",
      "categoria": "rendimiento",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-nagle-algorithm",
      "nombre": "Menor latencia de red (Nagle, experimental)",
      "descripcion": "Cambio experimental: envía los paquetes TCP sin esperar. Puede ayudar en juegos que usan TCP, pero la mayoría usa UDP y no mejora. Se aplica a los adaptadores físicos activos.",
      "categoria": "rendimiento",
      "riesgo": "medio",
      "requiere": "reinicio"
    },
    {
      "id": "gpu-scheduling",
      "nombre": "Programación de GPU acelerada por hardware (HAGS)",
      "descripcion": "Requiere GPU y driver compatibles (NVIDIA GTX 1000+, AMD RX 5000+ o Intel Arc). Puede mejorar la fluidez o, en algunos equipos, empeorarla: probalo.",
      "categoria": "rendimiento",
      "riesgo": "medio",
      "requiere": "reinicio"
    },
    {
      "id": "disable-xbox-gamebar",
      "nombre": "Desactivar la barra de juegos Xbox",
      "descripcion": "Quita el panel emergente de la Game Bar y su atajo del control de Xbox.",
      "categoria": "rendimiento",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-network-throttling",
      "nombre": "Quitar límite de red para multimedia",
      "descripcion": "Desactiva la limitación de red que Windows aplica cuando reproduce multimedia. Efecto pequeño pero inofensivo.",
      "categoria": "rendimiento",
      "riesgo": "bajo",
      "requiere": "reinicio"
    },
    {
      "id": "disable-usb-selective-suspend",
      "nombre": "Evitar suspensión de puertos USB (con corriente)",
      "descripcion": "Los USB no se apagan para ahorrar energía mientras está enchufado. No afecta la batería. Al deshacer vuelve al valor por defecto de Windows.",
      "categoria": "rendimiento",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "disable-edge-background",
      "nombre": "Edge sin ejecución en segundo plano",
      "descripcion": "Edge no queda abierto en segundo plano ni precarga al iniciar Windows. No lo desinstala.",
      "categoria": "rendimiento",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "ultimate-performance-plan",
      "nombre": "Plan de energía 'Máximo rendimiento'",
      "descripcion": "Mucho más consumo y calor. No disponible en equipos con Modern Standby (muchas notebooks). Al deshacer vuelve el plan anterior y se borra el nuevo.",
      "categoria": "avanzado",
      "riesgo": "alto",
      "requiere": null
    },
    {
      "id": "disable-core-parking",
      "nombre": "Desactivar Core Parking",
      "descripcion": "Mantiene todos los núcleos del CPU despiertos (con corriente). Más calor y consumo en reposo.",
      "categoria": "avanzado",
      "riesgo": "alto",
      "requiere": null
    },
    {
      "id": "win32-priority-separation",
      "nombre": "Priorizar el programa en primer plano",
      "descripcion": "Valor 0x26 (38): turnos de CPU cortos y fijos. Efecto sutil; en equipos con muchas tareas de fondo puede ir peor.",
      "categoria": "avanzado",
      "riesgo": "alto",
      "requiere": "reinicio"
    },
    {
      "id": "disable-fso",
      "nombre": "Desactivar optimizaciones de pantalla completa",
      "descripcion": "Puede bajar la latencia en algunos juegos, pero también causar parpadeos o colores raros en ciertos monitores.",
      "categoria": "avanzado",
      "riesgo": "alto",
      "requiere": null
    },
    {
      "id": "spooler-manual-no-printers",
      "nombre": "Cola de impresión en Manual (sin impresoras)",
      "descripcion": "Solo cambia Spooler a Manual si no hay impresoras instaladas. No detiene el servicio si ya está en ejecución.",
      "categoria": "avanzado",
      "riesgo": "medio",
      "requiere": null
    },
    {
      "id": "fax-manual",
      "nombre": "Servicio Fax en Manual",
      "descripcion": "Evita el inicio automático de Fax; solo si el servicio existe y no está deshabilitado. No lo detiene si está en ejecución.",
      "categoria": "avanzado",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "retaildemo-manual",
      "nombre": "RetailDemo en Manual",
      "descripcion": "Cambia RetailDemo a Manual solo si existe y no está en ejecución; no interfiere con el modo de demostración activo.",
      "categoria": "avanzado",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "location-service-manual",
      "nombre": "Servicio de ubicación en Manual (ubicación bloqueada)",
      "descripcion": "Solo cambia lfsvc a Manual si Windows o el usuario bloqueó la ubicación. No modifica permisos ni detiene el servicio.",
      "categoria": "avanzado",
      "riesgo": "medio",
      "requiere": null
    },
    {
      "id": "insider-service-manual",
      "nombre": "Windows Insider en Manual (fuera del programa)",
      "descripcion": "Solo cambia wisvc a Manual si no detecta inscripción en Windows Insider. No detiene el servicio si está en ejecución.",
      "categoria": "avanzado",
      "riesgo": "bajo",
      "requiere": null
    },
    {
      "id": "sysmain-manual-ssd",
      "nombre": "SysMain en Manual (SSD)",
      "descripcion": "Solo cambia SysMain a Manual si Windows detecta un SSD. En discos HDD o si no se puede detectar el tipo de disco, no actúa.",
      "categoria": "avanzado",
      "riesgo": "medio",
      "requiere": null
    }
  ],
  "profiles": [
    {
      "id": "gaming-avanzado",
      "nombre": "Gaming avanzado",
      "descripcion": "Incluye Gaming y agrega ajustes de alto riesgo para energía, Core Parking y pantalla completa. Solo para escritorio; en notebooks se omiten los ajustes de energía. No garantiza más FPS.",
      "tweaks": [
        "disable-telemetry",
        "disable-start-suggestions",
        "disable-consumer-features",
        "disable-widgets",
        "disable-windows-search-bing",
        "disable-advertising-id",
        "disable-tailored-experiences",
        "disable-feedback",
        "show-file-extensions",
        "enable-end-task",
        "enable-game-mode",
        "disable-gamedvr",
        "disable-background-apps",
        "disable-mouse-acceleration",
        "disable-nagle-algorithm",
        "disable-network-throttling",
        "disable-usb-selective-suspend",
        "gpu-scheduling",
        "disable-edge-background",
        "ultimate-performance-plan",
        "disable-core-parking",
        "win32-priority-separation",
        "disable-fso"
      ]
    },
    {
      "id": "gaming",
      "nombre": "Gaming",
      "descripcion": "Incluye el perfil Recomendado y ajustes básicos de juego, latencia y controles. No aplica ajustes de energía de alto riesgo ni garantiza más FPS.",
      "tweaks": [
        "disable-telemetry",
        "disable-start-suggestions",
        "disable-consumer-features",
        "disable-widgets",
        "disable-windows-search-bing",
        "disable-advertising-id",
        "disable-tailored-experiences",
        "disable-feedback",
        "show-file-extensions",
        "enable-end-task",
        "enable-game-mode",
        "disable-gamedvr",
        "disable-background-apps",
        "disable-mouse-acceleration",
        "disable-nagle-algorithm",
        "disable-network-throttling",
        "disable-usb-selective-suspend",
        "gpu-scheduling",
        "disable-edge-background"
      ]
    },
    {
      "id": "notebook",
      "nombre": "Notebook",
      "descripcion": "Incluye el perfil Recomendado y limita algunas apps y procesos en segundo plano; algunas apps de la Tienda pueden dejar de enviar avisos. Conserva la hibernación y no fuerza planes de alto consumo ni promete más batería.",
      "tweaks": [
        "disable-telemetry",
        "disable-start-suggestions",
        "disable-consumer-features",
        "disable-widgets",
        "disable-windows-search-bing",
        "disable-background-apps",
        "disable-advertising-id",
        "disable-tailored-experiences",
        "disable-edge-background",
        "disable-feedback",
        "show-file-extensions",
        "enable-end-task"
      ]
    },
    {
      "id": "oficina",
      "nombre": "Oficina",
      "descripcion": "Incluye el perfil Recomendado y ajustes para una experiencia de trabajo más limpia: historial de actividad, arranque de apps y procesos de Edge en segundo plano.",
      "tweaks": [
        "disable-telemetry",
        "disable-feedback",
        "disable-advertising-id",
        "disable-tailored-experiences",
        "disable-start-suggestions",
        "disable-consumer-features",
        "disable-windows-search-bing",
        "disable-widgets",
        "disable-activity-history",
        "show-file-extensions",
        "enable-end-task",
        "disable-edge-background",
        "disable-startup-delay"
      ]
    },
    {
      "id": "privacidad-total",
      "nombre": "Perfil Privacidad Total",
      "descripcion": "Aplica los ajustes de privacidad disponibles en Gonix (telemetría, sugerencias, widgets, búsqueda, Copilot, Recall, voz, comentarios, historial, ubicación y Defender).",
      "tweaks": [
        "disable-telemetry",
        "disable-start-suggestions",
        "disable-consumer-features",
        "disable-widgets",
        "disable-windows-search-bing",
        "disable-background-apps",
        "disable-copilot",
        "disable-windows-recall",
        "disable-advertising-id",
        "disable-tailored-experiences",
        "disable-online-speech-privacy",
        "disable-feedback",
        "disable-activity-history",
        "disable-location-tracking",
        "disable-defender-samples"
      ]
    },
    {
      "id": "recomendado",
      "nombre": "Recomendado (1 clic)",
      "descripcion": "Para cualquier PC: menos anuncios y rastreo, y unos ajustes cómodos. Solo tweaks de riesgo bajo, sin tocar rendimiento ni energía.",
      "tweaks": [
        "disable-telemetry",
        "disable-start-suggestions",
        "disable-consumer-features",
        "disable-widgets",
        "disable-windows-search-bing",
        "disable-advertising-id",
        "disable-tailored-experiences",
        "disable-feedback",
        "show-file-extensions",
        "enable-end-task"
      ]
    }
  ],
  "apps": [
    {
      "id": "Google.Chrome",
      "nombre": "Google Chrome",
      "categoria": "Navegadores web"
    },
    {
      "id": "Mozilla.Firefox",
      "nombre": "Mozilla Firefox",
      "categoria": "Navegadores web"
    },
    {
      "id": "Brave.Brave",
      "nombre": "Brave",
      "categoria": "Navegadores web"
    },
    {
      "id": "Opera.Opera",
      "nombre": "Opera",
      "categoria": "Navegadores web"
    },
    {
      "id": "Opera.OperaGX",
      "nombre": "Opera GX",
      "categoria": "Navegadores web"
    },
    {
      "id": "Vivaldi.Vivaldi",
      "nombre": "Vivaldi",
      "categoria": "Navegadores web"
    },
    {
      "id": "Valve.Steam",
      "nombre": "Steam",
      "categoria": "Juegos y launchers"
    },
    {
      "id": "EpicGames.EpicGamesLauncher",
      "nombre": "Epic Games Launcher",
      "categoria": "Juegos y launchers"
    },
    {
      "id": "GOG.Galaxy",
      "nombre": "GOG Galaxy",
      "categoria": "Juegos y launchers"
    },
    {
      "id": "Ubisoft.Connect",
      "nombre": "Ubisoft Connect",
      "categoria": "Juegos y launchers"
    },
    {
      "id": "ElectronicArts.EADesktop",
      "nombre": "EA App",
      "categoria": "Juegos y launchers"
    },
    {
      "id": "Blizzard.BattleNet",
      "nombre": "Battle.net",
      "categoria": "Juegos y launchers"
    },
    {
      "id": "Playnite.Playnite",
      "nombre": "Playnite (launcher universal)",
      "categoria": "Juegos y launchers"
    },
    {
      "id": "Discord.Discord",
      "nombre": "Discord",
      "categoria": "Comunicación"
    },
    {
      "id": "WhatsApp.WhatsApp",
      "nombre": "WhatsApp",
      "categoria": "Comunicación"
    },
    {
      "id": "Telegram.TelegramDesktop",
      "nombre": "Telegram",
      "categoria": "Comunicación"
    },
    {
      "id": "Zoom.Zoom",
      "nombre": "Zoom",
      "categoria": "Comunicación"
    },
    {
      "id": "SlackTechnologies.Slack",
      "nombre": "Slack",
      "categoria": "Comunicación"
    },
    {
      "id": "Microsoft.Teams",
      "nombre": "Microsoft Teams",
      "categoria": "Comunicación"
    },
    {
      "id": "Microsoft.VisualStudioCode",
      "nombre": "Visual Studio Code",
      "categoria": "Desarrollo"
    },
    {
      "id": "Git.Git",
      "nombre": "Git",
      "categoria": "Desarrollo"
    },
    {
      "id": "GitHub.GitHubDesktop",
      "nombre": "GitHub Desktop",
      "categoria": "Desarrollo"
    },
    {
      "id": "Python.Python.3.13",
      "nombre": "Python 3.13",
      "categoria": "Desarrollo"
    },
    {
      "id": "OpenJS.NodeJS.LTS",
      "nombre": "Node.js (LTS)",
      "categoria": "Desarrollo"
    },
    {
      "id": "Microsoft.WindowsTerminal",
      "nombre": "Windows Terminal",
      "categoria": "Desarrollo"
    },
    {
      "id": "Docker.DockerDesktop",
      "nombre": "Docker Desktop",
      "categoria": "Desarrollo"
    },
    {
      "id": "Postman.Postman",
      "nombre": "Postman",
      "categoria": "Desarrollo"
    },
    {
      "id": "Microsoft.VisualStudio.2022.Community",
      "nombre": "Visual Studio 2022 Community",
      "categoria": "Desarrollo"
    },
    {
      "id": "JetBrains.Toolbox",
      "nombre": "JetBrains Toolbox",
      "categoria": "Desarrollo"
    },
    {
      "id": "VideoLAN.VLC",
      "nombre": "VLC",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "Spotify.Spotify",
      "nombre": "Spotify",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "OBSProject.OBSStudio",
      "nombre": "OBS Studio",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "Audacity.Audacity",
      "nombre": "Audacity",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "HandBrake.HandBrake",
      "nombre": "HandBrake",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "ShareX.ShareX",
      "nombre": "ShareX (capturas)",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "GIMP.GIMP",
      "nombre": "GIMP",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "Inkscape.Inkscape",
      "nombre": "Inkscape",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "KDE.Kdenlive",
      "nombre": "Kdenlive",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "BlackmagicDesign.DaVinciResolve",
      "nombre": "DaVinci Resolve",
      "categoria": "Multimedia y diseño"
    },
    {
      "id": "7zip.7zip",
      "nombre": "7-Zip",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "RARLab.WinRAR",
      "nombre": "WinRAR",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "Notepad++.Notepad++",
      "nombre": "Notepad++",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "Microsoft.PowerToys",
      "nombre": "PowerToys",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "voidtools.Everything",
      "nombre": "Everything (búsqueda instantánea)",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "WinDirStat.WinDirStat",
      "nombre": "WinDirStat (uso del disco)",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "CPUID.CPU-Z",
      "nombre": "CPU-Z",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "TechPowerUp.GPU-Z",
      "nombre": "GPU-Z",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "CrystalDewWorld.CrystalDiskInfo",
      "nombre": "CrystalDiskInfo",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "Rufus.Rufus",
      "nombre": "Rufus (USB booteables)",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "qBittorrent.qBittorrent",
      "nombre": "qBittorrent",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "Bitwarden.Bitwarden",
      "nombre": "Bitwarden (contraseñas)",
      "categoria": "Utilidades y sistema"
    },
    {
      "id": "TheDocumentFoundation.LibreOffice",
      "nombre": "LibreOffice",
      "categoria": "Oficina y productividad"
    },
    {
      "id": "Adobe.Acrobat.Reader.64-bit",
      "nombre": "Adobe Acrobat Reader",
      "categoria": "Oficina y productividad"
    },
    {
      "id": "Notion.Notion",
      "nombre": "Notion",
      "categoria": "Oficina y productividad"
    },
    {
      "id": "Obsidian.Obsidian",
      "nombre": "Obsidian",
      "categoria": "Oficina y productividad"
    }
  ]
};
