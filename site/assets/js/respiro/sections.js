// The page's still sections: the features as launcher results, the spring plot, the tagline's
// reveal, the memory bars and the copy button. Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $, $$, still, g, kc, keysHTML, esc } = window.Respiro;

  // Features as launcher results; the keys are Isla's real shortcuts.
  const FEATS = [
    ['glance', 'Glances', 'It rests as a clock. Swipe it for Home, Calendar, Timer, Media, Lyrics, Weather, System, VPN and NixOS, or pull one out as a bubble.', []],
    ['bell', 'Notifications', 'Messages arrive as glances. Answer Slack and WhatsApp inline, or let them wait in Pending.', []],
    ['panel', 'Panel', "Isla's hub: a live strip, every glance as a tile, your apps, tools and tray menus.", ['Super', 'I']],
    ['screens', 'A pill on every screen', 'Each monitor gets its own island, and each shows the keyboard layout when you switch it.', ['Super', 'Space']],
    ['note', 'Spotify', 'Drawn by Isla, with synced lyrics from LRCLIB, playing through spotifyd at about 95 MB.', ['Super', 'S']],
    ['chat', 'Slack and WhatsApp', 'Both live in the pill, huddles included, with an attach picker for files and photos.', ['Super', 'A', '/', 'Super', 'W']],
    ['cal', 'Calendar', 'A countdown from ten minutes, a waiting room, one key to join. Accounts come through GNOME Online Accounts.', ['Super', 'Shift', 'C']],
    ['folder', 'Isla Files', 'Quick Look on Space, search as you type, a shelf, printing over IPP and scanning over eSCL, on a Rust core.', ['Super', 'E']],
    ['shot', 'Capture', 'Screenshots and recordings, then annotate, pick a color or copy the text in them.', ['Print']],
    ['wall', 'Wallpapers and themes', 'Sixteen shaders or a video that pauses when nobody is looking, a light theme and a palette that recolors your apps.', ['Super', 'Shift', 'W']],
    ['toggles', 'Control center', 'Nine quick toggles and pages for sound, network, Bluetooth, power and displays.', ['Super', 'C']],
  ];
  function hl(text, q) {
    if (!q) return esc(text);
    const i = text.toLowerCase().indexOf(q);
    return i < 0
      ? esc(text)
      : esc(text.slice(0, i)) + '<mark>' + esc(text.slice(i, i + q.length)) + '</mark>' + esc(text.slice(i + q.length));
  }
  function buildFeats() {
    const list = $('#flist');
    const inp = $('#fq');
    const empty = $('#fempty');
    const count = $('#fcount');
    const render = () => {
      const q = inp.value.trim().toLowerCase();
      const hits = FEATS.filter(([, t, d, k]) => !q || (t + ' ' + d + ' ' + k.join(' ')).toLowerCase().includes(q));
      list.innerHTML = hits
        .map(
          ([ic, t, d, k]) =>
            `<li><span class="gi">${g(ic)}</span><span class="tx"><b>${hl(t, q)}</b><span>${hl(d, q)}</span></span><span class="ks">${keysHTML(k)}</span></li>`
        )
        .join('');
      count.textContent = q ? `${hits.length} of ${FEATS.length}` : `${FEATS.length} features`;
      empty.hidden = hits.length > 0;
      if (!hits.length) empty.innerHTML = `Nothing matches <b>${esc(inp.value.trim())}</b>. Try Spotify, Files or Capture.`;
    };
    inp.addEventListener('input', render);
    inp.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        inp.value = '';
        render();
      }
    });
    render();
  }

  // The spring plot, from the same engine as the pill.
  function springCurve(resp, damp, T = 1, n = 240) {
    const { k, c } = kc([resp, damp]);
    let x = 0;
    let v = 0;
    let t = 0;
    const pts = [[0, 0]];
    const h = 1 / 960;
    for (let i = 1; i <= n; i++) {
      const tEnd = (i * T) / n;
      while (t < tEnd) {
        const a = -k * (x - 1) - c * v;
        v += a * h;
        x += v * h;
        t += h;
      }
      pts.push([tEnd, x]);
    }
    return pts;
  }
  function buildPlot() {
    const svg = $('#plot');
    const W = 520;
    const H = 180;
    const L = 28;
    const R = 8;
    const Tp = 18;
    const B = 26;
    const sx = (t) => L + t * (W - L - R);
    const sy = (y) => H - B - (y / 1.15) * (H - B - Tp);
    const path = (pts) => pts.map(([t, y], i) => `${i ? 'L' : 'M'}${sx(t).toFixed(1)} ${sy(y).toFixed(1)}`).join('');
    svg.innerHTML =
      `<line class="ax" x1="${L}" y1="${H - B}" x2="${W - R}" y2="${H - B}"/><line class="tg" x1="${L}" y1="${sy(1)}" x2="${W - R}" y2="${sy(1)}"/>` +
      `<text x="${L - 6}" y="${sy(1) + 4}" text-anchor="end">1</text><text x="${L - 6}" y="${H - B + 4}" text-anchor="end">0</text>` +
      [0, 0.25, 0.5, 0.75, 1].map((t) => `<text x="${sx(t)}" y="${H - 6}" text-anchor="middle">${t === 0 ? '0' : t + ' s'}</text>`).join('') +
      `<path class="o" d="${path(springCurve(0.5, 0.72))}"/><path class="c" d="${path(springCurve(0.4, 0.88))}"/>`;
  }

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

  buildFeats();
  buildPlot();
  buildTagline();
  wireCopy();
  watchMem();
})();
