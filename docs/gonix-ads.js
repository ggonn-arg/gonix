'use strict';
(() => {
  // Never load AdSense in local previews, forks, the portfolio, or non-editorial routes.
  if (location.origin !== 'https://ggonn-arg.github.io' ||
      !/^\/gonix\/(?:guides|es\/guias)\/[a-z0-9]+(?:-[a-z0-9]+)*\/(?:index\.html)?$/.test(location.pathname)) return;
  const mode = document.currentScript?.dataset.adsMode;
  if (mode !== 'review' && mode !== 'live') return;
  if (document.getElementById('gonix-google-ad-tag')) return;
  const container = document.getElementById('gonix-ad-placement');
  if (mode === 'live' && !container) return;
  const tag = document.createElement('script');
  tag.id = 'gonix-google-ad-tag';
  tag.async = true;
  tag.crossOrigin = 'anonymous';
  tag.src = 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-8497484963386778';
  // Published Google Privacy & messaging messages are deployed by this tag.
  // AdSense uses Google's CMP signals; accepting local Analytics is not ad consent.
  document.head.append(tag);
  if (mode !== 'live') return;
  const slot = document.createElement('ins');
  slot.className = 'adsbygoogle';
  slot.dataset.adClient = 'ca-pub-8497484963386778';
  slot.dataset.adSlot = '7798393990';
  slot.dataset.adFormat = 'auto';
  slot.dataset.fullWidthResponsive = 'true';
  container.append(slot);
  container.hidden = false;
  // The Google tag handles consent and ad eligibility. Never refresh or retry the slot.
  try { (window.adsbygoogle = window.adsbygoogle || []).push({}); }
  catch { container.hidden = true; }
})();
