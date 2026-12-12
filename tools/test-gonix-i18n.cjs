'use strict';

const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const { existsSync, readFileSync, readdirSync } = require('node:fs');
const { join } = require('node:path');
const { Script, runInNewContext } = require('node:vm');

const docs = join(__dirname, '..', 'docs');
const origin = 'https://ggonn-arg.github.io';
const base = '/gonix/';
const enEs = [['', 'es/'], ['guide/', 'es/guia/'], ['privacy/', 'es/privacidad/']];
const aliases = [['en/', ''], ['en/guide/', 'guide/'], ['en/privacy/', 'privacy/'], ['guia/', 'es/guia/'], ['privacidad/', 'es/privacidad/']];
const read = (file) => readFileSync(join(docs, file), 'utf8');
const pageAt = (route) => read(route + 'index.html');
const address = (route) => origin + base + route;
const canonical = (html) => html.match(/<link rel="canonical" href="([^"]+)">/)[1];
const routesScript = read('language-routes.js');
const noAds = /googlesyndication|adsbygoogle|googleadservices|doubleclick\.net|fundingchoicesmessages/i;

function assertAssets(html, route) {
  const urls = [...html.matchAll(/(?<![\w-])(?:href|src)="([^"]+)"/g)].map((m) => m[1]);
  for (const [, value] of html.matchAll(/\bsrcset="([^"]+)"/g)) {
    urls.push(...value.split(',').map((part) => part.trim().split(/\s+/)[0]));
  }
  for (const url of urls) {
    const target = new URL(url, address(route));
    if (target.origin !== origin || !target.pathname.startsWith(base)) continue;
    const relative = decodeURIComponent(target.pathname.slice(base.length));
    if (relative === 'win.txt') continue;
    const name = relative + (target.pathname.endsWith('/') ? 'index.html' : '');
    assert.ok(existsSync(join(docs, name)), route + ': ' + url);
    if (target.hash && name.endsWith('.html')) {
      assert.ok(read(name).includes('id="' + decodeURIComponent(target.hash.slice(1)) + '"'), route + ': ' + url);
    }
  }
}

const sitemap = read('sitemap.xml').replace(/<!-- Guides: generated -->[\s\S]*?<!-- Guides: end -->/, '');
assert.deepEqual([...sitemap.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1]).sort(), enEs.flat().map(address).sort());
for (const [en, es] of enEs) {
  const englishPage = pageAt(en);
  const spanishPage = pageAt(es);
  for (const [tag, pattern] of [
    ['headings', /<h[12]\b/g], ['question details', /<details\b/g], ['gallery items', /class="screenshot-link"/g],
    ['consent options', /id="analytics-(?:accept|reject)"/g]
  ]) {
    assert.equal([...englishPage.matchAll(pattern)].length, [...spanishPage.matchAll(pattern)].length, en + ': ' + tag);
  }
  for (const [route, partner, lang] of [[en, es, 'en'], [es, en, 'es-AR']]) {
    const html = pageAt(route);
    const xml = sitemap.split('<url>').find((item) => item.includes('<loc>' + address(route) + '</loc>'));
    const csp = html.match(/Content-Security-Policy" content="([^"]+)"/)[1];
    const selector = html.match(/class="language"[\s\S]*?<a href="([^"]+)"/)[1];
    const data = html.match(/<script type="application\/ld\+json">([^<]+)<\/script>/)[1];
    assert.equal(canonical(html), address(route));
    assert.equal(new URL(selector, address(route)).href, address(partner));
    assert.ok(html.includes('<html lang="' + lang + '">'));
    for (const [language, url] of [['en', address(en)], ['es', address(es)], ['x-default', address(en)]]) {
      assert.ok(html.includes('hreflang="' + language + '" href="' + url + '"'));
      assert.ok(xml.includes('hreflang="' + language + '" href="' + url + '"'));
    }
    for (const field of ['title', 'description', 'image']) {
      assert.ok(html.includes('property="og:' + field + '"') && html.includes('name="twitter:' + field + '"'));
    }
    assert.match(html, /<title>[^<]+<\/title>/);
    assert.match(html, /<meta name="description" content="[^"]+"/);
    assert.ok(html.includes('property="og:url" content="' + address(route) + '"'));
    assert.equal(JSON.parse(data).url, address(route));
    assert.equal(JSON.parse(data).inLanguage, lang);
    assert.ok(csp.includes('sha256-' + createHash('sha256').update(data).digest('base64')));
    assert.doesNotMatch(csp, /unsafe-inline|unsafe-eval/);
    assert.doesNotMatch(html, noAds);
    const home = en === '';
    assert.equal([...html.matchAll(/name="google-adsense-account"/g)].length, home ? 1 : 0);
    if (home) {
      assert.match(html, /name="google-site-verification"/);
      assert.match(html, /name="google-adsense-account" content="ca-pub-8497484963386778"/);
      assert.ok(html.includes('https://ggonn-arg.github.io/privacy.html#' + (lang === 'en' ? 'english' : 'spanish')));
      const gallery = [...html.matchAll(/class="screenshot-link" href="([^"]+)">\s*(<img[^>]+>)/g)];
      assert.equal(gallery.length, 20);
      for (const [, , image] of gallery) assert.match(image, /\balt="[^"]+"/);
      assert.match(html, /class="pill download-cta"/);
      assert.match(html, /data-sourceforge/);
      assert.match(html, /id="winget"/);
    }
    assertAssets(html, route);
  }
}

for (const [alias, target] of aliases) {
  const html = pageAt(alias);
  const visible = html.match(/data-legacy-destination href="([^"]+)">[^<]+<\/a>/)[1];
  const fallback = html.match(/<noscript><meta http-equiv="refresh" content="0; url=([^"]+)"/)[1];
  assert.equal(canonical(html), address(target));
  assert.equal(new URL(visible, address(alias)).href, address(target));
  assert.equal(new URL(fallback, address(alias)).href, address(target));
  assert.equal([...html.matchAll(/<script\b/g)].length, 1);
  assert.doesNotMatch(html, /analytics\.js|hreflang|adsense|googletagmanager|connect-src|unsafe-inline/);
  assert.doesNotMatch(html, noAds);
  assertAssets(html, alias);
  assert.ok(!sitemap.includes('<loc>' + address(alias) + '</loc>'));
  const location = new URL(address(alias) + '?utm_source=github&next=https%3A%2F%2Fexample.org%2F#contenido');
  let redirected;
  location.replace = (url) => { redirected = url; };
  runInNewContext(routesScript, {
    URL, location, document: { querySelector: () => ({ href: new URL(visible, location).href }) }
  });
  assert.equal(redirected, address(target) + location.search + location.hash);
}

