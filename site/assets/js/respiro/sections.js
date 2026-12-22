// The page's still sections: the tagline's reveal, and the memory bars. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $, $$, still, esc } = window.Respiro;

  // The tagline's words light up in reading order.
  function buildTagline() {
    const p = $('#tagline');
    const text = p.textContent.trim();
    // Chinese and Japanese set no spaces between words: the browser's segmenter finds them.
    const spaced = !/^(zh|ja)/.test(window.I18N.lang) || !window.Intl?.Segmenter;
    const words = spaced
      ? text.split(/\s+/)
      : [...new Intl.Segmenter(window.I18N.lang, { granularity: 'word' }).segment(text)].map((s) => s.segment);
    p.innerHTML = words.map((w) => `<span class="w">${esc(w)}</span>`).join(spaced ? ' ' : '');
    if (still()) {
      $$('.w', p).forEach((w) => w.classList.add('lit'));
      return;
    }
    const io = new IntersectionObserver(
      (es) =>
        es.forEach((e) => {
          if (e.isIntersecting) {
            e.target.classList.add('lit');
            io.unobserve(e.target);
          }
        }),
      { rootMargin: '0px 0px -38% 0px' }
    );
    $$('.w', p).forEach((w) => io.observe(w));
  }

  // The memory bars fill once when seen.
  function watchMem() {
    const io = new IntersectionObserver(
      (es) =>
        es.forEach((e) => {
          if (e.isIntersecting) {
            e.target.classList.add('seen');
            io.disconnect();
          }
        }),
      { threshold: 0.4 }
    );
    io.observe($('#mem'));
  }

  buildTagline();
  watchMem();
})();
