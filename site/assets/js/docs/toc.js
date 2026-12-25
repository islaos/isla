// The docs contents: aria-current and a sliding mark on the section being read; on a phone the current chip stays in sight.
(function () {
  'use strict';

  const links = [...document.querySelectorAll('.toc a')];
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

  // Wide screens: one bar slides beside the list. It is 1px tall, stretched to the link's height.
  const nav = document.querySelector('.toc nav');
  const bar = nav.appendChild(Object.assign(document.createElement('span'), { className: 'toc-mark' }));
  bar.setAttribute('aria-hidden', 'true');
  let current = null;
  const place = (jump) => {
    bar.classList.toggle('jump', jump);
    bar.hidden = !current;
    if (current) bar.style.transform = `translateY(${current.offsetTop}px) scaleY(${current.offsetHeight})`;
  };
  new ResizeObserver(() => place(true)).observe(nav);

  // On a phone the contents are a strip that scrolls sideways.
  const center = (a, byKey) => {
    if (strip.scrollWidth <= strip.clientWidth) return;
    // Measured from the boxes, so it holds in right-to-left too.
    const off = a.getBoundingClientRect().left - strip.getBoundingClientRect().left;
    strip.scrollBy({
      left: off - (strip.clientWidth - a.offsetWidth) / 2,
      behavior: byKey || window.Motion.still() ? 'instant' : 'smooth',
    });
  };

  window.Spy(links, (on, byKey) => {
    const first = !current;
    current = on;
    links.forEach((a) => (a === on ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current')));
    place(byKey || first);
    if (on) center(on, byKey);
  });
})();
