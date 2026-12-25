// Tabs (ui/tabs.css), the ARIA tabs pattern: each [data-tabs="name"] shows its tab list and one panel.
// Arrows (mirrored right to left), Home and End move and select; keyboard changes are instant. A click
// slides the new panel in from its side and eases the height. A link into a hidden panel opens it.
// Without this script the list stays hidden and every panel shows, under its own heading.
(function () {
  'use strict';

  const M = window.Motion;
  const rtl = () => document.documentElement.dir === 'rtl';

  // The one height animation on the site: the block below follows the new panel instead of jumping.
  function ease(wrap, panel, from, side) {
    const to = wrap.offsetHeight;
    const timing = { duration: 280, easing: M.token('--ease-drawer') };
    panel.animate(
      [
        { opacity: 0, transform: `translateX(${side * 12}px)` },
        { opacity: 1, transform: 'none' },
      ],
      timing,
    );
    if (Math.abs(to - from) > innerHeight * 1.5) return null;
    wrap.classList.add('moving');
    const run = wrap.animate([{ height: `${from}px` }, { height: `${to}px` }], timing);
    run.onfinish = () => wrap.classList.remove('moving');
    return run;
  }

  function setup(box) {
    const list = box.querySelector('[role="tablist"]');
    const tabs = [...list.querySelectorAll('[role="tab"]')];
    const panels = tabs.map((t) => document.getElementById(t.getAttribute('aria-controls')));
    const wrap = box.querySelector('.tab-panels');
    let current = 0;
    let run = null;

    function show(i, animate) {
      const from = wrap.offsetHeight;
      const side = Math.sign(i - current) * (rtl() ? -1 : 1);
      run?.cancel();
      wrap.classList.remove('moving');
      tabs.forEach((t, n) => {
        t.setAttribute('aria-selected', String(n === i));
        t.tabIndex = n === i ? 0 : -1;
        panels[n].hidden = n !== i;
      });
      run = animate && side && !M.still() ? ease(wrap, panels[i], from, side) : null;
      current = i;
    }

    function pick(i, byKey) {
      if (byKey) tabs[i].focus();
      if (i === current) return;
      show(i, !byKey);
      M.track('tab_select', { tab_group: box.dataset.tabs, tab: tabs[i].dataset.tab });
    }

    function onKey(e, i) {
      const step = { ArrowRight: rtl() ? -1 : 1, ArrowLeft: rtl() ? 1 : -1 }[e.key];
      const to = step ? (i + step + tabs.length) % tabs.length : { Home: 0, End: tabs.length - 1 }[e.key];
      if (to === undefined) return;
      e.preventDefault();
      pick(to, true);
    }

    function reveal() {
      const target = document.getElementById(decodeURIComponent(location.hash.slice(1)));
      if (!target) return;
      const at = panels.findIndex((p) => p.contains(target));
      if (at < 0 || at === current) return;
      show(at, false);
      target.scrollIntoView();
    }

    list.hidden = false;
    box.dataset.on = '';
    tabs.forEach((t, i) => {
      // detail is 0 for a click made with Enter or Space: instant, like the arrows.
      t.addEventListener('click', (e) => pick(i, e.detail === 0));
      t.addEventListener('keydown', (e) => onKey(e, i));
    });
    show(0, false);
    reveal();
    addEventListener('hashchange', reveal);
  }

  document.querySelectorAll('[data-tabs]').forEach(setup);
})();
