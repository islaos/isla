// The song clock the stages drive, the synced line lookup and the rolling lyric line every lyrics surface shows.
(function () {
  'use strict';

  const { h, glyph, reduced } = window.Isla;
  const { fmt } = window.IslaParts;

  // The invented sample song (site/samples.js), looked up when a view is built.
  const defaultSong = () => window.IslaSite.SAMPLE.song;
  const songOf = (d) => (d && d.song) || defaultSong();

  // The song time a view shows: a clock, `d.at` (or `d.pos`), else the track position.
  function timeOf(d, song) {
    if (typeof d === 'number') return d;
    if (d && d.clock) return d.clock.t;
    if (d && typeof d.at === 'number') return d.at;
    if (d && typeof d.pos === 'number') return d.pos;
    return (song || songOf(d)).track.pos;
  }

  // Lyrics.lineAt: the last line that started, -1 before the first one.
  function lineAt(lines, t) {
    let at = -1;
    for (let i = 0; i < lines.length && lines[i].at <= t; i++) at = i;
    return at;
  }

  // A clock over the stretch of the song that has lyrics: it loops from a
  // few seconds before the first line to a few after the last one.
  function songClock(song, opts) {
    const o = opts || {};
    const lines = song.lines;
    const from = o.from === undefined ? Math.max(0, lines[0].at - 3) : o.from;
    const to = o.to === undefined ? lines[lines.length - 1].at + 5 : o.to;
    return {
      song,
      from,
      to,
      t: o.t === undefined ? song.track.pos : o.t,
      playing: true,
      advance(dt) {
        if (!this.playing) return false;
        this.t += dt;
        if (this.t >= this.to) this.t = this.from;
        return true;
      },
      seek(t) {
        this.t = Math.max(this.from, Math.min(this.to, t));
      },
      toggle() {
        this.playing = !this.playing;
        return this.playing;
      },
    };
  }

  // LyricLine.qml: the current line, rolling in from below while the old one
  // leaves upward (300 ms OutCubic); reduced motion swaps. Before the first
  // line it reads "Lyrics start in m:ss". The in-flow slot sizes the line,
  // so a pill measuring its content springs to each new line's width.
  function lyricLine(cls) {
    const box = h('span', 'i-ly-line' + (cls ? ' ' + cls : ''));
    const slots = [h('span', 'i-ly-slot'), h('span', 'i-ly-slot is-out')];
    box.append(slots[0], slots[1]);
    let front = 0;
    let shown = null;

    // Writes line `i` (or the countdown) into a slot; false when nothing changed.
    function fill(slot, lines, i, t) {
      const text = i < 0 ? 'Lyrics start in ' + fmt(Math.max(0, Math.ceil(lines[0].at - t))) : lines[i].text || '\u266a';
      if (slot.textContent.endsWith(text) && slot.classList.contains('is-wait') === i < 0) return false;
      slot.classList.toggle('is-wait', i < 0);
      if (i < 0) slot.replaceChildren(glyph('note'), text);
      else slot.textContent = text;
      return true;
    }

    function roll(lines, i, t) {
      const outgoing = slots[front];
      front = 1 - front;
      const incoming = slots[front];
      fill(incoming, lines, i, t);
      incoming.classList.remove('is-out', 'is-above');
      if (reduced() || shown === null) {
        outgoing.classList.add('is-out');
        return;
      }
      incoming.classList.add('is-below');
      void incoming.offsetWidth;
      incoming.classList.remove('is-below');
      outgoing.classList.add('is-out', 'is-above');
    }

    // Shows the line playing at `t`; true when the width may have changed.
    function set(lines, t) {
      const i = lineAt(lines, t);
      if (i === shown) return i < 0 && fill(slots[front], lines, i, t);
      roll(lines, i, t);
      shown = i;
      return true;
    }

    return { el: box, set };
  }

  Object.assign(window.IslaParts, { songOf, timeOf, lineAt, songClock, lyricLine });
})();
