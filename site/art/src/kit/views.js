// Brand kit for the artwork, part 3: the pill and its content for each shell state the artwork shows.
// Extends window.Isla. Sizes are 1x shell units; hydrate.js scales them.
(function () {
  'use strict';

  const { S, f, pillPath } = window.Isla;

  // Glyph codepoints from the shell's Nerd Font subset (island/glyphs.js).
  const G = {
    magnify: '\u{F0349}',
    music: '\u{F0387}',
    pause: '\u{F03E4}',
    next: '\u{F04AD}',
    prev: '\u{F04AE}',
    spotify: '\u{F04C7}',
    shuffle: '\u{F049D}',
    repeat: '\u{F0456}',
    heart: '\u{F02D5}',
    enter: '\u{F0311}',
  };
  const g = (name, cls = '') => `<i class="ig ${cls}" aria-hidden="true">${G[name]}</i>`;
  // Where the app tiles live, relative to the artwork page.
  const cfg = { iconBase: '../../assets/img/icons/' };

  function pillShape(w, h, r, s = S.shoulder) {
    const W = f(w + 2 * s);
    return `<svg class="pl-shape" width="${W}" height="${f(h)}" viewBox="0 0 ${W} ${f(h)}" aria-hidden="true"><path d="${pillPath(w, h, r, s)}"/></svg>`;
  }
  // A pill at 1x shell units with its content. st = {w, h, r}.
  function pill(st, html, cls = '') {
    const SH = S.shoulder;
    return (
      `<div class="pl ${cls}" style="width:${st.w + 2 * SH}px;height:${st.h}px">${pillShape(st.w, st.h, st.r)}` +
      `<div class="pl-body" style="left:${SH}px;width:${st.w}px;height:${st.h}px;border-radius:0 0 ${st.r}px ${st.r}px">${html}</div></div>`
    );
  }
  const wave = () => '<span class="wave" aria-hidden="true"><i></i><i></i><i></i><i></i></span>';
  // Album art stand-in with Artwork.qml's rules: radius round(size * 0.24),
  // glyph round(size * 0.46), the shell's music glyph.
  const cover = (sz, tone = '#4d5b27') =>
    `<span class="cov" style="width:${sz}px;height:${sz}px;border-radius:${Math.round(sz * 0.24)}px;` +
    `font-size:${Math.round(sz * 0.46)}px;--tone:${tone}" aria-hidden="true">${G.music}</span>`;
  const icon = (name, sz) => `<img src="${cfg.iconBase}${name}.svg" width="${sz}" height="${sz}" alt="">`;

  // The launcher's result rows: icon, name, description, selected.
  const ROWS = [
    ['slack', 'Slack', 'Slack Client for Linux', true],
    ['spotify', 'Spotify', 'Music Player'],
    ['whatsapp', 'WhatsApp', 'Messages'],
    ['files', 'Files', 'Isla Files'],
    ['chrome', 'Google Chrome', 'Web Browser'],
  ];
  const row = ([ic, name, desc, on]) =>
    `<div class="vl-row${on ? ' on' : ''}">${icon(ic, 24)}<b>${name}</b><span>${desc}</span>` +
    (on ? `<em>Switch to window ${g('enter')}</em>` : '') +
    '</div>';

  const V = {
    // The resting pill (CompactView's minimal layout): the clock alone; while
    // something plays, the 18 px art chip and the 18 px wave join it.
    rest: (playing = false) =>
      `<div class="vr${playing ? ' is-playing' : ''}">` +
      (playing ? `<span class="vr-art">${cover(18)}</span>` : '') +
      '<b class="clock">21:59</b>' +
      (playing ? `<span class="vr-w">${wave()}</span>` : '') +
      '</div>',
    peek: () =>
      `<div class="vp"><span>${cover(38)}</span><span class="vp-t"><b>Slow Current</b><span>Marrow Bay</span></span><span>${wave()}</span></div>`,
    notification: () =>
      `<div class="vn"><span>${icon('slack', 40)}</span><div class="vn-main">` +
      '<div class="vn-h"><b>Release channel</b><span class="vn-badge">+2</span><span class="vn-time">now</span></div>' +
      '<p>The 2.4 build passed on staging. Can someone promote it before 18:00?</p>' +
      '<div class="vn-act"><span>Reply</span><span>Mark as read</span></div></div></div>',
    launcher: () =>
      `<div class="vl"><div class="vl-s">${g('magnify')}<span>s</span><i class="caret"></i></div>${ROWS.map(row).join('')}</div>`,
    app: () =>
      `<div class="va"><div class="va-top">${cover(112)}<div class="va-meta">` +
      `<span class="va-src">${g('spotify', 'c-spotify')} Spotify</span><b>Slow Current</b><span>Marrow Bay</span><em>Low Tide</em></div>` +
      `${g('heart', 'va-heart')}</div>` +
      '<div class="va-prog"><span>1:15</span><i class="bar"><i style="width:26%"></i></i><span>-3:32</span></div>' +
      `<div class="va-ctl">${g('shuffle')}${g('prev')}<b class="va-play">${G.pause}</b>${g('next')}${g('repeat')}</div>` +
      '<div class="va-q"><em>Up next</em><span><b>Paper Lanterns</b>Marrow Bay<i>3:38</i></span>' +
      '<span><b>Harbour Lights</b>Tidewater<i>4:01</i></span><span><b>North Wall</b>Marrow Bay<i>4:30</i></span></div></div>',
  };
  const VIEW_OF = { rest: () => V.rest(false), music: () => V.rest(true) };
  const view = (name) => (VIEW_OF[name] || V[name])();
  // A state's pill with its content.
  const statePill = (name, cls = '') => pill(S.states[name], view(name), cls);

  Object.assign(window.Isla, { G, g, cfg, pill, pillShape, cover, V, view, statePill });
})();
