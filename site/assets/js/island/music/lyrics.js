// The Lyrics glance: the current line on the pill and in a bubble, five lines in its card, and its quick actions.
(function () {
  'use strict';

  const { Views, Glances, h, glyph, rv, art } = window.Isla;
  const { songOf, timeOf, lineAt, lyricLine } = window.IslaParts;

  // LyricsRow.qml: 32 tall, padding 0 14, the accent microphone (15) then
  // the line at 13.5 bold, at most 360 wide; the pill springs to each line.
  Views.glance_lyrics = (d) => {
    const song = songOf(d);
    const line = lyricLine('i-ly-pill');
    line.set(song.lines, timeOf(d, song));
    const row = rv(h('div', 'i-ly-row', [glyph('microphone', 'i-ly-mic'), line.el]), 80, '0.94');
    return {
      el: h('div', 'i-view-inner', row),
      w: 'fit',
      h: 32,
      radius: 16,
      onResize: null,
      update(x) {
        if (line.set(song.lines, timeOf(x, song)) && this.onResize) this.onResize();
      },
    };
  };

  // LyricsMini.qml: the bubble's content, the microphone (13) and the line
  // at 13 px, at most 380 wide. `update` returns true when the width changed.
  function mini(d) {
    const song = songOf(d);
    const line = lyricLine('i-ly-bubble');
    line.set(song.lines, timeOf(d, song));
    const el = h('span', 'i-ly-mini', [glyph('microphone', 'i-ly-mic'), line.el]);
    el.update = (x) => line.set(song.lines, timeOf(x, song));
    return el;
  }

  // CardHead: the art, the song, "<artist>, synced lyrics" and Close.
  function cardHead(d, track) {
    const head = h('div', 'i-lyc-head', [
      art(track.tone, 40, 10),
      h('div', 'i-lyc-titles', [h('b', null, track.title), h('span', null, track.artist + ', synced lyrics')]),
    ]);
    if (d.onClose) {
      const close = h('button', 'i-lyc-close', glyph('chevron_up'));
      close.type = 'button';
      close.setAttribute('aria-label', 'Close');
      close.addEventListener('click', (e) => {
        e.stopPropagation();
        d.onClose();
      });
      head.append(close);
    }
    return head;
  }

  // LyricScroll.qml: lines 21 tall and 6 apart, the current one 24 (18 bold
  // in ink, the rest 15 faint), so the list slides 27 px a line and the
  // current line always sits third.
  Views.card_lyrics = (d) => {
    const song = songOf(d);
    const track = song.track;
    const rows = song.lines.map((l) => h('span', 'i-lyc-line', l.text || '\u266a'));
    const list = h('div', 'i-lyc-list', rows);
    let at = null;
    function update(x) {
      const i = lineAt(song.lines, timeOf(x, song));
      if (i === at) return;
      if (at !== null && at >= 0) rows[at].classList.remove('is-now');
      if (i >= 0) rows[i].classList.add('is-now');
      list.style.transform = 'translateY(' + (2 - i) * 27 + 'px)';
      at = i;
    }
    update(d);
    const el = h('div', 'i-view-inner i-lyc', [
      rv(cardHead(d, track), 60),
      rv(h('div', 'i-lyc-pane', list), 100),
      rv(h('p', 'i-ly-source', 'Lyrics from LRCLIB'), 140),
    ]);
    return { el, w: 420, radius: 34, update };
  };

  // MediaGlance.qml's transport rows; the deck adds the bubble rows itself.
  function actions(d) {
    const playing = d.playing !== false;
    const rows = [
      {
        icon: playing ? 'pause' : 'play',
        label: playing ? 'Pause' : 'Play',
        hint: 'Space',
        keep: true,
        run: () => {
          if (d.onToggle) d.onToggle();
          else d.playing = !playing;
          if (d.changed) d.changed('lyrics');
        },
      },
    ];
    if (d.onNext) rows.push({ icon: 'next', label: 'Next', hint: d.upNext ? d.upNext.title : '', run: d.onNext });
    if (d.onOpen) rows.push({ icon: 'microphone', label: 'Open lyrics', hint: 'Ctrl+Y', run: d.onOpen });
    return rows;
  }

  Glances.lyrics = { label: 'Lyrics', icon: 'microphone', row: 'glance_lyrics', card: 'card_lyrics', mini, actions };
})();
