// Spotify's Lyrics view: the song on top, the synced lines following the song on a spring, and the mini player.
(function () {
  'use strict';

  const { Views, h, rv, art, Spring, Ticker } = window.Isla;
  const P = window.IslaParts;

  // LyricLines.qml geometry: a 312 tall pane, 30 px lines, the current line
  // held at 36% of the pane, 48 px fades at both edges.
  const PANE = 312;
  const LINE = 30;
  const TOP = 40;

  // LyricsHeader.qml: titles beside the cover, the "Synced" badge, Back.
  function header(d, t) {
    const back = P.ctl('chevron_down', 'Back to the player', 'i-lyv-back', d.interactive && d.onBack);
    return h('div', 'i-lyv-head', [
      art(t.tone, 44, 9),
      h('div', 'i-lyv-titles', [h('b', null, t.title), h('span', null, t.artist)]),
      h('span', 'i-lyv-badge', 'Synced'),
      back,
    ]);
  }

  // One line; a button seeking there when the view is interactive.
  function lineRow(d, line) {
    const seek = d.interactive && d.onSeek;
    const el = h(seek ? 'button' : 'span', 'i-lyv-line', line.text || '\u266a');
    if (seek) {
      el.type = 'button';
      el.title = P.fmt(line.at);
      el.addEventListener('click', (e) => {
        e.stopPropagation();
        d.onSeek(line.at);
      });
    }
    return el;
  }

  // MiniPlayer.qml: 560 x 60 at the foot, radius 20: titles over a thread of
  // progress, then lyrics (on), previous, the solid play 38 and next.
  function miniPlayer(d, t) {
    const on = d.interactive ? d : {};
    const thread = h('span', 'i-lyv-thread', h('span', 'i-bar-fill'));
    const play = P.ctl(d.playing === false ? 'play' : 'pause', d.playing === false ? 'Play' : 'Pause', 'i-spf-play', on.onToggle);
    const lyrics = P.ctl('microphone', 'Lyrics', 'i-lyv-mic', on.onBack);
    if (on.onBack) lyrics.setAttribute('aria-pressed', 'true');
    const el = h('div', 'i-lyv-mini', [
      art(t.tone, 44, 9),
      h('div', 'i-lyv-mini-text', [h('b', null, t.title), h('span', null, t.artist), thread]),
      lyrics,
      P.ctl('previous', 'Previous', 'i-spf-md', on.onPrevious),
      play,
      P.ctl('next', 'Next', 'i-spf-md', on.onNext),
    ]);
    const setPlaying = (playing) => {
      play.firstChild.textContent = window.Isla.G[playing ? 'pause' : 'play'];
      play.setAttribute('aria-label', playing ? 'Pause' : 'Play');
    };
    return { el, thread: thread.firstChild, setPlaying };
  }

  // The scroll follows the current line on a spring (0.5/0.86); reduced
  // motion snaps it (Spring.set does).
  function follower(content, count) {
    const spring = new Spring(0, 0.5, 0.86, 0.2);
    const max = Math.max(0, TOP + count * LINE + 76 - PANE);
    const paint = () => (content.style.transform = 'translateY(' + -spring.value.toFixed(1) + 'px)');
    const job = (dt) => {
      spring.step(dt);
      paint();
      return spring.moving;
    };
    return (i, snap) => {
      const center = TOP + Math.max(0, i) * LINE + LINE / 2;
      spring.set(Math.max(0, Math.min(max, center - PANE * 0.36)));
      if (snap) spring.snap();
      if (spring.moving) Ticker.add(job);
      paint();
    };
  }

  // The lyrics presentation: 580 x 458, radius 30.
  Views.spotify_lyrics = (d) => {
    const song = P.songOf(d);
    const t = song.track;
    const rows = song.lines.map((line) => lineRow(d, line));
    const content = h('div', 'i-lyv-content', [...rows, h('p', 'i-ly-source', 'Lyrics from LRCLIB')]);
    const follow = follower(content, rows.length);
    const mini = miniPlayer(d, t);
    const aura = h('span', 'i-lyv-aura');
    aura.style.setProperty('--tone', t.tone);
    let at = null;
    function update(x, snap) {
      const now = P.timeOf(x, song);
      mini.thread.style.width = Math.min(100, (now / t.len) * 100) + '%';
      const i = P.lineAt(song.lines, now);
      if (i === at) return;
      if (at !== null && at >= 0) rows[at].classList.remove('is-now');
      if (i >= 0) rows[i].classList.add('is-now');
      at = i;
      follow(i, snap);
    }
    update(d, true);
    const el = h('div', 'i-view-inner i-lyv', [
      rv(aura, 0, '1'),
      rv(header(d, t), 60),
      rv(h('div', 'i-lyv-pane', content), 100),
      rv(mini.el, 150, '0.97'),
    ]);
    return { el, w: 580, h: 458, radius: 30, update: (x) => update(x, false), setPlaying: mini.setPlaying };
  };
})();
