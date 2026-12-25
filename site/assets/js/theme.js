// The theme, before the first paint: ?theme= wins, then the visitor's choice, else Auto, which follows
// the device, live. Loaded as a blocking script in every page's <head> (not an area: build.sh copies it
// as it is). It writes data-theme on <html>, then wires the header's Auto / Light / Dark control. A
// Light or Dark choice is kept in localStorage ("islaos-theme", disclosed on /privacy); Auto keeps nothing.
(function () {
  'use strict';

  const KEY = 'islaos-theme';
  const root = document.documentElement;
  const system = window.matchMedia('(prefers-color-scheme: dark)');
  const fixed = (t) => t === 'light' || t === 'dark';
  const read = (fn) => {
    try {
      return fn();
    } catch {
      return null;
    }
  };

  // The old key was written without an Auto option: drop it.
  read(() => localStorage.removeItem('isla-theme'));
  const param = read(() => new URLSearchParams(location.search).get('theme'));
  const stored = read(() => localStorage.getItem(KEY));
  let choice = [param, stored].find(fixed) || 'auto';
  const resolve = () => (fixed(choice) ? choice : system.matches ? 'dark' : 'light');
  root.dataset.theme = resolve();
  root.classList.add('js');

  // The hero art comes in a light and a dark file, both lazy in the markup so the hidden one waits;
  // the script tag names the active theme's set here, so it still starts loading right away.
  const tag = document.currentScript;
  const srcset = tag && tag.getAttribute(`data-preload-${root.dataset.theme}`);
  if (srcset) {
    const link = document.createElement('link');
    Object.assign(link, { rel: 'preload', as: 'image' });
    link.setAttribute('imagesrcset', srcset);
    link.setAttribute('imagesizes', tag.getAttribute('data-preload-sizes') || '100vw');
    link.setAttribute('fetchpriority', 'high');
    document.head.appendChild(link);
  }

  function paint(theme) {
    root.dataset.theme = theme;
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.content = theme === 'dark' ? '#1e1e1e' : '#eef0f4';
  }

  // A change the visitor can see crossfades, where the browser and the device allow it.
  function apply() {
    const theme = resolve();
    const fx = root.dataset.framebudgetEffects;
    const calm =
      window.matchMedia('(prefers-reduced-motion: reduce)').matches || (fx !== undefined && !fx.includes('entrances'));
    if (theme === root.dataset.theme || calm || !document.startViewTransition || document.hidden) {
      paint(theme);
      return;
    }
    root.classList.add('vt-theme');
    document.startViewTransition(() => paint(theme)).finished.finally(() => root.classList.remove('vt-theme'));
  }

  function check() {
    document.querySelectorAll('input[name="theme"]').forEach((input) => {
      input.checked = input.value === choice;
      input.dispatchEvent(new CustomEvent('seg:sync', { bubbles: true }));
    });
  }

  function choose(next) {
    choice = next;
    read(() => (fixed(next) ? localStorage.setItem(KEY, next) : localStorage.removeItem(KEY)));
    apply();
    window.IslaAnalytics?.track('theme_select', { theme: next });
  }

  system.addEventListener('change', () => choice === 'auto' && apply());
  window.addEventListener('storage', (e) => {
    if (e.key !== KEY) return;
    choice = fixed(e.newValue) ? e.newValue : 'auto';
    apply();
    check();
  });
  document.addEventListener('DOMContentLoaded', () => {
    paint(root.dataset.theme);
    check();
    document.addEventListener('change', (e) => e.target.name === 'theme' && choose(e.target.value));
  });
})();