for (const destination of ['https://example.org/', address('en/')]) {
  const location = new URL(address('en/'));
  location.replace = () => assert.fail('Invalid redirect target');
  runInNewContext(routesScript, { URL, location, document: { querySelector: () => ({ href: destination }) } });
}

for (const [route, from, to] of [
  ['', 'capturas', 'capturas'], ['es/', 'winget', 'winget'], ['', 'historial', 'historial'],
  ['guide/', 'requirements', 'requisitos'], ['es/guia/', 'seguridad', 'security'],
  ['privacy/', 'analytics-consent', 'analytics-consent'], ['es/privacidad/', 'contenido', 'contenido']
]) {
  const location = new URL(address(route) + '#' + from);
  const pair = enEs.find((entry) => entry.includes(route));
  const partner = pair.find((other) => other !== route);
  const selector = { href: address(partner), hreflang: partner === pair[0] ? 'en' : 'es' };
  const callbacks = {};
  runInNewContext(routesScript, {
    URL, location, window: { addEventListener: (name, action) => { callbacks[name] = action; } },
    document: {
      querySelector: (query) => query === '.language a[hreflang]' ? selector : null,
      getElementById: (id) => pageAt(route).includes('id="' + id + '"')
    }
  });
  assert.equal(selector.href, address(partner) + '#' + to);
  assert.ok(pageAt(partner).includes('id="' + to + '"'));
  location.hash = '#unknown';
  callbacks.hashchange();
  assert.equal(selector.href, address(partner));
}

class Element {
  constructor() {
    this.children = [];
    this.events = {};
    this.attrs = {};
    this.dataset = {};
  }
  addEventListener(name, handler) { this.events[name] = handler; }
  setAttribute(key, value) { this.attrs[key] = value; }
  getAttribute(key) { return this.attrs[key]; }
  append(...nodes) { this.children.push(...nodes); }
  replaceChildren() { this.children = []; }
  focus() { this.focused = true; }
  scrollTo() {}
}

