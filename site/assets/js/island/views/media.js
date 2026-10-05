// The sample track, its time format and the media card the expanded island shows.
(function () {
  'use strict';

  const { h, glyph, rv, art } = window.Isla;

  const DEFAULT_TRACK = { title: 'Let It Happen', artist: 'Tame Impala', tone: '#4a5a2c', pos: 75, len: 467 };
  const fmt = (s) => Math.floor(s / 60) + ':' + String(Math.floor(s % 60)).padStart(2, '0');

  function mediaCard(track, delay) {
    const t = track || DEFAULT_TRACK;
    const bar = h('span', 'i-bar', h('span', 'i-bar-fill'));
    bar.firstChild.style.width = (t.pos / t.len) * 100 + '%';
    return rv(
      h('div', 'i-media', [
        h('div', 'i-media-top', [
          art(t.tone, 56, 12),
          h('div', 'i-media-text', [h('b', null, t.title), h('span', null, t.artist)]),
          h('div', 'i-transport', [
            glyph('previous'),
            h('span', 'i-circle i-circle-sm', glyph('pause')),
            glyph('next'),
          ]),
        ]),
        h('div', 'i-media-progress', [h('span', null, fmt(t.pos)), bar, h('span', null, fmt(t.len))]),
      ]),
      delay,
      '0.97'
    );
  }

  Object.assign(window.IslaParts, { DEFAULT_TRACK, fmt, mediaCard });
})();
