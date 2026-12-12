'use strict';

(() => {
  const english = document.documentElement.lang === 'en';
  const text = (es, en) => english ? en : es;
  const matches = (query, es, en) => text(es, en).test(query);
  const launch = document.querySelector('.chat-launch');
  const panel = document.getElementById('gonix-chat');
  const close = panel.querySelector('.chat-close');
  const reset = panel.querySelector('.chat-reset');
  const log = panel.querySelector('.chat-log');
  const topics = panel.querySelector('.chat-topics');
  const form = panel.querySelector('form');
  const input = form.querySelector('input');
  const support = [...document.querySelectorAll('[data-chat-support]')];
  const command = document.getElementById('command').textContent.trim();

  const repo = 'https://github.com/ggonn-arg/gonix';
  const answers = [
    {
      key: 'release-error', label: 'Error de descarga',
      match: /\b(404|403|429|checksum no coincide|sha ?256 no coincide|zip no coincide)\b|no (hay|se pudo descargar) (un )?(release|zip)|no se pudo (conectar|resolver)/,
      text: 'Ese error apunta a la descarga o a la comprobación del paquete.',
      steps: [
        'Abrí la última versión de Gonix en GitHub y comprobá que estén disponibles gonix.zip y gonix.zip.sha256.',
        'Si el error dice que el SHA-256 no coincide, dejá que Gonix se cierre y volvé a descargar el paquete. Nunca omitas esa comprobación.',
        'Si sigue fallando, anotá el código de error y en qué paso aparece.'
      ],
      links: [{ href: repo + '/releases/latest', label: 'Ver última versión' }, { href: repo + '/issues', label: 'Reportar el error' }],
      next: 'install'
    },
    {
      key: 'zip', label: 'Abrir desde el ZIP',
      match: /\b(zip|gonix bat|archivo local|sin el comando)\b|otra forma de (abrir|usar)/,
      text: 'También podés abrir Gonix desde una copia local.',
      steps: [
        'Descargá gonix.zip desde la última versión de GitHub.',
        'Extraé todo el ZIP en una carpeta.',
        'Abrí Gonix.bat desde esa carpeta y aceptá el aviso de administrador.'
      ],
      links: [{ href: repo + '/releases/latest', label: 'Ver descarga en GitHub' }],
      next: 'permissions'
    },
    {
      key: 'undo-apps', label: 'Recuperar una app quitada',
      match: /(?:reinstal\w*|recuper\w*|restaur\w*|deshac\w*|revert\w*).*(?:apps?\b|aplicacion\w*|bloatware)|(?:apps?\b|aplicacion\w*).*(?:quitad\w*|eliminad\w*|desinstalad\w*).*?(?:recuper\w*|reinstal\w*)/,
      text: 'Una app quitada desde Apps preinstaladas se recupera reinstalándola desde Microsoft Store, si está disponible. El historial sirve para recuperar los ajustes compatibles. Si solo desactivaste el inicio automático de la app, podés volver a activarlo desde «Administrar programas al iniciar».',
      next: 'startup'
    },
    {
      key: 'undo-problem', label: 'Algo falló después de un ajuste',
      match: /(?:despues|desde que|tras).*(?:ajuste|perfil|tweak).*(?:error|fall|no )|(?:error|fall|no ).*(?:despues|desde que|tras).*(?:ajuste|perfil|tweak)/,
      text: 'Si el problema empezó después de aplicar un ajuste, primero identificá el cambio para poder revertirlo.',
      steps: [
        'Abrí «Ver historial y deshacer cambios» y buscá el lote que coincida con esa operación.',
        'Para revertir solo un ajuste activo, volvé a seleccionarlo desde «Elegir ajustes manualmente». Si Gonix tiene historial, recupera su valor anterior.',
        'Si Gonix pide reiniciar o cerrar sesión, hacelo y comprobá si el problema sigue.'
      ],
      next: 'undo-one'
    },
    {
      key: 'shell', label: 'PowerShell no reconoce el comando',
      match: /\b(irm|iex).*(no se reconoce|no lo reconoce|no reconoce|no reconocido|not recognized)|\b(no se reconoce|no lo reconoce|no reconoce|not recognized).*(irm|iex)\b|\b(cmd|simbolo del sistema)\b/,
      text: 'Si «irm» no se reconoce, cerrá CMD y abrí «Windows PowerShell» con «Ejecutar como administrador». Pegá el comando ahí. Si querés comprobar la versión, ejecutá $PSVersionTable.PSVersion y buscá 5.1.',
      code: command, next: 'help'
    },
    {
      key: 'winget-repair', label: 'WinGet no aparece',
      match: /\b(winget|app installer).*(no (esta|aparece|encuentra|abre|funciona|se reconoce)|error|falla|recuper|arregl|actualiz\w* el winget)|\b(recuper\w*|falta|instal\w*|actualiz\w*) (el )?(winget|app installer)\b|\bno se encontr\w* winget\b/,
      text: 'En Gonix entrá en Administrar aplicaciones → Programas y actualizaciones → Ayuda para recuperar WinGet. En Microsoft Store, actualizá Instalador de aplicación (App Installer). Si WinGet abre pero no encuentra paquetes, elegí «Actualizar fuentes de WinGet».',
      next: 'apps'
    },
    {
      key: 'export', label: 'Exportar e importar ajustes',
      match: /\b(export\w*|import\w*|gonix config|configuracion a otra pc)\b/,
      text: 'Desde la carpeta del ZIP extraído, usá -ExportConfig para guardar una configuración o -ImportConfig para revisarla y aplicarla en otro equipo. La importación conserva los ajustes activos que no figuran en el archivo.',
      code: '.\\Gonix.ps1 -ExportConfig .\\gonix-config.json\n.\\Gonix.ps1 -ImportConfig .\\gonix-config.json'
    },
    {
      key: 'advanced', label: 'Gaming avanzado',
      match: /\b(gaming avanzado|core parking|maximo rendimiento|ryzen x3d|zona de peligro|riesgo alto)\b/,
      text: 'Gaming avanzado incluye cambios que pueden subir el consumo y la temperatura. Gonix pide escribir ACEPTO y ofrece crear un punto de restauración. En notebooks y Ryzen X3D de dos CCD omite Máximo rendimiento y la desactivación de Core Parking.',
      next: 'gaming'
    },
    {
      key: 'gaming', label: 'Gaming y FPS',
      match: /\b(fps|gaming|jugar|juegos|modo juego|hags|frametime)\b|mas (cuadros|fotogramas)/,
      text: 'Para jugar, arrancá por el perfil Gaming y revisá la lista antes de confirmar. En «Ver recomendaciones para juegos» podés ver ajustes útiles para tu equipo. Gonix no mide ni garantiza FPS. Si querés comprobar un cambio, compará la misma escena con la misma configuración antes y después.',
      next: 'advanced'
    },
    {
      key: 'notebook', label: 'Perfil para notebook',
      match: /\b(notebook|laptop|portatil|bateria|hibernacion)\b/,
      text: 'En un portátil, probá el perfil Notebook. Limita algunas apps en segundo plano y conserva la hibernación y el plan de energía. Algunas aplicaciones de Microsoft Store pueden dejar de mostrar avisos. Revisá la lista antes de aplicar el perfil.',
      next: 'profiles'
    },
    {
      key: 'office', label: 'Perfil Oficina',
      match: /\b(oficina|perfil de trabajo)\b/,
      text: 'Para un equipo de trabajo, el perfil Oficina suma ajustes para el historial de actividad y los procesos en segundo plano. Entrá en «Aplicar un perfil» y revisá la lista antes de confirmar.',
      next: 'profiles'
    },
    {
      key: 'privacy', label: 'Ajustes de privacidad',
      match: /\b(privacidad|telemetria|rastreo|anuncios|ubicacion|defender|firewall|bitlocker)\b/,
      text: 'Para reducir rastreo y sugerencias, empezá por Recomendado o revisá «Elegir ajustes manualmente → Privacidad». Privacidad total puede afectar funciones como la ubicación. Gonix no desactiva Defender ni el firewall y no toca BitLocker.',
      next: 'profiles'
    },
    {
      key: 'restart', label: 'Reiniciar o cerrar sesión',
      match: /\b(reinici\w*|reinicio|cerrar sesion|apagar la pc)\b/,
      text: 'Depende del ajuste. Gonix te avisa cuando hace falta reiniciar Windows o cerrar sesión. Si todavía no lo aplicaste, revisá su detalle antes de confirmar.',
      next: 'details'
    },
    {
      key: 'details', label: 'Ver el detalle de un ajuste',
      match: /\b(detalle\w*|valor actual|registro|marca\w*|riesgo bajo|riesgo medio)\b|\bque (cambia|significa|hace) (este|el|un) (tweak|ajuste)\b/,
      text: 'En «Elegir ajustes manualmente», escribí d 3 para ver el detalle del ajuste 3. Reemplazá 3 por el número que te interese. Vas a ver la configuración que cambia y su nivel de riesgo.'
    },
    {
      key: 'startup', label: 'Programas que arrancan solos',
      match: /\b(arranque|programas al iniciar|programas de inicio|abren sol\w*|inicia sol\w*)\b/,
      text: 'Entrá en Administrar aplicaciones → Administrar programas al iniciar. Elegí el número de la entrada para activarla o desactivarla. Con d 2 podés ver el origen de la entrada 2. Esto cambia el inicio automático, no desinstala la aplicación.',
      next: 'undo'
    },
    {
      key: 'updates', label: 'Pausar Windows Update',
      match: /\b(windows update|parches|reanud\w*|paus\w* las actualizaciones|actualizaciones de windows)\b/,
      text: 'En «Configurar actualizaciones de Windows» podés pausar las actualizaciones por 7, 14 o 35 días, o reanudarlas desde el mismo menú. La pausa tiene fecha de vencimiento.'
    },
    {
      key: 'restore-point', label: 'Crear un punto de restauración',
      match: /\b(punto de restauracion|proteccion del sistema)\b/,
      text: 'Desde el menú principal elegí «Crear un punto de restauración». Es una función de Windows distinta de «Ver historial y deshacer cambios», que sirve para revertir ajustes registrados de Gonix.',
      next: 'undo'
    },
    {
      key: 'undo-external', label: 'El ajuste ya estaba activo',
      match: /\b(sin historial|no hay historial|ya estaba activ\w*|ya lo tenia activ\w*)\b/,
      text: 'Si Gonix no guardó el valor anterior, solo puede ofrecer el valor predeterminado de Windows en los ajustes que lo admiten. Eso no recupera tus personalizaciones anteriores ni se guarda como un cambio reversible.',
      next: 'undo'
    },
    {
      key: 'undo-one', label: 'Deshacer un solo ajuste',
      match: /(?=.*\b(?:deshac\w*|deshag\w*|revert\w*|revier\w*|desactiv\w*)\b)(?=.*\b(?:solo|individual|uno solo)\b)(?=.*\b(?:ajustes?|tweaks?)\b)/,
      text: 'Volvé a «Elegir ajustes manualmente» y seleccioná otra vez el ajuste que figure activo. Si Gonix guardó el valor anterior, lo restaura sin afectar los demás cambios del lote.',
      next: 'undo'
    },
    {
      key: 'undo', label: 'Cómo deshacer cambios',
      match: /\b(deshac\w*|revert\w*|historial|restaur\w*|respaldo|backup|lote)\b|volver atras/,
      text: 'En el menú principal elegí «Ver historial y deshacer cambios» y seleccioná el lote que querés revertir. La limpieza, las reparaciones y la instalación o desinstalación de apps quedan fuera del historial.',
      next: 'undo-one'
    },
    {
      key: 'apps', label: 'Apps y WinGet',
      match: /\b(winget|aplicacion\w*|apps?|programas?|desinstal\w*|bloatware)\b/,
      text: 'Entrá en Administrar aplicaciones → Programas y actualizaciones. Elegí una categoría para instalar o «Buscar actualizaciones» para revisar qué paquetes se pueden actualizar con WinGet.',
      next: 'winget-repair'
    },
    {
      key: 'apply-one', label: 'Aplicar un ajuste individual',
      match: /\b(aplic\w*|eleg\w*|activ\w*) (un |uno |el )?(solo |individual )?(ajuste|tweak)\b|\bajustes? (individual\w*|manual\w*)\b/,
      text: 'Entrá en «Elegir ajustes manualmente», elegí la categoría y escribí el número del ajuste. Antes de aplicar, podés escribir d seguido del número para ver qué modifica.',
      next: 'details'
    },
    {
      key: 'profiles', label: 'Qué perfil elegir',
      match: /\b(perfil\w*|recomend\w*|principiante|primera vez)\b/,
      text: 'Si es tu primera vez, empezá por Recomendado. Tiene ajustes de riesgo bajo, como mostrar extensiones de archivo y reducir sugerencias. Abrí «Aplicar un perfil» para ver qué incluye antes de confirmar.',
      next: 'details'
    },
    {
      key: 'maintenance', label: 'Limpiar o reparar Windows',
      match: /\b(limpi\w*|repar\w*|temporales|red|internet|mantenimiento|sfc|dism)\b/,
      text: 'Entrá en «Limpiar y reparar Windows». Desde ahí podés limpiar temporales, revisar archivos del sistema o reparar la red. Elegí la herramienta según el problema. La limpieza y las reparaciones quedan fuera del historial.',
      next: 'undo'
    },
    {
      key: 'security', label: 'Código y seguridad',
      match: /\b(segur\w*|virus|sha|hash|codigo|github|firmad\w*|firma)\b/,
      text: 'El código de Gonix es público. El comando descarga y ejecuta el lanzador de GitHub Pages. Ese lanzador comprueba el SHA-256 del ZIP antes de abrirlo. Podés revisar ambos antes de ejecutar nada.',
      links: [{ href: 'https://ggonn-arg.github.io/gonix/win.txt', label: 'Revisar el lanzador' }, { href: repo, label: 'Ver el código' }]
    },
    {
      key: 'help', label: 'Gonix no abre',
      match: /\b(error\w*|deneg\w*|falla\w*|bloque\w*|uac)\b|no (me )?(abre|funciona|carga)|no puedo (abrir|instalar)/,
      text: '¿En qué momento falla? Si aparece un error al pegar el comando, copiá la primera línea acá. Si se cierra después del aviso de administrador, contame si aceptaste ese aviso o si Gonix mostró un mensaje.',
      choices: ['shell', 'permissions', 'release-error'], diagnostic: true
    },
    {
      key: 'permissions', label: 'Permisos de administrador',
      match: /\b(permisos?|admin\w*|elevaci\w*)\b/,
      text: 'Gonix requiere permisos de administrador porque puede modificar algunos ajustes del sistema. Para usar el comando de instalación, abrí Windows PowerShell con «Ejecutar como administrador» y aceptá el aviso de Windows antes de pegar el comando.',
      next: 'install'
    },
    {
      key: 'unsupported-windows', label: 'Windows 7, 8 u otros sistemas',
      match: /\b(windows [78]|win [78]|linux|macos|mac os|ubuntu)\b/,
      text: 'La compatibilidad documentada de Gonix cubre Windows 11 y Windows 10. En Windows 10, algunos ajustes son exclusivos de Windows 11.',
      next: 'windows'
    },
    {
      key: 'update-gonix', label: 'Actualizar Gonix',
      match: /\b(actualiz\w* gonix|nueva version de gonix|ultima version de gonix)\b/,
      text: 'Si abrís Gonix con el comando de la página, el lanzador busca la última versión estable cada vez. Si usás una copia extraída, descargá el ZIP de la última versión y abrilo desde una carpeta nueva.',
      links: [{ href: repo + '/releases/latest', label: 'Última versión estable' }],
      next: 'install'
    },
    {
      key: 'windows', label: 'Windows compatible',
      match: /\b(compatib\w*|requisit\w*|version\w*|windows (10|11|7|8)|win (10|11)|powershell 5 1)\b|en el (10|11)$/,
      text: 'Gonix está pensado para Windows 11. También corre en Windows 10, aunque algunos ajustes son exclusivos de Windows 11. Usá Windows PowerShell 5.1 con permisos de administrador para el comando de instalación.',
      next: 'install'
    },
    {
      key: 'install', label: 'Cómo abrir Gonix',
      match: /\b(instal\w*|abr\w*|ejecut\w*|descarg\w*|comando|lanzador|irm|iex|empez\w*)\b/,
      text: 'Abrí Gonix en tres pasos.',
      steps: ['Buscá «Windows PowerShell» en Inicio y elegí «Ejecutar como administrador».', 'Aceptá el aviso de Windows.', 'Pegá el comando de abajo y presioná Enter.'],
      code: command, next: 'windows'
    },
    {
      key: 'intro', label: 'Qué hace Gonix',
      match: /^(hola|buenas|buen dia|gonix|ayuda)$|que (es|hace) gonix|para que sirve/,
      text: 'Gonix reúne ajustes de Windows, perfiles, gestión de aplicaciones con WinGet y herramientas de mantenimiento. Si recién empezás, te puedo mostrar cómo abrirlo o qué perfil conviene probar.',
      choices: ['install', 'profiles', 'undo'], diagnostic: true
    }
  ];
  const localizedAnswers = answers.map((answer) => {
    const translation = english && window.gonixEnglishHelp?.[answer.key];
    if (!translation) return answer;
    return {
      ...answer, ...translation,
      links: answer.links?.map((link, index) => ({ ...link, label: translation.links?.[index] || link.label }))
    };
  });
  const byKey = new Map(localizedAnswers.map((answer) => [answer.key, answer]));
  const suggestions = ['install', 'profiles', 'undo'];
  let resolved = false;
  let awaitingResolution = false;
  let lastTopic;

  function normalize(text) {
    return text.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase()
      .replace(/[^a-z0-9\s]/g, ' ').trim().replace(/\s+/g, ' ')
      .replace(/\b(?:power shel+l?|power\s+shell|powershel)\b/g, 'powershell')
      .replace(/\b(?:win get|wingett|winguet)\b/g, 'winget')
      .replace(/\b(?:windos|window|wimdows)\b/g, 'windows')
      .replace(/\b(?:instalaion|instalasion|instalcion)\b/g, 'instalacion')
      .replace(/\b(?:desaser|desacer)\b/g, 'deshacer');
  }

  const catalog = window.gonixChatCatalog || { tweaks: [], profiles: [], apps: [] };
  const source = repo + '/blob/' + catalog.release?.commit;
  const catalogGroups = text({
    privacidad: 'Privacidad',
    sistema: 'Sistema',
    rendimiento: 'Rendimiento',
    avanzado: 'Zona de peligro'
  }, { privacidad: 'Privacy', sistema: 'System', rendimiento: 'Performance', avanzado: 'High-risk tweaks' });
  const riskLabel = (risk) => text(risk, { bajo: 'low', medio: 'medium', alto: 'high' }[risk]);
  const catalogAliases = {
    'gpu-scheduling': ['hags', 'programacion gpu', 'aceleracion gpu'],
    'enable-game-mode': ['modo juego', 'game mode'],
    'disable-nagle-algorithm': ['nagle', 'tcp no delay'],
    'disable-hibernation': ['hibernacion', 'hiberfil'],
    'disable-core-parking': ['core parking', 'estacionamiento de nucleos'],
    'show-file-extensions': ['extensiones de archivo', 'extensiones'],
    'disable-xbox-gamebar': ['barra xbox', 'game bar'],
    'disable-gamedvr': ['capturas en segundo plano', 'gamedvr']
  };
  const catalogEntries = [
    ...catalog.tweaks.map((entry) => ({ ...entry, kind: 'tweak' })),
    ...catalog.profiles.map((entry) => ({ ...entry, kind: 'profile' }))
  ];
  const tweakById = new Map(catalog.tweaks.map((entry) => [entry.id, entry]));
  const ignoredWords = new Set(text('como que cual cuales donde para del de la las el los un una con sin y por ver ajuste ajustes tweak tweaks perfil perfiles windows gonix sirve hace cambiar hace nombre',
    'how what which where can does for the and with without about from show list tweak tweaks profile profiles windows gonix change name').split(' '));
  let lastCatalog;

  function findCatalogEntry(query) {
    const words = new Set(query.split(' ').filter((word) => word.length > 2 && !ignoredWords.has(word)));
    const ranked = catalogEntries.map((entry) => {
      if (entry.kind === 'profile' && !matches(query, /\b(perfil|perfiles|que hace|incluye|detalle|compar\w*)\b/, /\b(profiles?|include\w*|details?|compar\w*|what does)\b/)) return { entry, score: 0 };
      const id = normalize(entry.id);
      const name = normalize(entry.nombre);
      const candidateNames = [id, name, ...(catalogAliases[entry.id] || [])];
      const exact = candidateNames.filter((candidate) => (' ' + query + ' ').includes(' ' + candidate + ' ') &&
        (candidate.includes(' ') || candidate.length >= 4));
      if (exact.length) return { entry, score: 10 + Math.max(...exact.map((candidate) => candidate.split(' ').length)) };
      const tokens = new Set(name.split(' ').filter((word) => !ignoredWords.has(word)));
      const overlap = [...words].filter((word) => tokens.has(word)).length;
      return { entry, score: overlap >= 2 && overlap / Math.max(1, words.size) >= .6 ? overlap : 0 };
    }).filter(({ score }) => score > 0).sort((a, b) => b.score - a.score);
    if (!ranked.length) return undefined;
    const close = ranked.filter(({ score }) => score === ranked[0].score).slice(0, 4);
    if (close.length > 1) {
      return {
        text: text('Encontré varias opciones parecidas. Elegí la que querés consultar.', 'I found several similar options. Choose the one you want to review.'),
        diagnostic: true,
        choices: close.map(({ entry }) => 'catalog:' + entry.id)
      };
    }
    return describeEntry(ranked[0].entry);
  }

  function describeEntry(entry, full = false) {
    lastCatalog = entry;
    const path = text('Elegir ajustes manualmente', 'Choose tweaks manually') + ' → ' + catalogGroups[entry.categoria];
    if (entry.kind === 'tweak') {
      const facts = [text('Menú: ', 'Menu: ') + path, text('Riesgo indicado en Gonix: ', 'Risk level in Gonix: ') + riskLabel(entry.riesgo) + '.'];
      if (entry.requiere === 'reinicio') facts.push(text('Requiere reiniciar Windows.', 'Requires a Windows restart.'));
      if (entry.requiere === 'sesion') facts.push(text('Requiere cerrar sesión y volver a entrar.', 'Requires signing out and back in.'));
      return {
        text: entry.nombre + '. ' + entry.descripcion,
        items: facts,
        links: [{ href: source + '/tweaks/' + entry.categoria + '.json', label: text('Ver catálogo de ', 'View catalog: ') + catalogGroups[entry.categoria] }],
        next: 'catalog-undo'
      };
    }
    const entries = entry.tweaks.map((id) => tweakById.get(id)).filter(Boolean);
    const listed = full ? entries : entries.slice(0, 5);
    const highRisk = entries.some(({ riesgo }) => riesgo === 'alto');
    return {
      text: text(entry.nombre + ' incluye ' + entries.length + ' ajustes en el catálogo. ', entry.nombre + ' includes ' + entries.length + ' tweaks. ') + entry.descripcion
        + (highRisk ? text(' Incluye ajustes de riesgo alto y exige confirmación adicional.', ' It includes high-risk tweaks and requires extra confirmation.') : ''),
      items: listed.map(({ nombre, riesgo }) => nombre + text(' · riesgo ' + riesgo, ' · ' + riskLabel(riesgo) + ' risk')),
      links: [{ href: source + '/profiles/' + entry.id + '.json', label: text('Ver perfil completo en GitHub', 'View the full profile on GitHub') }],
      next: !full && entries.length > listed.length ? 'catalog-full:' + entry.id : 'catalog-undo'
    };
  }

  function catalogAnswer(key) {
    if (key === 'catalog-undo' && lastCatalog) {
      if (lastCatalog.kind === 'profile') {
        return { text: text('Desde «Ver historial y deshacer cambios», identificá el lote del perfil por fecha y contenido. Confirmá la reversión de los cambios guardados en ese lote.', 'In View history and undo changes, identify the profile batch by date and contents. Confirm the undo to restore the changes recorded in that batch.'), next: 'undo-one' };
      }
      return {
        text: text('Para revertir «' + lastCatalog.nombre + '», buscalo en «Elegir ajustes manualmente → ' + catalogGroups[lastCatalog.categoria] + '». Si aparece activo y Gonix guardó el estado anterior, volver a elegirlo revierte ese ajuste.', 'To undo “' + lastCatalog.nombre + '”, open Choose tweaks manually → ' + catalogGroups[lastCatalog.categoria] + '. Select it again if it is active and Gonix has a record of its previous state.'),
        next: 'undo-external'
      };
    }
    if (key.startsWith('catalog:') || key.startsWith('catalog-full:')) {
      const id = key.split(':')[1];
      const entry = catalogEntries.find((item) => item.id === id);
      if (entry) return describeEntry(entry, key.startsWith('catalog-full:'));
    }
    return byKey.get(key);
  }

  function topicLabel(key) {
    if (key === 'catalog-undo') return text('Cómo revertirlo', 'How to undo it');
    if (key.startsWith('catalog-full:')) return text('Ver todos sus ajustes', 'See all included tweaks');
    if (key.startsWith('catalog:')) return catalogEntries.find((item) => item.id === key.slice(8))?.nombre;
    return byKey.get(key)?.label;
  }

  function profileNames(profile) {
    const displayName = normalize(profile.nombre);
    return [displayName, displayName.replace(/^(perfil |profile )/, '').replace(/ profile$/, ''), normalize(profile.id)];
  }

  function compareProfiles(query) {
    if (!matches(query, /\b(compar\w*|diferencia\w*|versus|vs)\b/, /\b(compar\w*|differ\w*|versus|vs)\b/)) return undefined;
    let remaining = query;
    const names = [...catalog.profiles].sort((a, b) => b.nombre.length - a.nombre.length);
    const selected = names.filter((profile) => {
      const name = profileNames(profile).find((label) => (' ' + remaining + ' ').includes(' ' + label + ' '));
      if (!name) return false;
      remaining = (' ' + remaining + ' ').replace(' ' + name + ' ', ' ').trim();
      return true;
    });
    if (selected.length !== 2) return undefined;

    const [first, second] = selected;
    const exclusive = (profile, other) => profile.tweaks.filter((id) => !other.tweaks.includes(id));
    const onlyFirst = exclusive(first, second);
    const onlySecond = exclusive(second, first);
    const summary = (profile, entries) => {
      if (!entries.length) return profile.nombre + text(' no agrega ajustes exclusivos frente al otro perfil.', ' has no tweaks unique to it in this comparison.');
      const examples = entries.slice(0, 3).map((id) => tweakById.get(id).nombre);
      const high = entries.some((id) => tweakById.get(id).riesgo === 'alto');
      return profile.nombre + text(' tiene ' + entries.length + ' ajustes exclusivos. Por ejemplo: ', ' has ' + entries.length + ' unique tweaks. For example: ') +
        examples.join(', ') + '.' + (high ? text(' Entre los exclusivos hay ajustes de riesgo alto.', ' Some of these tweaks are high risk.') : '');
    };
    return {
      text: first.nombre + text(' y ', ' and ') + second.nombre + text(' comparten ', ' share ') + (first.tweaks.length - onlyFirst.length) + text(' ajustes.', ' tweaks.'),
      items: [summary(first, onlyFirst), summary(second, onlySecond)],
      diagnostic: true,
      choices: ['catalog:' + first.id, 'catalog:' + second.id]
    };
  }

  function findApp(query) {
    if (!matches(query, /\b(instal\w*|descarg\w*|programas?|apps?|winget|tiene|trae|disponible)\b/, /\b(install\w*|download\w*|programs?|apps?|winget|available|has)\b/)) return undefined;
    const queryWords = new Set(query.split(' '));
    const appAliases = { 'Microsoft.VisualStudioCode': ['vscode', 'vs code'], '7zip.7zip': ['7 zip', '7zip'] };
    const hits = (catalog.apps || []).map((app) => {
      const name = normalize(app.nombre);
      const exact = [name, normalize(app.id), ...(appAliases[app.id] || [])]
        .filter((key) => (' ' + query + ' ').includes(' ' + key + ' '));
      const tokens = name.split(' ').filter((key) => key.length >= 4 || key === 'git');
      return { app, score: exact.length ? 12 + name.length / 100 : tokens.some((key) => queryWords.has(key)) ? 1 : 0 };
    }).filter(({ score }) => score > 0).sort((a, b) => b.score - a.score);
    if (!hits.length) return undefined;
    if (hits.length > 1 && hits[0].score === hits[1].score) {
      return { text: text('Encontré más de un paquete relacionado en el catálogo. Buscá el nombre completo en el menú de aplicaciones.', 'I found more than one matching package. Look for the full name in the applications menu.'), items: hits.slice(0, 5).map(({ app }) => app.nombre + ' · ' + app.categoria), next: 'apps' };
    }
    const { app } = hits[0];
    return {
      text: app.nombre + text(' figura en el catálogo de Gonix v' + catalog.release.version + '. Comprobá si el ID sigue disponible en WinGet antes de instalar.',
        ' is listed in the Gonix v' + catalog.release.version + ' catalog. Check whether this ID is still available in WinGet before installing.'),
      code: 'winget show --id ' + app.id + ' --exact --source winget',
      steps: text(['Si WinGet encuentra el paquete, comprobá el nombre y el editor antes de confirmar la instalación.'],
        ['If WinGet finds the package, verify the name and publisher before confirming installation.']),
      items: [],
      links: [{ href: source + '/tweaks/apps.json', label: text('Ver catálogo de aplicaciones', 'View app catalog') }],
      next: 'winget-repair'
    };
  }

  function catalogOverview(query) {
    if (matches(query, /\b(que|cuales|lista\w*|ver|mostrar\w*)\b.*\bperfiles\b/, /\b(what|which|list|show|view)\b.*\bprofiles\b/) && catalog.profiles.length) {
      return { text: text('Estos son los perfiles disponibles en Gonix. Elegí uno para ver qué incluye.', 'These are the available Gonix profiles. Choose one to see what it includes.'), diagnostic: true, choices: catalog.profiles.map(({ id }) => 'catalog:' + id) };
    }
    if (matches(query, /\b(que|cuales|lista\w*|ver|mostrar\w*)\b.*\b(apps?|aplicaciones|programas|navegadores)\b/, /\b(what|which|list|show|view)\b.*\b(apps?|applications|programs|browsers)\b/) && catalog.apps?.length) {
      const groups = [...new Set(catalog.apps.map(({ categoria }) => categoria))];
      const category = groups.find((name) => query.includes(normalize(name))) ||
        (matches(query, /\bnavegadores?\b/, /\bbrowsers?\b/) ? groups.find((name) => /^(Navegadores|Web browsers)/i.test(name)) : undefined);
      if (category) {
        return { text: text('En «' + category + '» figuran estas aplicaciones. Podés preguntar por cualquiera para consultar su ID en WinGet.', 'These apps are listed under “' + category + '”. Ask about any app to check its WinGet ID.'), items: catalog.apps.filter((app) => app.categoria === category).map(({ nombre }) => nombre), next: 'apps' };
      }
      return {
        text: text('El catálogo de Gonix reúne ' + catalog.apps.length + ' aplicaciones.', 'Gonix lists ' + catalog.apps.length + ' apps in its catalog.'),
        items: groups,
        links: [{ href: source + '/tweaks/apps.json', label: text('Ver los programas del catálogo', 'Browse the apps catalog') }],
        next: 'apps'
      };
    }
    if (matches(query, /\bincluye\b/, /\binclude\w*\b/) && catalog.profiles.some((profile) => profileNames(profile).some((name) => (' ' + query + ' ').includes(' ' + name + ' ')))) return undefined;
    if (matches(query, /\b(que|cuales|lista\w*|ver|mostrar\w*)\b.*\b(ajustes|tweaks)\b/, /\b(what|which|list|show|view)\b.*\btweaks\b/)) {
      const group = Object.keys(catalogGroups).find((key) => query.includes(key) || query.includes(normalize(catalogGroups[key])));
      if (group && catalog.tweaks.length) {
        const entries = catalog.tweaks.filter(({ categoria }) => categoria === group);
        return {
          text: catalogGroups[group] + text(' incluye ' + entries.length + ' ajustes. Podés consultar cualquiera por nombre.', ' includes ' + entries.length + ' tweaks. Ask about any of them by name.'),
          items: entries.map(({ nombre }) => nombre),
          links: [{ href: source + '/tweaks/' + group + '.json', label: text('Ver el catálogo en GitHub', 'View the catalog on GitHub') }],
          next: 'details'
        };
      }
    }
    return undefined;
  }

  function append(content, { from = 'Gonix', code, steps = [], items = [], links = [] } = {}) {
    const entry = document.createElement('li');
    entry.className = 'chat-message';
    entry.dataset.from = from === 'Gonix' ? 'gonix' : 'user';
    const author = document.createElement('span');
    author.className = 'chat-author';
    author.textContent = from;
    const message = document.createElement('p');
    message.textContent = content;
    entry.append(author, message);
    if (steps.length || items.length) {
      const list = document.createElement(steps.length ? 'ol' : 'ul');
      list.className = 'chat-steps';
      for (const text of (steps.length ? steps : items)) {
        const item = document.createElement('li');
        item.textContent = text;
        list.append(item);
      }
      entry.append(list);
    }
    if (code) {
      const block = document.createElement('pre');
      const snippet = document.createElement('code');
      snippet.textContent = code;
      block.append(snippet);
      const copy = document.createElement('button');
      copy.type = 'button';
      copy.className = 'chat-copy';
      copy.textContent = text('Copiar comando', 'Copy command');
      copy.addEventListener('click', async () => {
        try {
          await navigator.clipboard.writeText(code);
          copy.textContent = text('Copiado', 'Copied');
        } catch {
          const selection = window.getSelection();
          if (!selection) return;
          const range = document.createRange();
          range.selectNodeContents(snippet);
          selection.removeAllRanges();
          selection.addRange(range);
          copy.textContent = text('Comando seleccionado', 'Command selected');
        }
      });
      entry.append(block, copy);
    }
    if (links.length) {
      const row = document.createElement('div');
      row.className = 'chat-links';
      for (const { href, label, donation } of links) {
        const link = document.createElement('a');
        link.href = href;
        link.textContent = label;
        if (donation) link.setAttribute('data-chat-support', '');
        row.append(link);
      }
      entry.append(row);
    }
    log.append(entry);
    log.scrollTop = log.scrollHeight;
  }

  function setTopics(items) {
    topics.replaceChildren();
    topics.hidden = items.length === 0;
    for (const { label, key } of items) {
      const button = document.createElement('button');
      button.type = 'button';
      button.textContent = label;
      button.dataset.topic = key;
      topics.append(button);
    }
  }

  function showSuggestions(items = suggestions) {
    awaitingResolution = false;
    setTopics(items.map((key) => ({ key, label: topicLabel(key) })).filter(({ label }) => label));
  }

  function showResolutionChoices(next) {
    awaitingResolution = true;
    const items = [{ key: 'resolved', label: text('Sí, quedó resuelto', 'Yes, that solved it') }];
    if (next && topicLabel(next)) items.push({ key: next, label: topicLabel(next) });
    items.push({ key: 'more', label: text('Otra consulta', 'Another question') });
    setTopics(items);
  }

  function findAnswer(query) {
    const comparison = compareProfiles(query);
    if (comparison) {
      lastCatalog = undefined;
      return comparison;
    }

    const priority = ['release-error', 'undo-apps', 'undo-problem', 'shell', 'winget-repair', 'export'];
    const specific = priority.map((key) => byKey.get(key)).find((answer) => answer.match.test(query));
    if (specific) return specific;

    if (lastCatalog) {
      if (matches(query, /^(y )?(como )?(lo )?(deshago|revierto|vuelvo atras|puedo deshacer)$/, /^(and )?(how (do|can) i )?(undo|revert)( it| that)?$/)) return catalogAnswer('catalog-undo');
      if (matches(query, /^(y )?(que )?(riesgo|reinicio|hay que reiniciar|que riesgo tiene)$/, /^(and )?(what (is )?the )?(risk|restart|is it risky|do i need to restart)$/)) return describeEntry(lastCatalog);
      if (lastCatalog.kind === 'profile' && matches(query, /^(y )?(ver |mostrame )?(todos|los ajustes|todos los ajustes)$/, /^(and )?(show (me )?)?(all|the tweaks|all (the )?tweaks)$/)) return describeEntry(lastCatalog, true);
    }

    if (!matches(query, /\b(error\w*|deneg\w*|falla\w*)\b|no (me )?(abre|funciona)/, /\b(error\w*|denied|fail\w*|missing)\b|not (open|start|working)/)) {
      const catalogResult = catalogOverview(query) || findApp(query) || findCatalogEntry(query);
      if (catalogResult) {
        if (catalogResult.diagnostic) lastCatalog = undefined;
        return catalogResult;
      }
    }

    if (lastTopic) {
      if (['install', 'shell', 'zip', 'help'].includes(lastTopic) && matches(query, /^(y )?(como )?(lo )?(descargo|abro sin el comando)$/, /^(and )?(how (do|can) i )?(download it|open it without the command)$/)) return byKey.get('zip');
      if (['apps', 'winget-repair'].includes(lastTopic) && matches(query, /^(y )?no (me )?(aparece|funciona|abre|lo encuentro)$/, /^(and )?(it )?(is missing|is not working|will not open|does not work)$/)) return byKey.get('winget-repair');
      if (['undo', 'undo-one'].includes(lastTopic) && matches(query, /ya estaba activ|sin historial|no hay historial/, /already (enabled|active)|no history|without history/)) return byKey.get('undo-external');
      if (matches(query, /^(y )?(en )?(el )?(10|11)$/, /^(and )?(on )?(windows )?(10|11)$/)) return byKey.get('windows');
      if (matches(query, /^(y )?(como )?(lo )?(deshago|revierto|vuelvo atras)$/, /^(and )?(how (do|can) i )?(undo|revert)( it| that)?$/)) return byKey.get('undo');
      if (matches(query, /^(y )?(hay que )?(reiniciar|cerrar sesion)$/, /^(and )?(do i need to )?(restart|reboot|sign out)$/)) return byKey.get('restart');
      if (['apps', 'winget-repair'].includes(lastTopic) && matches(query, /^(y )?(como )?(lo )?(actualizo|recupero)$/, /^(and )?(how (do|can) i )?(update|repair|recover)( it)?$/)) {
        return byKey.get('winget-repair');
      }
      if (lastTopic === 'help' && matches(query, /\b(cmd|irm|iex|no se reconoce)\b|peg\w+ el comando/, /\b(cmd|irm|iex|not recognized)\b|past\w+ the command/)) return byKey.get('shell');
    }

    if (lastTopic !== 'help' && matches(query, /\b(error\w*|deneg\w*|bloque\w*|falla\w*)\b|no (puedo|me deja|anda|funciona)/, /\b(error\w*|denied|blocked|fail\w*)\b|does not work/) &&
        !/\b(winget|app installer|irm|iex|cmd)\b/.test(query)) return byKey.get('help');
    if (/\bwinget\b/.test(query) && matches(query, /\b(error\w*|falla\w*|falta|no)\b/, /\b(error\w*|fail\w*|missing|not)\b/)) return byKey.get('winget-repair');
    if (matches(query, /\b(apps?|aplicacion\w*|programas?)\b/, /\b(apps?|applications?|programs?)\b/) && matches(query, /\b(winget|instal\w*|actualiz\w*)\b/, /\b(winget|install\w*|updat\w*)\b/)) {
      return byKey.get('apps');
    }
    return localizedAnswers.find((answer) => (lastTopic !== 'help' || answer.key !== 'help') && answer.match.test(query));
  }


  function resolve() {
    awaitingResolution = false;
    if (resolved) {
      append(text('Si te queda otra consulta, podés escribirme acá.', 'You can enter another question here.'));
    } else {
      resolved = true;
      append(text('¡Me alegra que hayas resuelto tu duda! Si te gustó la atención, podés apoyar a Gonix de forma voluntaria a través de estos enlaces.', 'Glad that helped! If you find Gonix useful, you can support the project through these voluntary donation links.'), {
        links: support.map((link) => ({ href: link.href, label: link.textContent.trim().replace(/\s*↗$/, ''), donation: true }))
      });
    }
    setTopics([]);
  }

  function reply(raw, key) {
    append(raw, { from: text('Vos', 'You') });
    const query = normalize(raw);
    const confirmed = matches(query, /^(?:(?:si|gracias) )?(?:me sirvio|me ayudo|ya lo resolvi|ya lo solucione|ya funciona|quedo resuelto|todo claro)(?: muchas gracias| gracias)?$/, /^(?:yes )?(?:that helped|that worked|it works|solved|fixed|all clear)(?: thanks)?$/);
    if (key === 'resolved' || (awaitingResolution && (confirmed || query === text('si', 'yes')))) {
      resolve();
      return;
    }
    if (matches(query, /^(muchas gracias|gracias|perfecto|listo)$/, /^(thank you|thanks|perfect|great)$/)) {
      if (awaitingResolution) {
        append(text('¡De nada! ¿Quedó resuelta tu duda o seguimos revisándola?', 'You’re welcome! Did that solve it, or should we keep troubleshooting?'));
        showResolutionChoices();
      } else {
        append(text('¡De nada! Estoy acá si querés consultar algo más.', 'You’re welcome! You can ask another question here.'));
        showSuggestions();
      }
      return;
    }
    if (key === 'more' || matches(query, /^(no|no me sirvio|tengo otra duda|todavia no)$/, /^(no|not yet|another question|that did not help)$/)) {
      if (lastTopic && lastTopic !== 'intro') {
        const previous = byKey.get(lastTopic);
        const related = previous.choices || [previous.next || 'help'];
        append(text('Contame en qué paso te quedaste o elegí una opción relacionada.', 'Tell me where you got stuck or choose a related topic.'));
        showSuggestions(related);
      } else {
        append(text('Contame qué parte te quedó pendiente o elegí un tema.', 'Tell me what you still need help with or choose a topic.'));
        showSuggestions();
      }
      return;
    }

    if (!key && matches(query, /^(instalar|instalacion|como instalo|como se instala)$/, /^(install|installation|how do i install)$/)) {
      append(text('¿Querés abrir Gonix o instalar un programa desde Gonix?', 'Do you want to run Gonix or install an app through Gonix?'));
      showSuggestions(['install', 'apps']);
      return;
    }

    const answer = key ? catalogAnswer(key) : findAnswer(query);
    if (!answer) {
      if (lastTopic === 'help') {
        append(text('No reconozco ese mensaje. Podés reportarlo en GitHub con el texto exacto, tu versión de Windows y el paso donde ocurrió.', 'I don’t recognize that error. Report it on GitHub with the exact message, your Windows version, and the step where it happened.'), {
          links: [{ href: repo + '/issues', label: text('Reportar el problema', 'Report the issue') }]
        });
        showSuggestions(['shell', 'permissions']);
      } else {
        append(text('No encontré una respuesta para eso en la guía de Gonix. Si apareció un error, contame qué estabas haciendo y copiá el mensaje.', 'I couldn’t find an answer in the Gonix guide. If you saw an error, tell me what you were doing and paste the message.'));
        showSuggestions();
      }
      return;
    }

    lastTopic = answer.key;
    if (answer.key) lastCatalog = undefined;
    resolved = false;
    append(answer.text, { code: answer.code, steps: answer.steps, items: answer.items, links: answer.links || [] });
    if (answer.diagnostic) showSuggestions(answer.choices);
    else showResolutionChoices(answer.next);
  }


  function toggle(open) {
    panel.hidden = !open;
    launch.setAttribute('aria-expanded', String(open));
    if (open) {
      close.focus();
      log.scrollTop = log.scrollHeight;
    } else {
      launch.focus();
    }
  }

  launch.addEventListener('click', () => toggle(panel.hidden));
  close.addEventListener('click', () => toggle(false));
  panel.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') {
      event.preventDefault();
      toggle(false);
    }
  });
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    const question = input.value.trim();
    if (!question) return;
    input.value = '';
    reply(question);
  });
  topics.addEventListener('click', (event) => {
    const button = event.target.closest('button[data-topic]');
    if (!button) return;
    reply(button.textContent, button.dataset.topic);
    input.focus();
  });

  function startConversation() {
    lastCatalog = undefined;
    lastTopic = undefined;
    resolved = false;
    log.replaceChildren();
    append(text('¡Hola! Consultame por un ajuste, perfil o programa de Gonix. También podés pegar el error que te aparece.', 'Hi! Ask about a Gonix tweak, profile, or app. You can also paste an error message.'));
    showSuggestions();
  }

  reset.addEventListener('click', () => {
    startConversation();
    input.focus();
  });
  startConversation();
  launch.hidden = false;
})();