function checkChat(english) {
  const elements = Object.fromEntries(['#command', '#gonix-chat', '.chat-launch', '.chat-close', '.chat-reset', '.chat-log', '.chat-topics', 'form', 'input'].map((id) => [id, new Element()]));
  elements['#command'].textContent = 'irm https://ggonn-arg.github.io/gonix/win.txt | iex';
  elements['#gonix-chat'].querySelector = (id) => elements[id];
  elements.form.querySelector = (id) => elements[id];
  const document = {
    documentElement: { lang: english ? 'en' : 'es-AR' },
    getElementById: (id) => elements['#' + id],
    querySelector: (id) => elements[id],
    querySelectorAll: () => [],
    createElement: () => new Element()
  };
  const sandbox = { document, window: {} };
  const catalogFile = english ? 'chat-catalog.js' : 'es/chat-catalog.js';
  runInNewContext(read(catalogFile), sandbox);
  if (english) runInNewContext(read('en/help-content.js'), sandbox);
  const catalog = sandbox.window.gonixChatCatalog;
  assert.deepEqual([catalog.tweaks.length, catalog.profiles.length, catalog.apps.length], [45, 6, 55]);
  const code = read('chat.js');
  if (english) {
    const questions = [...code.split('const localizedAnswers')[0].matchAll(/\bkey: '([^']+)', label:/g)].map((m) => m[1]);
    assert.equal(questions.length, 32);
    assert.deepEqual(Object.keys(sandbox.window.gonixEnglishHelp).sort(), questions.sort());
  }
  runInNewContext(code, sandbox);
  for (const [name, id] of [['WhatsApp', 'WhatsApp.WhatsApp'], ['DaVinci Resolve', 'BlackmagicDesign.DaVinciResolve']]) {
    elements.input.value = (english ? 'How do I install ' : 'Cómo instalo ') + name;
    elements.form.events.submit({ preventDefault() {} });
    const response = elements['.chat-log'].children.at(-1);
    assert.match(response.children[1].textContent, /v1\.1\.0/);
    assert.match(response.children[1].textContent, english ? /still available/ : /sigue disponible/);
    assert.ok(response.children.some((child) => child.children[0]?.textContent === 'winget show --id ' + id + ' --exact --source winget'));
    assert.ok(response.children.some((child) => child.children[0]?.href?.endsWith('/blob/' + catalog.release.commit + '/tweaks/apps.json')));
  }
}
checkChat(true);
checkChat(false);

const image = new Element();
const stage = new Element();
stage.querySelector = () => image;
stage.classList = { toggle() {}, contains: () => false };
const parts = Object.fromEntries(['.gallery-caption', '.gallery-count', '.gallery-original', '.gallery-zoom', '.gallery-close', '.gallery-prev', '.gallery-next'].map((key) => [key, new Element()]));
parts['.gallery-stage'] = stage;
const dialog = new Element();
dialog.querySelector = (key) => parts[key];
dialog.showModal = () => { dialog.open = true; };
dialog.close = () => { dialog.open = false; dialog.events.close(); };
const shots = [0, 1].map((i) => {
  const link = new Element();
  const thumbnail = new Element();
  thumbnail.alt = 'Screenshot ' + i;
  thumbnail.setAttribute('height', '100');
  thumbnail.setAttribute('width', '100');
  link.href = 'image-' + i + '.webp';
  link.querySelector = () => thumbnail;
  link.closest = () => ({ querySelector: () => ({ textContent: thumbnail.alt }) });
  return link;
});
runInNewContext(read('gallery.js'), {
  document: { getElementById: () => ({ querySelector: () => dialog, querySelectorAll: () => shots }) }
});
shots[0].events.click({ preventDefault() {} });
assert.equal(dialog.open, true);
parts['.gallery-next'].events.click();
assert.equal(image.src, shots[1].href);
assert.equal(parts['.gallery-count'].textContent, '2 / 2');
parts['.gallery-close'].events.click();
assert.equal(shots[0].focused, true);

const analytics = Object.fromEntries(['consent', 'settings', 'accept', 'reject'].map((part) => ['analytics-' + part, new Element()]));
const storage = new Map();
const location = new URL(address(''));
location.reload = () => { location.reloaded = true; };
const window = {};
const document = {
  getElementById: (id) => analytics[id],
  createElement: () => new Element(),
  addEventListener() {},
  head: new Element(),
  cookie: ''
};
runInNewContext(read('analytics.js'), {
  URLSearchParams, location, window, document, Element, localStorage: {
    getItem: (key) => storage.get(key), setItem: (key, value) => storage.set(key, value)
  },
  gtag: (...args) => window.gtag(...args)
});
assert.equal(document.head.children.length, 0);
analytics['analytics-accept'].events.click();
assert.equal(document.head.children.length, 1);
assert.match(document.head.children[0].src, /^https:\/\/www\.googletagmanager\.com\/gtag\/js/);
assert.doesNotMatch(document.head.children[0].src, noAds);
assert.equal(window.dataLayer[0][2].ad_storage, 'denied');
analytics['analytics-reject'].events.click();
assert.equal(storage.get('gonix-analytics-consent'), 'no');
assert.equal(location.reloaded, true);

for (const file of readdirSync(docs, { recursive: true }).filter((file) => file.endsWith('.js'))) {
  new Script(read(file), { filename: file });
}
console.log('Verified 6 canonical pages, 5 aliases, bilingual SEO, assets, catalog, chat, gallery and simulated consent.');
