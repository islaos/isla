// Scroll reveal for [data-reveal] (motion/reveal.css). Only what starts below the fold is ever hidden,
// so a first screen, a no-JS visit and reduced motion see the page as it is. Each element plays once;
// those arriving together step in --stagger apart, at most three steps.
(function () {
  'use strict';

  if (window.Motion.still() || !('IntersectionObserver' in window)) return;
  const items = [...document.querySelectorAll('[data-reveal]')].filter(
    (el) => el.getBoundingClientRect().top > innerHeight,
  );
  if (!items.length) return;

  const show = (el, step) => {
    el.style.setProperty('--rv-i', Math.min(step, 3));
    el.classList.add('rv-in');
    io.unobserve(el);
    // Hand transform and transition back to the element once it has arrived.
    el.addEventListener('transitionend', (e) => e.target === el && el.classList.remove('rv', 'rv-in'));
  };
  const io = new IntersectionObserver(
    (entries) => entries.filter((e) => e.isIntersecting).forEach((e, step) => show(e.target, step)),
    { rootMargin: '0px 0px -4% 0px' },
  );
  items.forEach((el) => {
    el.classList.add('rv');
    io.observe(el);
  });
  const all = () => items.forEach((el) => el.classList.remove('rv', 'rv-in'));
  addEventListener('beforeprint', all);
  document.addEventListener('focusin', (e) => e.target.closest('.rv')?.classList.remove('rv', 'rv-in'));
})();
