'use strict';
// Simulated DOM only; no network access, no ad impressions or live CMP requests.
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');
const source = readFileSync(join(__dirname, '../docs/gonix-ads.js'), 'utf8');
function simulate(mode, url, { hasSlot = true, repeat = false } = {}) {
  const tags = [], slots = [], queue = [];
  const placement = { hidden: true, append: element => slots.push(element) };
  const window = { adsbygoogle: queue };
  const document = {
    currentScript: { dataset: { adsMode: mode } },
    head: { append: element => tags.push(element) },
    getElementById: id => id === 'gonix-ad-placement' && hasSlot ? placement : tags.find(tag => tag.id === id) || null,
    createElement: type => ({ type, dataset: {} })
  };
  const location = new URL(url);
  const run = () => runInNewContext(source, { window, document, location });
  run(); if (repeat) run();
  return { tags, slots, queue, placement };
}
const base = 'https://ggonn-arg.github.io';
const en = base + '/gonix/guides/verify-download-sha256/';
const es = base + '/gonix/es/guias/verificar-descarga-sha256/index.html';
for (const mode of ['off', 'review', 'live', 'invalid']) {
  for (const url of ['http://127.0.0.1:4173/gonix/guides/test/', 'http://localhost:4173/gonix/guides/test/', 'https://example.com/gonix/guides/test/', base+'/', base+'/gonix/', base+'/gonix/es/', base+'/gonix/guide/', base+'/gonix/privacy/', base+'/gonix/guides/', base+'/gonix/es/guias/', base+'/gonix/en/guide/', base+'/gonix/guides/test/more/']) {
    const r = simulate(mode, url);
    assert.equal(r.tags.length + r.slots.length + r.queue.length, 0, `${mode} ${url}`);
    assert.equal(r.placement.hidden, true);
  }
}
for (const url of [en, es]) {
  for (const mode of ['off', 'review', 'live']) {
    const r = simulate(mode, url, { repeat: true });
    assert.equal(r.tags.length, mode === 'off' ? 0 : 1);
    assert.equal(r.slots.length, mode === 'live' ? 1 : 0);
    assert.equal(r.queue.length, mode === 'live' ? 1 : 0);
    assert.equal(r.placement.hidden, mode !== 'live');
    if (r.tags.length) {
      assert.equal(r.tags[0].src, 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-8497484963386778');
      assert.equal(r.tags[0].crossOrigin, 'anonymous');
      assert.equal(r.tags[0].async, true);
    }
    if (r.slots.length) {
      assert.equal(r.slots[0].className, 'adsbygoogle');
      assert.equal(r.slots[0].dataset.adClient, 'ca-pub-8497484963386778');
      assert.equal(r.slots[0].dataset.adSlot, '7798393990');
      assert.equal(r.slots[0].dataset.adFormat, 'auto');
      assert.equal(r.slots[0].dataset.fullWidthResponsive, 'true');
    }
  }
}
assert.equal(simulate('live', en, { hasSlot: false }).tags.length, 0);
console.log('Verified offline advertising modes, production-only scope, official identifiers and one manual slot; no network requests.');
