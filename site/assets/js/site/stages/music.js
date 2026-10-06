// The music stage: the pill playing, the track peek, the Lyrics glance, the player and the Lyrics view, in time with the song.
(function () {
  'use strict';

  const { Ticker, reduced } = window.Isla;
  const { songClock } = window.IslaParts;
  const { $$, now, SAMPLE, stageIsland } = window.IslaSite;

  // The shared sample song with a verse before and a chorus after its lines,
  // so the Lyrics view has room to scroll. Invented words, like the rest.
  const SONG = {
    track: Object.assign({}, SAMPLE.song.track, { album: 'Low Water' }),
    lines: [
      { at: 43, text: 'Salt on the window, rope on the pier' },
      { at: 47.5, text: 'The ferry is late again this year' },
      ...SAMPLE.song.lines,
      { at: 88, text: 'Harbour lights, harbour lights' },
      { at: 92, text: 'Leave a little on tonight' },
      { at: 97, text: 'If the fog rolls in too soon' },
      { at: 101, text: 'Follow the water, follow the moon' },
    ],
  };
  const NEXT = { title: 'Paper Lanterns', artist: 'Marrow Bay', tone: '#6b4a2a', pos: 2, len: 214 };
  // The states whose lyrics move with the clock.
  const LIVE = ['lyrics', 'spotify', 'lyrics_view'];

  const clock = songClock(SONG);
  const { island, stage, fit } = stageIsland('isla-music', 580);
  const buttons = $$('[data-music]');
  let peekTimer = 0;
  let visible = false;
  let running = false;

  const sync = () => {
    const view = island.views[island.current];
    if (view && view.update) view.update(clock.t);
  };
  // Advances the song only while it plays on screen, in a lyrics state.
  const job = (dt) => {
    if (!visible || reduced() || !clock.playing || !LIVE.includes(island.current)) {
      running = false;
      return false;
    }
    clock.advance(dt);
    sync();
    return true;
  };
  const run = () => {
    if (running || !visible || reduced()) return;
    running = true;
    Ticker.add(job);
  };
  const seek = (t) => {
    clock.seek(t);
    sync();
  };
  const toggle = () => {
    const playing = clock.toggle();
    island.views.spotify.setPlaying(playing);
    island.views.lyrics_view.setPlaying(playing);
    run();
  };

  const mark = (n) => buttons.forEach((b) => b.setAttribute('aria-pressed', b.dataset.music === n ? 'true' : 'false'));
  const go = (n) => {
    clearTimeout(peekTimer);
    mark(n);
    const view = island.views[n];
    if (view.update) view.update(clock.t);
    island.show(n);
    if (n === 'compact') island.music(true);
    if (n === 'peek') peekTimer = setTimeout(() => go('compact'), 2600);
    run();
  };

  const player = { song: SONG, clock, interactive: true, onToggle: toggle, onPrevious: () => seek(clock.from) };
  island.define('compact', { minimal: true, time: now(), music: false, track: SONG.track });
  island.define('peek', { track: NEXT });
  island.define('lyrics', { view: 'glance_lyrics', song: SONG, clock });
  island.define('spotify', Object.assign({ onLyrics: () => go('lyrics_view') }, player));
  island.define('lyrics_view', Object.assign({ view: 'spotify_lyrics', onBack: () => go('spotify'), onSeek: seek }, player));
  island.show('compact');
  fit();
  mark('');
  buttons.forEach((b) => b.addEventListener('click', () => go(b.dataset.music)));
  island.body.addEventListener('click', () => island.current === 'compact' && go('spotify'));

  let started = false;
  new IntersectionObserver(
    ([entry]) => {
      visible = entry.isIntersecting;
      if (visible && !started) {
        started = true;
        go('compact');
        if (!reduced()) peekTimer = setTimeout(() => go('peek'), 1800);
      }
      run();
    },
    { rootMargin: '0px 0px -30% 0px' }
  ).observe(stage);
})();
