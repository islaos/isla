// The window switcher: Tab and Shift Tab move the ring through the windows by recency, releasing Alt
// switches. The buttons stand in for the keys, and arrows work on a focused window.
(function () {
  'use strict';

  const { used } = window.Respiro;
  const box = document.querySelector('[data-demo="switcher"]');
  const tiles = [...box.querySelectorAll('.sw-tile')];
  const ring = box.querySelector('.sw-ring');
  const title = box.querySelector('[data-title]');
  const panel = box.querySelector('.sw-panel');
  const front = box.querySelector('.sw-front');
  const status = box.querySelector('[role="status"]');
  let at = 1;

  function select(i, instant) {
    at = (i + tiles.length) % tiles.length;
    const tile = tiles[at];
    ring.classList.toggle('jump', Boolean(instant));
    Object.assign(ring.style, {
      width: `${tile.offsetWidth}px`,
      height: `${tile.offsetHeight}px`,
      transform: `translate(${tile.offsetLeft}px, ${tile.offsetTop}px)`,
    });
    tiles.forEach((t, n) => t.setAttribute('aria-pressed', String(n === at)));
    title.textContent = tile.textContent.trim();
  }

  function open() {
    panel.classList.remove('away');
    status.textContent = '';
  }
  function release() {
    panel.classList.add('away');
    front.dataset.win = tiles[at].dataset.win;
    front.dataset.name = tiles[at].textContent.trim();
    status.textContent = box.dataset.done.replace('{name}', tiles[at].textContent.trim());
  }

  box.querySelectorAll('[data-step]').forEach((b) =>
    b.addEventListener('click', (e) => {
      open();
      select(at + Number(b.dataset.step), e.detail === 0);
      used('switcher');
    }),
  );
  box.querySelector('[data-release]').addEventListener('click', () => {
    release();
    used('switcher');
  });
  tiles.forEach((t, i) => {
    t.addEventListener('click', () => {
      select(i);
      used('switcher');
    });
    t.addEventListener('keydown', (e) => {
      const by = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
      if (!by) return;
      e.preventDefault();
      select(i + by, true);
      tiles[at].focus();
    });
  });
  new ResizeObserver(() => select(at, true)).observe(panel);
})();
