// Page helpers shared by every page script, published as window.IslaSite.
(function () {
  'use strict';

  const { Island } = window.Isla;
  const $ = (sel, root) => (root || document).querySelector(sel);
  const $$ = (sel, root) => Array.from((root || document).querySelectorAll(sel));

  const now = () => {
    const d = new Date();
    return String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
  };
  const today = () => new Date().toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' });

  const wait = (ms) => new Promise((r) => setTimeout(r, ms));

  // Fits an island into its container: never wider than the room it has,
  // and never below `min` (0.4 unless a state is wider than a phone allows).
  function fitScale(container, widest, max, min) {
    const room = container.clientWidth - 16;
    return Math.max(min || 0.4, Math.min(max, room / (widest + 18)));
  }

  // Every stage refit on resize, and every island remeasured once the fonts
  // load. The hero island is the first in `islands`.
  const stages = [];
  const islands = [];
  function stageIsland(id, widest, opts) {
    const host = document.getElementById(id);
    const stage = host.closest('.stage');
    const island = new Island(host, Object.assign({ scale: 1 }, opts));
    const fit = () => {
      const s = fitScale(stage, widest, 1, opts && opts.min);
      stage.style.setProperty('--s', s.toFixed(3));
      island.setScale(s);
      island.settle();
    };
    stages.push(fit);
    islands.push(island);
    return { island, stage, fit };
  }
  function onceVisible(el, fn, margin) {
    const io = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) {
          io.disconnect();
          fn();
        }
      },
      { rootMargin: margin || '0px 0px -30% 0px' }
    );
    io.observe(el);
  }

  window.IslaSite = { $, $$, now, today, wait, stages, islands, stageIsland, onceVisible };
})();
