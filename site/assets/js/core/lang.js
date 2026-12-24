// The header's popovers (the language picker and the overflow menu): close on a click elsewhere and on Escape.
(function () {
  'use strict';

  document.querySelectorAll('.lang-menu a[hreflang]').forEach((a) => {
    a.addEventListener('click', () => window.Motion.track('language_select', { language: a.hreflang }));
  });
  const menus = [...document.querySelectorAll('details.pop')];
  document.addEventListener('click', (e) => {
    menus.forEach((m) => {
      if (m.open && !m.contains(e.target)) m.open = false;
    });
  });
  menus.forEach((m) =>
    m.addEventListener('keydown', (e) => {
      if (e.key !== 'Escape' || !m.open) return;
      m.open = false;
      m.querySelector('summary').focus();
    }),
  );
})();
