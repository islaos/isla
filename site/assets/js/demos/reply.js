// Replying from the pill: the island's own springs between a message banner, the composer, the sent
// check and the clock. The views are the <template data-s> of partials/demos/reply.html.
(function () {
  'use strict';

  const { Island, used } = window.Respiro;
  const box = document.querySelector('[data-demo="reply"]');
  const host = box.querySelector('.isl');
  const again = box.querySelector('[data-again]');
  const status = box.querySelector('[role="status"]');
  let island;
  let timer = 0;

  function states() {
    const width = Math.min(430, box.querySelector('.scr').clientWidth - 40);
    return Object.fromEntries(
      [...box.querySelectorAll('template[data-s]')].map((t) => {
        const w = Number(t.dataset.w) || width;
        return [t.dataset.s, { w, h: Number(t.dataset.h), r: Number(t.dataset.r), html: t.innerHTML }];
      }),
    );
  }

  // Set when the pill had the focus, whose views take it away as they leave.
  let held = false;

  function go(id, focus) {
    clearTimeout(timer);
    held = held || host.contains(document.activeElement);
    island.set(id);
    again.hidden = id !== 'rest';
    status.textContent = host.querySelector(`.isl-c[data-s="${id}"] [data-say]`)?.textContent || '';
    if (focus) host.querySelector(`.isl-c[data-s="${id}"] ${focus}`)?.focus({ preventScroll: true });
    if (id === 'rest' && held && document.activeElement === document.body) again.focus({ preventScroll: true });
    if (id === 'rest' || id === 'banner' || id === 'write') held = false;
    if (id === 'sent' || id === 'read') timer = setTimeout(() => go('rest'), 1600);
  }

  function build() {
    island = new Island(host, states());
    island.set('banner', true);
    host.querySelector('form').addEventListener('submit', (e) => {
      e.preventDefault();
      go('sending');
      timer = setTimeout(() => go('sent'), 800);
    });
  }

  host.addEventListener('click', (e) => {
    const to = e.target.closest('[data-go]');
    if (!to) return;
    used('reply');
    go(to.dataset.go, to.dataset.go === 'write' ? 'input' : '[data-go="write"]');
  });
  host.addEventListener(
    'keydown',
    (e) => e.key === 'Escape' && island.state === 'write' && go('banner', '[data-go="write"]'),
  );
  again.addEventListener('click', () => {
    host.querySelector('input').value = host.querySelector('input').defaultValue;
    go('banner', '[data-go="write"]');
  });
  build();
})();
