// Page-to-page view transitions, loaded blocking in <head> (before the first render, so `pagereveal`
// is heard). CSS turns them on (motion/pages.css); this skips them where framebudget holds the page
// still, and keeps a shared element out of the transition when it is off screen or the writing
// direction flips between the two pages.
(function () {
  'use strict';

  const root = document.documentElement;
  const SHARED = '.top .brand, main h1, .fixisl';

  function still() {
    const fx = root.dataset.framebudgetEffects;
    return fx !== undefined && !fx.split(/\s+/).includes('entrances');
  }
  const rtl = (url) => /^\/ar(\/|$)/.test(new URL(url, location.href).pathname);

  // The leaving title takes another name, so it does not pair with the arriving one.
  function release(transition) {
    const title = transition && document.querySelector('main h1');
    if (!title || title.style.viewTransitionName || title.closest('.hero')) return;
    title.style.viewTransitionName = 'vt-title-out';
    transition.finished.finally(() => (title.style.viewTransitionName = ''));
  }

  function prepare(transition, other) {
    if (!transition) return;
    if (still()) {
      transition.skipTransition();
      return;
    }
    const flips = other && rtl(other) !== rtl(location.href);
    const touched = [...document.querySelectorAll(SHARED)].filter((el) => {
      const box = el.getBoundingClientRect();
      return flips || box.bottom < 0 || box.top > innerHeight;
    });
    touched.forEach((el) => (el.style.viewTransitionName = 'none'));
    transition.finished.finally(() => touched.forEach((el) => (el.style.viewTransitionName = '')));
  }

  addEventListener('pageswap', (e) => {
    prepare(e.viewTransition, e.activation && e.activation.entry.url);
    release(e.viewTransition);
  });
  addEventListener('pagereveal', (e) => {
    const from = window.navigation && navigation.activation && navigation.activation.from;
    prepare(e.viewTransition, from && from.url);
  });
})();
