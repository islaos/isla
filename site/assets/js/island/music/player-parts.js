// The Spotify player's parts: buttons, the track header with its device chip, the position row and the transport.
(function () {
  'use strict';

  const { h, glyph } = window.Isla;
  const { fmt } = window.IslaParts;

  // A control: a real button when `run` is given, else a drawn glyph.
  function ctl(icon, label, cls, run) {
    const el = h(run ? 'button' : 'span', 'i-spf-btn' + (cls ? ' ' + cls : ''), glyph(icon));
    if (!run) {
      el.setAttribute('aria-hidden', 'true');
      return el;
    }
    el.type = 'button';
    el.setAttribute('aria-label', label);
    el.title = label;
    el.addEventListener('click', (e) => {
      e.stopPropagation();
      run(el);
    });
    return el;
  }

  // An on/off control (like, shuffle, repeat): the glyph lights, a dot shows.
  function toggle(icons, labels, cls, interactive) {
    const flip = (el) => {
      const on = el.getAttribute('aria-pressed') !== 'true';
      el.setAttribute('aria-pressed', String(on));
      el.firstChild.textContent = window.Isla.G[icons[on ? 1 : 0]];
      el.setAttribute('aria-label', labels[on ? 1 : 0]);
      el.title = labels[on ? 1 : 0];
    };
    const el = ctl(icons[0], labels[0], cls, interactive ? flip : null);
    if (interactive) el.setAttribute('aria-pressed', 'false');
    return el;
  }

  // TrackHeader.qml: title 18 bold with the like button after it, the
  // artist with the album in faint, and the device chip.
  function trackHeader(t, interactive) {
    const like = toggle(['heart_outline', 'heart'], ['Save to Liked Songs', 'Remove from Liked Songs'], 'i-spf-like', interactive);
    const sub = h('span', 'i-spf-sub', t.artist);
    if (t.album) sub.append(h('i', null, ' \u00b7 '), h('em', null, t.album));
    const chip = h('span', 'i-spf-chip', [glyph('monitor'), 'Isla', glyph('chevron_down', 'i-faint')]);
    return h('div', 'i-spf-text', [h('div', 'i-spf-title', [h('b', null, t.title), like]), sub, chip]);
  }

  // PositionRow.qml: elapsed, the 4 px bar and the time left.
  function positionRow(t) {
    const fill = h('span', 'i-bar-fill');
    const elapsed = h('span', null);
    const left = h('span', null);
    const row = h('div', 'i-spf-pos', [elapsed, h('span', 'i-bar', fill), left]);
    row.setAttribute('aria-hidden', 'true');
    const set = (pos) => {
      fill.style.width = Math.min(100, (pos / t.len) * 100) + '%';
      elapsed.textContent = fmt(pos);
      left.textContent = '-' + fmt(Math.max(0, t.len - pos));
    };
    set(t.pos);
    return { el: row, set };
  }

  // TransportControls.qml between the shortcuts (search, queue, lyrics) and
  // the volume: shuffle 36, previous 40, the solid play 52, next 40, repeat 36.
  function transport(d) {
    const on = d.interactive ? d : {};
    const play = ctl(d.playing === false ? 'play' : 'pause', d.playing === false ? 'Play' : 'Pause', 'i-spf-play', on.onToggle);
    const lyrics = ctl('microphone', 'Lyrics', 'i-spf-lyrics', on.onLyrics);
    const vol = h('span', 'i-bar i-spf-vol', h('span', 'i-bar-fill'));
    const el = h('div', 'i-spf-transport', [
      h('span', 'i-spf-side', [ctl('magnify'), ctl('playlist'), lyrics]),
      h('span', 'i-spf-center', [
        toggle(['shuffle', 'shuffle'], ['Shuffle off', 'Shuffle on'], 'i-spf-sm', d.interactive),
        ctl('previous', 'Previous', 'i-spf-md', on.onPrevious),
        play,
        ctl('next', 'Next', 'i-spf-md', on.onNext),
        toggle(['repeat', 'repeat'], ['Repeat off', 'Repeat on'], 'i-spf-sm', d.interactive),
      ]),
      h('span', 'i-spf-side i-spf-volume', [ctl('volume_medium'), vol]),
    ]);
    const setPlaying = (playing) => {
      play.firstChild.textContent = window.Isla.G[playing ? 'pause' : 'play'];
      play.setAttribute('aria-label', playing ? 'Pause' : 'Play');
      play.title = playing ? 'Pause' : 'Play';
    };
    return { el, setPlaying };
  }

  Object.assign(window.IslaParts, { ctl, trackHeader, positionRow, transport });
})();
