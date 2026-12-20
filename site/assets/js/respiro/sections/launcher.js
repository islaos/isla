// The features as launcher results, filtered as you type; the keys are Isla's real shortcuts.
// Runs after island.js (window.Respiro).
(function () {
  'use strict';

  const { $, g, keysHTML, esc } = window.Respiro;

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

  buildFeats();
})();
