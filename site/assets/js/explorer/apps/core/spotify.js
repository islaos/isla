// Spotify on the desk (Super+S): the player grown out of the pill on the desk's song clock, its Lyrics view, and a "now playing" sample.
(function () {
  'use strict';

  const { Views, h } = window.Isla;

  // The player or (target { lyrics: true }) the Lyrics view, swapped in
  // place; both follow the desk's song clock (X.music). The explorer's
  // shell loads after the manifests, so it is looked up when a view opens.
  Views.app_spotify = (d) => {
    const M = window.IslaExplorer.music;
    const holder = h('div', 'ex-app-swap');
    const api = { el: h('div', 'i-view-inner', holder), w: 0, radius: 34, view: null };
    const base = () => ({
      interactive: true,
      playing: M.playing,
      onToggle: () => M.toggle(),
      onNext: () => M.next(),
      onPrevious: () => M.previous(),
    });
    function show(lyrics) {
      api.lyrics = lyrics && M.first;
      api.first = M.first;
      const data = api.lyrics
        ? Object.assign(base(), { view: 'spotify_lyrics', song: M.song, clock: M.clock, onBack: () => show(false), onSeek: (t) => M.seek(t) })
        : Object.assign(base(), M.first ? { song: M.song, clock: M.clock, onLyrics: () => show(true) } : { track: M.track });
      const v = Views[api.lyrics ? 'spotify_lyrics' : 'spotify'](data);
      api.view = v;
      holder.replaceChildren(v.el);
      Object.assign(api, { w: v.w, h: v.h, radius: v.radius });
      if (api.onResize) api.onResize();
      sync();
      d.onEvent({ type: api.lyrics ? 'lyrics' : 'player' });
    }
    function sync() {
      const v = api.view;
      if (v.update) v.update(M.now());
      if (v.setPlaying) v.setPlaying(M.playing);
    }
    M.onChange(() => {
      if (!api.el.isConnected) return;
      if (api.first !== M.first) return show(false);
      sync();
    });
    api.onResize = null;
    api.reveal = (target) => show(!!(target && target.lyrics));
    api.refresh = () => show(api.lyrics);
    api.escape = () => api.lyrics && (show(false), true);
    show(!!(d.open && d.open.lyrics));
    return api;
  };

  window.IslaApps.register({
    id: 'spotify',
    view: 'app_spotify',
    name: 'Spotify',
    icon: 'assets/img/icons/spotify.svg',
    keys: ['Super', 'S'],
    hint: 'Spotify, grown out of the pill. **Play**, **Next**, or the microphone for lyrics in time with the song. Super+S tucks it away.',
    say: (e) => (e.type === 'lyrics' ? 'The lyrics keep time with the song. Click a line to jump there; Esc goes back.' : ''),
    samples: [
      {
        id: 'spotify-next',
        label: 'The next song starts',
        notification: { summary: 'Paper Lanterns', body: 'Marrow Bay', app: 'spotify', when: 'now' },
        target: { lyrics: false },
      },
    ],
    deliver() {
      window.IslaExplorer.music.next();
    },
  });
})();
