'use strict';

(() => {
  const gallery = document.getElementById('capturas');
  const dialog = gallery?.querySelector('.gallery-dialog');
  if (typeof dialog?.showModal !== 'function') return;

  const items = [...gallery.querySelectorAll('.screenshot-link')];
  const stage = dialog.querySelector('.gallery-stage');
  const image = stage.querySelector('img');
  const caption = dialog.querySelector('.gallery-caption');
  const count = dialog.querySelector('.gallery-count');
  const original = dialog.querySelector('.gallery-original');
  const zoom = dialog.querySelector('.gallery-zoom');
  let opener;
  let selected = 0;

  function setZoom(expanded) {
    stage.classList.toggle('gallery-expanded', expanded);
    zoom.setAttribute('aria-pressed', String(expanded));
    stage.scrollTo(0, 0);
  }

  function show(index) {
    selected = (index + items.length) % items.length;
    const link = items[selected];
    const thumbnail = link.querySelector('img');
    image.alt = thumbnail.alt;
    image.height = Number(thumbnail.getAttribute('height'));
    image.width = Number(thumbnail.getAttribute('width'));
    image.src = link.href;
    original.href = link.href;
    caption.textContent = link.closest('figure').querySelector('figcaption').textContent;
    count.textContent = `${selected + 1} / ${items.length}`;
    setZoom(false);
  }

  for (const [index, link] of items.entries()) {
    link.addEventListener('click', (event) => {
      if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      opener = link;
      show(index);
      dialog.showModal();
    });
  }

  dialog.querySelector('.gallery-close').addEventListener('click', () => dialog.close());
  dialog.querySelector('.gallery-prev').addEventListener('click', () => show(selected - 1));
  dialog.querySelector('.gallery-next').addEventListener('click', () => show(selected + 1));
  zoom.addEventListener('click', () => setZoom(zoom.getAttribute('aria-pressed') !== 'true'));
  dialog.addEventListener('keydown', (event) => {
    if (event.target === stage && stage.classList.contains('gallery-expanded')) return;
    if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') {
      event.preventDefault();
      show(selected + (event.key === 'ArrowLeft' ? -1 : 1));
    }
  });
  dialog.addEventListener('close', () => opener?.focus({ preventScroll: true }));
})();
