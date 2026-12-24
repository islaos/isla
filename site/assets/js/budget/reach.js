// Which sections of the landing page visitors reach: one `section_view` each per page view, when the
// section's top passes the middle of the window. Only the page with a hero has them.
import { track } from './analytics.js';

export function watchSections() {
  if (!('IntersectionObserver' in window) || !document.querySelector('main .hero')) return;
  const io = new IntersectionObserver(
    (entries) =>
      entries
        .filter((e) => e.isIntersecting)
        .forEach((e) => {
          io.unobserve(e.target);
          track('section_view', { section: e.target.id });
        }),
    { rootMargin: '0px 0px -50% 0px' },
  );
  document.querySelectorAll('main section[id]:not(.hero)').forEach((section) => io.observe(section));
}

// The first click into the running demo: the page only sees its own window lose focus to the frame.
export function watchDemo() {
  let used = false;
  window.addEventListener('blur', () => {
    if (used || !document.activeElement?.matches('#try-desk iframe')) return;
    used = true;
    track('demo_use');
  });
}
