// The theme, before the first paint: ?theme= wins, then the visitor's stored choice, then the system.
// Loaded as a blocking script in both pages' <head> (not an area: build.sh copies it as it is), it
// writes data-theme on <html> so the first frame already has the right colors and art. Then it wires
// the header's toggle (#theme), which stores the choice in localStorage ("isla-theme", disclosed on
// /privacy), and follows the system while the visitor has not picked.
(function () {
  'use strict';

  const root = document.documentElement;
  const ok = (t) => t === 'light' || t === 'dark';
  const system = window.matchMedia('(prefers-color-scheme: dark)');

  let theme = null;
  let source = 'system';
  try {
    theme = new URLSearchParams(location.search).get('theme');
  } catch {
    theme = null;
  }
  if (ok(theme)) source = 'param';
  else {
    try {
      theme = localStorage.getItem('isla-theme');
    } catch {
      theme = null;
    }
    if (ok(theme)) source = 'stored';
  }
  if (!ok(theme)) theme = system.matches ? 'dark' : 'light';
  root.dataset.theme = theme;
  root.classList.add('js');

  // The hero art comes in a light and a dark file, both lazy in the markup so the hidden one waits;
  // the script tag names the active theme's set here, so it still starts loading right away.
  const tag = document.currentScript;
  const srcset = tag && tag.getAttribute(`data-preload-${theme}`);
  if (srcset) {
    const link = document.createElement('link');
    link.rel = 'preload';
    link.as = 'image';
    link.setAttribute('imagesrcset', srcset);
    link.setAttribute('imagesizes', tag.getAttribute('data-preload-sizes') || '100vw');
    link.setAttribute('fetchpriority', 'high');
    document.head.appendChild(link);
  }

  function apply(t) {
    root.dataset.theme = t;
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.content = t === 'dark' ? '#1e1e1e' : '#eef0f4';
    const toggle = document.getElementById('theme');
    if (toggle) toggle.setAttribute('aria-label', t === 'dark' ? toggle.dataset.labelLight : toggle.dataset.labelDark);
  }

  system.addEventListener('change', (event) => {
    if (source === 'system') apply(event.matches ? 'dark' : 'light');
  });

  document.addEventListener('DOMContentLoaded', () => {
    apply(root.dataset.theme);
    const toggle = document.getElementById('theme');
    if (!toggle) return;
    toggle.addEventListener('click', () => {
      const next = root.dataset.theme === 'dark' ? 'light' : 'dark';
      try {
        localStorage.setItem('isla-theme', next);
      } catch {
        // Private mode or blocked storage: the choice lasts for this page only.
      }
      source = 'stored';
      apply(next);
    });
  });
})();
