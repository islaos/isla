// The desk's one song clock: the Media and Lyrics glances, the panel's media card and Spotify all follow it; play, pause, next and the media keys move it.
(function () {
  'use strict';

  const S = window.IslaSite;
  const X = window.IslaExplorer;
  const { songClock } = window.IslaParts;
  const SONG = S.SAMPLE.song;
  const NEXT = S.TRACKS.eventually;
  const clock = songClock(SONG);
  const listeners = [];

  // `first`: the sample song with synced lyrics; else the second track.
  const M = {
    clock,
    song: SONG,
    first: true,
    t2: NEXT.pos,
    get playing() {
      return clock.playing;
    },
    get track() {
      return M.first ? SONG.track : NEXT;
    },
    now: () => (M.first ? clock.t : M.t2),
    onChange: (fn) => listeners.push(fn),
  };

  // Every listener (the glances, the open player) hears each change.
  function changed(said) {
    const d = X.pill.data;
    Object.assign(d, { playing: clock.playing, at: M.now(), track: Object.assign(X.pill.track, M.track, { pos: M.now() }) });
    X.pill.refresh('media');
    X.pill.refresh('lyrics');
    listeners.forEach((fn) => fn());
    if (said) X.say(said);
  }

  M.advance = (dt) => {
    if (!clock.playing) return;
    if (M.first) clock.advance(dt);
    else M.t2 = (M.t2 + dt) % NEXT.len;
    changed();
  };
  M.toggle = () => {
    clock.toggle();
    changed(clock.playing ? 'Playing.' : 'Paused.');
  };
  M.next = () => {
    M.first = false;
    M.t2 = 0;
    changed(`Next: **${NEXT.title}**.`);
  };
  M.previous = () => {
    if (M.first) clock.seek(clock.from);
    M.first = true;
    changed(`Back to **${SONG.track.title}**.`);
  };
  M.seek = (t) => {
    clock.seek(t);
    changed();
  };
  M.changed = changed;
  // The media glance's own Play and Pause (Glances.media's quick actions).
  const data = X.pill.data;
  const glanceChanged = data.changed;
  data.changed = (kind, said) => {
    if (kind === 'media' && data.playing !== clock.playing) clock.toggle();
    glanceChanged(kind, said);
    if (kind === 'media') listeners.forEach((fn) => fn());
  };
  X.music = M;
})();
