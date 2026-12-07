'use strict';

const catalog = window.gonixChatCatalog;
if (catalog) {
  const search = document.getElementById('catalog-search');
  const risk = document.getElementById('catalog-risk');
  const list = document.getElementById('catalog-results');
  const count = document.getElementById('catalog-count');
  const normalize = (value) => value.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase();

  document.getElementById('catalog-filters').hidden = false;
  document.getElementById('catalog-totals').textContent =
    `${catalog.tweaks.length} ajustes, ${catalog.profiles.length} perfiles y ${catalog.apps.length} aplicaciones`;

  function renderCatalog() {
    const query = normalize(search.value.trim());
    const matches = catalog.tweaks.filter((tweak) =>
      (!risk.value || tweak.riesgo === risk.value) &&
      normalize([tweak.id, tweak.nombre, tweak.descripcion, tweak.categoria].join(' ')).includes(query));
    list.replaceChildren(...matches.map((tweak) => {
      const item = document.createElement('li');
      const disclosure = document.createElement('details');
      const summary = document.createElement('summary');
      const description = document.createElement('p');
      const meta = document.createElement('p');
      summary.textContent = tweak.nombre;
      description.textContent = tweak.descripcion;
      meta.textContent = `${tweak.categoria} · riesgo ${tweak.riesgo}` +
        (tweak.requiere ? ` · requiere ${tweak.requiere}` : '');
      disclosure.append(summary, description, meta);
      item.append(disclosure);
      return item;
    }));
    count.textContent = matches.length === 1 ? '1 ajuste' : `${matches.length} ajustes`;
  }

  search.addEventListener('input', renderCatalog);
  risk.addEventListener('change', renderCatalog);
  renderCatalog();
}

const copy = document.getElementById('copy');
const command = document.getElementById('command');
const status = document.getElementById('copy-status');
let copyTimer;

copy.hidden = false;
copy.addEventListener('click', async () => {
  clearTimeout(copyTimer);
  try {
    await navigator.clipboard.writeText(command.textContent);
    copy.dataset.copied = '';
    copy.firstChild.nodeValue = 'Copiado ';
    status.textContent = 'Comando copiado al portapapeles.';
  } catch {
    const selection = window.getSelection();
    if (selection) {
      const range = document.createRange();
      range.selectNodeContents(command);
      selection.removeAllRanges();
      selection.addRange(range);
    }
    delete copy.dataset.copied;
    copy.firstChild.nodeValue = 'Copiar comando ';
    status.textContent = 'Copiá el comando seleccionado manualmente.';
  }
  copyTimer = setTimeout(() => {
    delete copy.dataset.copied;
    copy.firstChild.nodeValue = 'Copiar comando ';
  }, 1800);
});

if ('IntersectionObserver' in window && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
  const observer = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      entry.target.classList.add('in-view');
      observer.unobserve(entry.target);
    }
  }, { threshold: .13 });
  document.querySelectorAll('.reveal').forEach((element) => observer.observe(element));
}

const profileSwitch = document.querySelector('.profile-switch');
const profileDetail = document.getElementById('profile-detail');
const profileScreen = document.querySelector('[data-screen="perfiles"]');
const profileTitle = profileScreen.querySelector('strong');
const profileItems = [...profileScreen.querySelectorAll('li')];
const detailsByProfile = {
  gaming: {
    summary: profileDetail.textContent,
    items: ['Modo Juego activado', 'Grabación en segundo plano desactivada', 'Menos procesos de Edge']
  },
  oficina: {
    summary: 'Oficina muestra las extensiones de archivo y limita los procesos de Edge en segundo plano.',
    items: ['Extensiones de archivo visibles', 'Menos procesos de Edge', 'Historial de actividad desactivado']
  },
  notebook: {
    summary: 'Notebook limita algunas apps en segundo plano y conserva la hibernación.',
    items: ['Apps en segundo plano limitadas', 'Hibernación sin cambios', 'Plan de energía sin cambios']
  }
};

profileSwitch.hidden = false;
profileSwitch.addEventListener('click', (event) => {
  const selected = event.target.closest('button[data-profile]');
  if (!selected || selected.getAttribute('aria-pressed') === 'true') return;
  const profile = selected.dataset.profile;
  for (const button of profileSwitch.querySelectorAll('button')) {
    button.setAttribute('aria-pressed', String(button === selected));
  }
  const detail = detailsByProfile[profile];
  profileDetail.textContent = detail.summary;
  profileTitle.textContent = selected.textContent;
  profileItems.forEach((item, index) => { item.textContent = detail.items[index]; });
});

const featureTabs = document.querySelector('.story-nav');
const tabs = [...featureTabs.querySelectorAll('[role="tab"]')];
const panels = tabs.map((tab) => document.getElementById(tab.getAttribute('aria-controls')));
const screens = [...document.querySelectorAll('[data-screen]')];
let selectedTab = 0;

function selectFeature(index) {
  selectedTab = index;
  tabs.forEach((tab, position) => {
    const active = position === index;
    tab.setAttribute('aria-selected', String(active));
    tab.tabIndex = active ? 0 : -1;
    panels[position].hidden = !active;
  });
  for (const screen of screens) screen.hidden = screen.dataset.screen !== panels[index].id;
}

function selectHashFeature() {
  const index = panels.findIndex((panel) => '#' + panel.id === location.hash);
  if (index !== -1) selectFeature(index);
  return index;
}

panels.forEach((panel, index) => {
  panel.setAttribute('role', 'tabpanel');
  panel.setAttribute('aria-labelledby', tabs[index].id);
  panel.tabIndex = 0;
});
if (selectHashFeature() === -1) selectFeature(0);
featureTabs.hidden = false;

featureTabs.addEventListener('click', (event) => {
  const index = tabs.indexOf(event.target.closest('[role="tab"]'));
  if (index !== -1) selectFeature(index);
});

featureTabs.addEventListener('keydown', (event) => {
  const positions = {
    ArrowRight: (selectedTab + 1) % tabs.length,
    ArrowLeft: (selectedTab + tabs.length - 1) % tabs.length,
    Home: 0,
    End: tabs.length - 1
  };
  if (!Object.hasOwn(positions, event.key)) return;
  event.preventDefault();
  const index = positions[event.key];
  selectFeature(index);
  tabs[index].focus();
});

window.addEventListener('hashchange', selectHashFeature);

const readingLine = document.querySelector('.reading-line');
const pageScene = document.querySelector('.page-scene');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
let scrollFrame;

function updateBackground() {
  scrollFrame = undefined;
  const max = document.documentElement.scrollHeight - window.innerHeight;
  const progress = !reducedMotion.matches && max > 0
    ? Math.max(0, Math.min(1, window.scrollY / max))
    : 0;
  readingLine.style.setProperty('--progress', progress);

  const behindContent = reducedMotion.matches ? .6 : Math.min(1, Math.max(0, (window.scrollY / window.innerHeight - .36) * 1.6));
  pageScene.style.setProperty('--field-light', 1 - behindContent * .36);
  pageScene.style.setProperty('--field-x', (-progress * 10) + 'vw');
  pageScene.style.setProperty('--field-y', (Math.sin(progress * Math.PI) * 16) + 'vh');
}

function scheduleBackgroundUpdate() {
  if (scrollFrame === undefined) scrollFrame = requestAnimationFrame(updateBackground);
}



window.addEventListener('scroll', scheduleBackgroundUpdate, { passive: true });
window.addEventListener('resize', scheduleBackgroundUpdate);
reducedMotion.addEventListener('change', scheduleBackgroundUpdate);
updateBackground();
