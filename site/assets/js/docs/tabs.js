// The docs page's tabs: each [data-tabs] shows its tab list and one panel at a time. Without this script every panel stays visible.
(function () {
  'use strict';

  document.querySelectorAll('[data-tabs]').forEach((box) => {
    const list = box.querySelector('[role="tablist"]');
    const tabs = [...list.querySelectorAll('[role="tab"]')];
    const panels = tabs.map((t) => document.getElementById(t.getAttribute('aria-controls')));
    const show = (i, focus) => {
      tabs.forEach((t, n) => {
        t.setAttribute('aria-selected', String(n === i));
        t.tabIndex = n === i ? 0 : -1;
        panels[n].hidden = n !== i;
      });
      if (focus) tabs[i].focus();
    };
    list.hidden = false;
    box.dataset.on = '';
    tabs.forEach((t, i) => {
      t.addEventListener('click', () => show(i));
      t.addEventListener('keydown', (e) => {
        const rtl = document.dir === 'rtl';
        const step = { ArrowRight: rtl ? -1 : 1, ArrowLeft: rtl ? 1 : -1 }[e.key];
        if (step) show((i + step + tabs.length) % tabs.length, true);
        else if (e.key === 'Home') show(0, true);
        else if (e.key === 'End') show(tabs.length - 1, true);
        else return;
        e.preventDefault();
      });
    });
    show(0);
  });
})();
