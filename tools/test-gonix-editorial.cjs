'use strict';
// Offline regression checks for the entire published bilingual URL set.
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const { readFileSync, readdirSync, existsSync, statSync } = require('node:fs');
const { join, resolve, sep } = require('node:path');
const { languages, articles } = require('./gonix-guides-content.cjs');
const { mode: adsMode } = require('./gonix-ads-config.cjs');
const articlePaths = new Set(articles.flatMap(a => [languages.en.library + a.en.slug + '/', languages.es.library + a.es.slug + '/']));
const root = resolve(__dirname, '..', 'docs');
const base = 'https://ggonn-arg.github.io/gonix/';
const read = file => readFileSync(join(root, file), 'utf8');
const pairs = [['', 'es/'], ['guide/', 'es/guia/'], ['privacy/', 'es/privacidad/'],
  [languages.en.library, languages.es.library],
  ...articles.map(a => [languages.en.library + a.en.slug + '/', languages.es.library + a.es.slug + '/'])];
const expected = pairs.flat().map(route => base + route);
const xml = read('sitemap.xml');
const locs = [...xml.matchAll(/<loc>([^<]+)<\/loc>/g)].map(m => m[1]);
assert.deepEqual(locs.sort(), expected.slice().sort(), 'Complete sitemap URL set');
const titles = new Set(), descriptions = new Set();
const meta = (html, name) => html.match(new RegExp('<meta name="' + name + '" content="([^"]+)"'))?.[1];
const noAds = /googlesyndication|adsbygoogle|googleadservices|doubleclick\.net|fundingchoicesmessages/i;
for (const [en, es] of pairs) {
  for (const route of [en, es]) {
    const html = read(route + 'index.html');
    const url = base + route;
    assert.ok(html.includes('<link rel="canonical" href="' + url + '">'), url);
    assert.equal([...html.matchAll(/<h1\b/g)].length, 1, url + ': one H1');
    const title = html.match(/<title>([^<]+)<\/title>/)?.[1];
    const description = meta(html, 'description');
    assert.ok(title && description && !titles.has(title) && !descriptions.has(description), url + ': unique metadata');
    titles.add(title); descriptions.add(description);
    const block = xml.split('<url>').find(s => s.includes('<loc>' + url + '</loc>'));
    for (const [lang, target] of [['en', en], ['es', es], ['x-default', en]]) {
      const attr = 'hreflang="' + lang + '" href="' + base + target + '"';
      assert.ok(html.includes(attr) && block.includes(attr), url + ': ' + lang);
    }
    for (const name of ['og:title', 'og:description', 'og:image', 'og:image:alt', 'og:locale:alternate']) {
      assert.ok(html.includes('property="' + name + '"'), url + ': ' + name);
    }
    const adTag = articlePaths.has(route) && adsMode !== 'off';
    assert.equal(html.includes('http-equiv="Content-Security-Policy"'), !adTag, url + ': CSP scope');
    assert.equal([...html.matchAll(/src="[^"]*gonix-ads\.js"/g)].length, adTag ? 1 : 0, url + ': ad loader scope');
    assert.equal(html.includes('data-ads-mode="' + adsMode + '"'), adTag, url + ': ad mode');
    assert.equal(html.includes('id="gonix-ad-placement"'), adTag && adsMode === 'live', url + ': manual placement scope');
    for (const [, data] of html.matchAll(/<script type="application\/ld\+json">([^<]+)<\/script>/g)) {
      JSON.parse(data);
      if (!adTag) assert.ok(html.includes('sha256-' + createHash('sha256').update(data).digest('base64')), url + ': JSON-LD CSP hash');
    }
    assert.doesNotMatch(html, noAds, url + ': advertising not enabled');
  }
}
function htmlFiles(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap(e => e.isDirectory() ? htmlFiles(join(dir, e.name)) : e.name === 'index.html' ? [join(dir, e.name)] : []);
}
let refs = 0, generatedLauncher = 0;
const all = htmlFiles(root);
for (const file of all) {
  const route = file.slice(root.length + 1).split(sep).join('/').replace(/index\.html$/, '');
  const html = readFileSync(file, 'utf8');
  const ids = [...html.matchAll(/\sid="([^"]+)"/g)].map(m => m[1]);
  assert.equal(ids.length, new Set(ids).size, route + ': duplicate ID');
  for (const [img] of html.matchAll(/<img\b[^>]*>/g)) assert.match(img, /\balt="[^"]*"/, route + ': missing alt');
  const values = [...html.matchAll(/\s(?:href|src)="([^"]+)"/g)].map(m => m[1]);
  for (const [, list] of html.matchAll(/\ssrcset="([^"]+)"/g)) values.push(...list.split(',').map(v => v.trim().split(/\s+/)[0]));
  for (const value of values) {
    const target = new URL(value.replaceAll('&amp;', '&'), base + route);
    if (!target.href.startsWith(base)) continue;
    refs++;
    const relative = decodeURIComponent(target.pathname.slice(new URL(base).pathname.length));
    if (relative === 'win.txt') { generatedLauncher++; continue; }
    let path = resolve(root, relative || '.');
    assert.ok(path === root || path.startsWith(root + sep), route + ': outside docs');
    if (existsSync(path) && statSync(path).isDirectory()) path = join(path, 'index.html');
    assert.ok(existsSync(path), route + ': missing ' + value);
    if (target.hash && path.endsWith('.html')) assert.ok(readFileSync(path, 'utf8').includes('id="' + decodeURIComponent(target.hash.slice(1)) + '"'), route + ': missing fragment ' + value);
  }
}
console.log(`Verified ${expected.length} canonical URLs, ${all.length} HTML pages, ${refs} local references (${generatedLauncher} generated launcher references), unique metadata, CSP scope and hashes.`);
