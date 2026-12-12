'use strict';
(() => {
  const id = 'G-PS2YXBN0FN';
  const key = 'gonix-analytics-consent';
  if (location.hostname !== 'ggonn-arg.github.io') return;
  const panel = document.getElementById('analytics-consent');
  const settings = document.getElementById('analytics-settings');
  const accept = document.getElementById('analytics-accept');
  const reject = document.getElementById('analytics-reject');
  if (!panel || !settings || !accept || !reject) return;
  const read = () => { try { return localStorage.getItem(key); } catch { return null; } };
  const save = value => { try { localStorage.setItem(key, value); } catch {} };
  let consent = read();
  let loaded = false;

  function showPreferences(show) {
    panel.hidden = !show;
    settings.setAttribute('aria-expanded', String(show));
  }

  function campaign() {
    const query = new URLSearchParams(location.search);
    const source = query.get('utm_source');
    const medium = query.get('utm_medium');
    const name = query.get('utm_campaign');
    if (!['hackernews', 'reddit', 'alternativeto', 'devto', 'github', 'sourceforge'].includes(source) ||
        !['community', 'referral'].includes(medium) || !/^gonix-(?:guide|release-v\d{1,4}\.\d{1,4}\.\d{1,4})$/i.test(name ?? '')) return {};
    return { campaign_source: source, campaign_medium: medium, campaign_name: name };
  }

  function start() {
    if (loaded) return;
    loaded = true;
    window['ga-disable-' + id] = false;
    window.dataLayer = window.dataLayer || [];
    window.gtag = function () { window.dataLayer.push(arguments); };
    gtag('consent', 'default', {analytics_storage:'granted', ad_storage:'denied', ad_user_data:'denied', ad_personalization:'denied'});
    gtag('js', new Date());
    gtag('config', id, {
      allow_google_signals: false,
      allow_ad_personalization_signals: false,
      page_location: location.origin + location.pathname,
      ...campaign()
    });
    const script = document.createElement('script');
    script.async = true;
    script.src = 'https://www.googletagmanager.com/gtag/js?id=' + id;
    document.head.append(script);
    document.addEventListener('click', event => {
      if (consent !== 'yes' || !(event.target instanceof Element)) return;
      const link = event.target.closest('a');
      if (event.target.closest('#copy')) gtag('event','copy_install_command');
      if (event.target.closest('[data-copy-source="winget-install"]')) gtag('event','copy_winget_install_command');
      if (link && link.href === 'https://github.com/ggonn-arg/gonix/releases/latest') gtag('event','download_link_click');
      if (link && link.matches('[data-sourceforge]')) gtag('event','sourceforge_files_click');
      if (link && link.matches('[data-track-doc]')) gtag('event','documentation_link_click');
      if (link && link.closest('.language') && link.hreflang) gtag('event','language_link_click', { language: link.hreflang });
      if (link && link.matches('[data-chat-support]')) gtag('event','donation_link_click');
    });
  }
  function choose(yes) {
    consent = yes ? 'yes' : 'no';
    save(consent);
    showPreferences(false);
    settings.focus();
    if (yes) {
      start();
    } else if (loaded) {
      window['ga-disable-' + id] = true;
      gtag('consent','update',{analytics_storage:'denied'});
      try {
        for (const entry of document.cookie.split(';')) {
          const name = entry.split('=')[0].trim();
          if (/^_ga(?:_|$)/.test(name)) for (const domain of ['', '; domain=' + location.hostname]) document.cookie = name + '=; Max-Age=0; path=/' + domain;
        }
      } catch {
        // Some browsers deny cookie access even after the visitor changes consent.
      }
      location.reload();
    }
  }
  settings.hidden = false;
  settings.addEventListener('click', () => showPreferences(panel.hidden));
  accept.addEventListener('click', () => choose(true));
  reject.addEventListener('click', () => choose(false));
  if (consent === 'yes') start();
  else if (consent !== 'no') showPreferences(true);
})();
