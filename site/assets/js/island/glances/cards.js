// The Media and Weather cards: now playing with its controls, and the hourly strip with the rain line.
(function () {
  'use strict';

  const { Views, h, glyph, rv, art } = window.Isla;
  const P = window.IslaParts.glance;
  const { fmt } = window.IslaParts;

  function nowPlaying(d) {
    const play = glyph('pause');
    const toggle = P.button('g-round g-round-quiet', play, 'Pause', () => P.media.toggle(d));
    const cover = art('#000', 56, 12);
    const title = h('b', 'g-clip');
    const artist = h('span', 'i-dim g-clip');
    const fill = h('span', 'i-bar-fill');
    const pos = h('span', 'g-tnum');
    const len = h('span', 'g-tnum');
    const box = P.box('g-np', [
      h('div', 'g-np-top', [
        cover,
        h('div', 'g-np-text', [title, artist]),
        h('div', 'g-np-transport', [P.button('g-icon', glyph('previous'), 'Previous'), toggle, P.button('g-icon', glyph('next'), 'Next')]),
      ]),
      h('div', 'g-np-progress', [pos, h('span', 'i-bar', fill), len]),
    ], 100);
    box.update = (nd) => {
      const t = P.pick(nd, 'track') || {};
      const on = P.playing(nd);
      cover.style.setProperty('--tone', t.tone);
      title.textContent = t.title;
      artist.textContent = t.artist;
      fill.style.width = (t.len ? (t.pos / t.len) * 100 : 0) + '%';
      pos.textContent = fmt(t.pos || 0);
      len.textContent = fmt(t.len || 0);
      P.setGlyph(play, on ? 'pause' : 'play');
      toggle.setAttribute('aria-label', on ? 'Pause' : 'Play');
    };
    return box;
  }

  function mediaFoot(d) {
    const toggle = (b) => b.setAttribute('aria-pressed', String(b.getAttribute('aria-pressed') !== 'true'));
    const like = P.button('g-icon', glyph('heart_outline'), 'Like', () => P.media.like(d));
    const shuffle = P.button('g-icon', glyph('shuffle'), 'Shuffle', () => toggle(shuffle));
    const repeat = P.button('g-icon', glyph('repeat'), 'Repeat', () => toggle(repeat));
    [shuffle, repeat].forEach((b) => b.setAttribute('aria-pressed', 'false'));
    const next = (d && d.upNext) || 'Paper Lanterns';
    const foot = P.box('g-np-foot', [shuffle, repeat, like, h('span', 'g-np-next i-dim', 'Up next: ' + next)], 140);
    foot.update = (nd) => {
      P.setGlyph(like.firstChild, nd && nd.liked ? 'heart' : 'heart_outline');
      like.setAttribute('aria-label', nd && nd.liked ? 'Liked' : 'Like');
      like.setAttribute('aria-pressed', String(!!(nd && nd.liked)));
    };
    return foot;
  }

  Views.card_media = (d) => {
    const parts = [nowPlaying(d), mediaFoot(d)];
    const el = h('div', 'i-view-inner g-card', [
      P.cardHead({ icon: 'music', title: 'Now playing', sub: 'Spotify, Bluetooth headphones', onClose: d && d.onClose }),
      ...parts,
    ]);
    const update = (nd) => parts.forEach((p) => p.update(nd));
    update(d);
    return { el, w: 420, radius: 34, update };
  };

  // The hourly strip (six tiles) and the line saying when the rain comes.
  Views.card_weather = (d) => {
    const w = P.pick(d, 'weather') || { hours: [] };
    const hours = (w.hours || []).map((x) =>
      h('div', 'g-hour', [h('span', 'i-dim g-tnum', x.time), glyph(x.icon), h('b', 'g-tnum', x.temp)])
    );
    const el = h('div', 'i-view-inner g-card', [
      P.cardHead({
        icon: w.icon || 'cloudy',
        title: w.temp + ' ' + w.condition,
        sub: 'Low ' + (w.low || '14°') + ', high ' + (w.high || '22°'),
        tail: w.updated || '12 min ago',
        onClose: d && d.onClose,
      }),
      rv(h('div', 'g-hours', hours), 100, '0.97'),
      P.box('g-rain', [glyph('umbrella', 'i-accent'), h('span', null, (w.rain || 'No rain today') + ', take an umbrella'), h('span', 'i-dim g-tnum', w.chance || '80%')], 140),
    ]);
    return { el, w: 420, radius: 34 };
  };
})();
