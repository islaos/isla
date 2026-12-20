// The page's still sections: the tagline's reveal, the memory bars and the copy button. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $, $$, still, esc } = window.Respiro;

  // The tagline's words light up in reading order.
  function buildTagline() {
    const p = $('#tagline');
    const words = p.textContent.trim().split(/\s+/);
    p.innerHTML = words.map((w) => `<span class="w">${esc(w)}</span>`).join(' ');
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

  function wireCopy() {
    const b = $('#copy');
    b.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText($('#snippet').innerText);
        b.textContent = 'Copied';
      } catch {
        b.textContent = 'Select the text to copy';
      }
      setTimeout(() => {
        b.textContent = 'Copy';
      }, 1800);
    });
  }

  buildTagline();
  wireCopy();
  watchMem();
})();
