// The Spotify player the pill grows into: track, progress and transport controls.
(function () {
  'use strict';

  const { Views, h, glyph, rv, art } = window.Isla;
  const { DEFAULT_TRACK, fmt } = window.IslaParts;

  // spotify/NowPlaying.qml player mode: 580 wide, radius 32.
  Views.spotify = (d) => {
    const t = d.track || DEFAULT_TRACK;
    const bar = h('span', 'i-bar', h('span', 'i-bar-fill'));
    bar.firstChild.style.width = (t.pos / t.len) * 100 + '%';
    const vol = h('span', 'i-bar i-bar-vol', h('span', 'i-bar-fill'));
    vol.firstChild.style.width = '62%';
    const el = h('div', 'i-view-inner i-spotify', [
      rv(
        h('div', 'i-s-top', [
          art(t.tone, 64, 10),
          h('div', 'i-s-text', [
            h('b', null, t.title),
            h('span', null, t.artist),
            h('small', null, [glyph('monitor'), 'Isla']),
          ]),
          glyph('heart_outline', 'i-s-like'),
        ]),
        70
      ),
      rv(h('div', 'i-s-progress', [h('span', null, fmt(t.pos)), bar, h('span', null, '-' + fmt(t.len - t.pos))]), 110),
      rv(
        h('div', 'i-s-controls', [
          h('span', 'i-s-side', [glyph('magnify'), glyph('playlist')]),
          h('span', 'i-s-center', [
            glyph('shuffle'),
            glyph('previous'),
            h('span', 'i-s-play', glyph('pause')),
            glyph('next'),
            glyph('repeat'),
          ]),
          h('span', 'i-s-side i-s-vol', [glyph('volume_medium'), vol]),
        ]),
        150
      ),
    ]);
    return { el, w: 580, radius: 32 };
  };
})();
