// window.Spy: which section of a page's in-page links is being read, for the docs contents and the apps chips.
(function () {
  'use strict';

  // `mark(link, byKey)` gets the current link, or null above the first section.
  window.Spy = function (links, mark) {
    const sections = links.map((a) => document.getElementById(a.hash.slice(1)));
    // The link last followed holds until the reader scrolls: a short last section never reaches the top.
    let pinned = links.find((a) => a.hash === location.hash) || null;
    let current;
    let queued = false;

    function read() {
      const end = innerHeight + scrollY >= document.documentElement.scrollHeight - 2;
      const passed = sections.filter((s) => s.getBoundingClientRect().top <= innerHeight * 0.35).length;
      return links[end ? links.length - 1 : passed - 1] || null;
    }

    function update(byKey) {
      queued = false;
      const next = pinned || read();
      if (next === current) return;
      current = next;
      mark(next, byKey);
    }

    const release = () => (pinned = null);
    // A scrollbar drag or the browser's find sends none of those: a pin whose section left the screen is stale.
    function stale() {
      const box = pinned && sections[links.indexOf(pinned)].getBoundingClientRect();
      if (box && (box.bottom < 0 || box.top > innerHeight)) release();
    }
    ['wheel', 'touchstart', 'pointerdown', 'keydown'].forEach((type) =>
      addEventListener(type, release, { passive: true }),
    );
    links.forEach((a) =>
      a.addEventListener('click', (e) => {
        pinned = a;
        update(e.detail === 0);
      }),
    );
    addEventListener(
      'scroll',
      () => {
        if (!queued) requestAnimationFrame(() => (stale(), update(false)));
        queued = true;
      },
      { passive: true },
    );
    update(false);
  };
})();
