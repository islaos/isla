// The Spotify player the pill grows into: the cover and its glow, the track, the lyric strip, position and transport.
(function () {
  'use strict';

  const { Views, h, glyph, rv, art } = window.Isla;
  const P = window.IslaParts;

  // LyricStrip.qml: 556 x 32, the faint microphone, the current line rolling
  // in at 15 px; a click opens the lyrics.
  function lyricStrip(d, lines, t) {
    const line = P.lyricLine('i-ly-strip');
    line.set(lines, t);
    const open = d.interactive && d.onLyrics;
    const el = h(open ? 'button' : 'div', 'i-spf-strip', [glyph('microphone', 'i-faint'), line.el, glyph('arrow_expand', 'i-spf-strip-open')]);
    if (open) {
      el.type = 'button';
      el.setAttribute('aria-label', 'Open the lyrics');
      el.addEventListener('click', (e) => {
        e.stopPropagation();
        d.onLyrics();
      });
    }
    return { el, set: (x) => line.set(lines, x) };
  }

  // spotify/NowPlaying.qml player mode: 580 x 200, 238 with the lyric strip,
  // radius 32. `d.track` alone draws the player (the hero); `d.song` adds the
  // strip, and `d.interactive` makes the controls buttons calling `d.on*`.
  Views.spotify = (d) => {
    const song = d.song || null;
    const t = song ? song.track : d.track || P.DEFAULT_TRACK;
    const now = song ? P.timeOf(d, song) : t.pos;
    const strip = song && d.strip !== false ? lyricStrip(d, song.lines, now) : null;
    const pos = P.positionRow(t);
    const controls = P.transport(d);
    pos.set(now);
    const aura = h('span', 'i-spf-aura');
    aura.style.setProperty('--tone', t.tone);
    const el = h('div', 'i-view-inner i-spf', [
      rv(aura, 0, '1'),
      rv(h('div', 'i-spf-head', [art(t.tone, 72, 14), P.trackHeader(t, d.interactive)]), 70),
      strip ? rv(strip.el, 100) : null,
      rv(pos.el, 120),
      rv(controls.el, 150),
    ]);
    el.classList.toggle('has-strip', !!strip);
    return {
      el,
      w: 580,
      h: strip ? 238 : 200,
      radius: 32,
      update(x) {
        const at = song ? P.timeOf(x, song) : x;
        pos.set(at);
        if (strip) strip.set(at);
      },
      setPlaying: controls.setPlaying,
    };
  };
})();
