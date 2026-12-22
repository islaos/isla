// The docs page's table of contents: marks the section in view with aria-current, and scrolls to a section a tab hides.
(function () {
  'use strict';

  const links = [...document.querySelectorAll('.toc a')];
  const sections = links.map((a) => document.querySelector(a.getAttribute('href')));
  // Fades the edge of the phone strip that has more chips beyond it, whichever side that is.
  const strip = document.querySelector('.toc ol');
  const fade = () => {
    const box = strip.getBoundingClientRect();
    const ends = [strip.firstElementChild, strip.lastElementChild].map((li) => li.getBoundingClientRect());
    strip.classList.toggle('fade-left', Math.min(...ends.map((r) => r.left)) < box.left - 1);
    strip.classList.toggle('fade-right', Math.max(...ends.map((r) => r.right)) > box.right + 1);
  };
  strip.addEventListener('scroll', () => requestAnimationFrame(fade), { passive: true });
  window.addEventListener('resize', fade);
  if (document.fonts) document.fonts.ready.then(fade);
  fade();

  if (!('IntersectionObserver' in window)) return;

  let current = null;
  const mark = (id) => {
    if (id === current) return;
    current = id;
    links.forEach((a) => {
      if (a.getAttribute('href') === `#${id}`) {
        a.setAttribute('aria-current', 'true');
        // On a phone the contents are a strip that scrolls sideways: keep the current chip in sight.
        const box = a.closest('ol');
        // Measured from the boxes, so it holds in right-to-left too.
        const off = a.getBoundingClientRect().left - box.getBoundingClientRect().left;
        if (box.scrollWidth > box.clientWidth) box.scrollBy({ left: off - (box.clientWidth - a.offsetWidth) / 2, behavior: 'smooth' });
      } else a.removeAttribute('aria-current');
    });
  };
  const seen = new Set();
  const io = new IntersectionObserver(
    (entries) => {
      entries.forEach((e) => (e.isIntersecting ? seen.add(e.target.id) : seen.delete(e.target.id)));
      const first = sections.find((s) => seen.has(s.id));
      if (first) mark(first.id);
    },
    { rootMargin: '-96px 0px -60% 0px' },
  );
  sections.forEach((s) => io.observe(s));
})();
