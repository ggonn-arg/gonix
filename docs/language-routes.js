'use strict';

(() => {
  // Legacy URLs have a fixed, same-origin destination. Only the query and fragment travel.
  const legacy = document.querySelector('[data-legacy-destination]');
  if (legacy) {
    const destination = new URL(legacy.href);
    if (destination.origin !== location.origin || destination.pathname === location.pathname) return;
    destination.search = location.search;
    destination.hash = location.hash;
    location.replace(destination.href);
    return;
  }

  const selector = document.querySelector('.language a[hreflang]');
  if (!selector) return;

  const destination = new URL(selector.href);
  const guideAnchors = [
    ['requirements', 'requisitos'], ['install', 'instalar'], ['first-steps', 'primeros-pasos'],
    ['history', 'historial'], ['security', 'seguridad'], ['scan', 'analisis'], ['help', 'ayuda']
  ];
  const isGuide = /\/(?:guide|guia)\/$/.test(destination.pathname);
  const pageAnchors = selector.dataset?.sharedAnchors?.split(' ') ?? [];
  const shared = new Set(['contenido', 'instalar', 'funciones', 'github-stats', 'perfiles', 'historial', 'mantenimiento', 'catalogo', 'preguntas', 'apoyar', 'winget', 'capturas', 'analytics-consent']);

  function updateLanguageLink() {
    const fragment = location.hash.slice(1);
    const pair = isGuide && guideAnchors.find((anchors) => anchors.includes(fragment));
    const translated = pair ? pair[selector.hreflang === 'en' ? 0 : 1] : (shared.has(fragment) || pageAnchors.includes(fragment)) ? fragment : '';
    destination.hash = translated && document.getElementById(fragment) ? translated : '';
    selector.href = destination.href;
  }

  updateLanguageLink();
  window.addEventListener('hashchange', updateLanguageLink);
})();
