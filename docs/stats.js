'use strict';

(() => {
  const grid = document.getElementById('github-stats');
  if (!grid) return;

  const api = 'https://api.github.com/repos/ggonn-arg/gonix';
  const repository = 'https://github.com/ggonn-arg/gonix';
  const cacheKey = 'gonix-public-stats-v2';
  const cacheLifetime = 30 * 60 * 1000;
  const english = document.documentElement.lang === 'en';
  const countFormat = new Intl.NumberFormat(english ? 'en' : 'es-AR');
  const status = document.getElementById('stats-status');
  const updated = document.getElementById('stats-updated');
  const isCount = value => Number.isSafeInteger(value) && value >= 0;
  const isStableTag = value => typeof value === 'string' && /^v\d+\.\d+\.\d+$/.test(value);

  function readCache() {
    try {
      const data = JSON.parse(localStorage.getItem(cacheKey));
      if (data && typeof data === 'object' && !Array.isArray(data)) return data;
    } catch { /* Continue without stored data. */ }
    return {};
  }

  const cache = readCache();

  async function request(url) {
    if (Number.isFinite(cache.retryAt) && cache.retryAt > Date.now()) throw new Error('GitHub retry delayed');
    const response = await fetch(url, { credentials: 'omit', signal: AbortSignal.timeout(8000) });
    if (response.status === 403 || response.status === 429) {
      const now = Date.now();
      const retryAfter = response.headers.get('Retry-After');
      const retryTime = /^\d+$/.test(retryAfter ?? '') ? now + Number(retryAfter) * 1000 : Date.parse(retryAfter);
      const resetTime = response.headers.get('X-RateLimit-Remaining') === '0'
        ? Number(response.headers.get('X-RateLimit-Reset')) * 1000 : 0;
      const previousRetry = Number.isFinite(cache.retryAt) ? cache.retryAt : 0;
      cache.retryAt = Math.max(previousRetry, retryTime || 0, resetTime || 0, now + 60_000);
    }
    if (!response.ok) throw new Error(`GitHub HTTP ${response.status}`);
    return { data: await response.json(), next: response.headers.get('Link')?.match(/<([^>]+)>\s*;\s*rel="next"/i)?.[1] };
  }

  async function getDownloads() {
    const pages = new Set();
    const counter = createGonixDownloadCounter();
    let url = `${api}/releases?per_page=100`;

    while (url) {
      const page = new URL(url);
      const validPath = page.pathname === new URL(`${api}/releases`).pathname || /^\/repositories\/\d+\/releases$/.test(page.pathname);
      if (page.origin !== 'https://api.github.com' || !validPath || pages.has(page.href)) throw new Error('Invalid release pagination');
      pages.add(page.href);
      const { data, next } = await request(page.href);
      counter.add(data);
      url = next;
    }
    return counter.result();
  }

  function display(id, value) {
    const field = document.getElementById(id);
    if (typeof value === 'string') {
      const link = document.createElement('a');
      link.href = `${repository}/releases/tag/${encodeURIComponent(value)}`;
      link.textContent = value;
      field.replaceChildren(link);
    } else {
      field.textContent = countFormat.format(value);
    }
    field.setAttribute('data-value', '');
  }

  const sources = {
    downloads: {
      load: getDownloads,
      valid: value => value && isCount(value.standard) && isCount(value.winget) && isCount(value.total) && value.standard + value.winget === value.total,
      show: value => {
        display('stats-downloads', value.total);
        document.getElementById('stats-breakdown').textContent = 'ZIP: ' + countFormat.format(value.standard) + ' · WinGet: ' + countFormat.format(value.winget);
      }
    },
    repo: {
      load: async () => {
        const { data } = await request(api);
        return { stars: data.stargazers_count, forks: data.forks_count };
      },
      valid: value => value && isCount(value.stars) && isCount(value.forks),
      show: ({ stars, forks }) => { display('stats-stars', stars); display('stats-forks', forks); }
    },
    version: {
      load: async () => (await request(`${api}/releases/latest`)).data.tag_name,
      valid: isStableTag,
      show: value => {
        display('stats-version', value);
        const hero = document.querySelector('[data-current-release]');
        if (hero) hero.textContent = value;
      }
    }
  };

  async function refresh() {
    grid.setAttribute('aria-busy', 'true');
    status.textContent = english ? 'Loading statistics…' : 'Consultando estadísticas…';
    const updates = await Promise.all(Object.entries(sources).map(async ([key, source]) => {
      const saved = cache[key];
      const age = Date.now() - saved?.time;
      const usable = Number.isFinite(age) && age >= 0 && source.valid(saved.value);
      if (usable) source.show(saved.value);
      if (usable && age < cacheLifetime) return 'current';

      try {
        const value = await source.load();
        if (!source.valid(value)) throw new Error('Invalid statistics');
        cache[key] = { value, time: Date.now() };
        source.show(value);
        return 'current';
      } catch {
        return usable ? 'stale' : 'missing';
      }
    }));
    try { localStorage.setItem(cacheKey, JSON.stringify(cache)); } catch { /* Storage may be disabled. */ }
    grid.setAttribute('aria-busy', 'false');
    const notices = [];
    if (updates.includes('stale')) notices.push(english ? 'Saved data may be out of date.' : 'Los datos guardados pueden estar desactualizados.');
    if (updates.includes('missing')) notices.push(english ? 'Some GitHub statistics could not be loaded.' : 'Hay estadísticas de GitHub que no se pudieron cargar.');
    status.textContent = notices.join(' ');
    const timestamps = Object.entries(sources).filter(([key, source]) =>
      Number.isFinite(cache[key]?.time) && cache[key].time <= Date.now() && source.valid(cache[key].value))
      .map(([key]) => cache[key].time);
    if (timestamps.length) {
      const oldest = new Date(Math.min(...timestamps));
      updated.dateTime = oldest.toISOString();
      updated.textContent = (english ? 'Oldest reading: ' : 'Consulta más antigua: ') +
        new Intl.DateTimeFormat(english ? 'en' : 'es-AR', { dateStyle: 'medium', timeStyle: 'short' }).format(oldest);
      updated.hidden = false;
    }
  }

  void refresh();
})();
