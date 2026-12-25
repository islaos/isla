// What the browse pane lists for a state: flat rows (heads, a drill hero, tracks, albums, playlists, artists) built from the catalog, one builder per tab, search and drill.
import { albums, artistCover, artists, clockOf, factsOf, playlists, podcast, tracks } from '../../data/catalog.js';

const head = (text) => ({ key: `h-${text}`, head: text });
const trackItem = (id, extra = {}) => {
  const tr = tracks[id];
  return {
    key: `t-${id}-${extra.number ?? ''}${extra.group ?? ''}`,
    trackId: id,
    title: tr.title,
    sub: `${tr.artist} · ${albums[tr.album].title}`,
    meta: clockOf(tr.length),
    cover: albums[tr.album].cover,
    ...extra,
  };
};
const albumItem = (id) => {
  const a = albums[id];
  return {
    key: `a-${id}`,
    open: { kind: 'album', id },
    title: a.title,
    sub: `${a.kind} · ${a.artist} · ${a.year}`,
    cover: a.cover,
  };
};
const playlistItem = (id) => {
  const p = playlists[id];
  return {
    key: `p-${id}`,
    open: { kind: 'playlist', id },
    title: p.title,
    sub: `Playlist · ${p.trackIds.length} songs`,
    cover: p.cover,
  };
};
const artistItem = (name) => ({
  key: `r-${name}`,
  open: { kind: 'artist', id: name },
  title: name,
  sub: 'Artist',
  cover: artistCover(name),
  round: true,
});

const tabs = {
  home: () => [
    head('Jump back in'),
    albumItem('correnteza'),
    playlistItem('estrada'),
    { key: 'pod', title: podcast.title, sub: `Podcast · ${podcast.artist}`, cover: podcast.cover },
    head('Your top songs this month'),
    ...['sal', 'satellite', 'cafe', 'still'].map((id) => trackItem(id)),
  ],
  playlists: () => [
    playlistItem('liked'),
    playlistItem('estrada'),
    albumItem('quietWeather'),
    albumItem('glassHorizon'),
    albumItem('correnteza'),
  ],
  liked: (st) =>
    st.liked.length
      ? [
          head(`${st.liked.length} liked ${st.liked.length === 1 ? 'song' : 'songs'}`),
          ...st.liked.map((id) => trackItem(id)),
        ]
      : [],
  recent: () => [
    head('Today'),
    ...['farol', 'weightless'].map((id) => trackItem(id)),
    head('Yesterday'),
    ...['lanterns', 'prism', 'mare'].map((id) => trackItem(id)),
  ],
};

// Accent and case blind, so "mare" finds "Maré".
const fold = (text) => text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

export const searchFilters = [
  { id: 'all', label: 'All' },
  { id: 'songs', label: 'Songs' },
  { id: 'albums', label: 'Albums' },
  { id: 'artists', label: 'Artists' },
];

export function searchItems(query, filter = 'all') {
  const q = fold(query.trim());
  if (!q) return [];
  const hit = (...texts) => texts.some((t) => fold(t).includes(q));
  const found = {
    artists: Object.keys(artists)
      .filter((n) => hit(n))
      .map(artistItem),
    songs: Object.values(tracks)
      .filter((t) => hit(t.title, t.artist))
      .slice(0, 6)
      .map((t) => trackItem(t.id)),
    albums: Object.values(albums)
      .filter((a) => a.kind === 'Album' && hit(a.title, a.artist))
      .map((a) => albumItem(a.id)),
  };
  const names = { artists: 'Artists', songs: 'Songs', albums: 'Albums' };
  const order = filter === 'all' ? ['artists', 'songs', 'albums'] : [filter];
  return order.flatMap((k) => (found[k].length ? [head(names[k]), ...found[k]] : []));
}

function albumDrill(id) {
  const a = albums[id];
  const ids = a.tracks.map((t) => t.id);
  const hero = {
    key: 'hero',
    hero: true,
    kind: a.kind,
    title: a.title,
    cover: a.cover,
    facts: `${a.artist} · ${a.year} · ${factsOf(ids)}`,
    context: id,
    first: ids[0],
  };
  return [
    hero,
    ...a.tracks.map((t, i) => ({
      ...trackItem(t.id, { number: i + 1 }),
      sub: t.artist,
      cover: undefined,
      context: id,
    })),
  ];
}

function playlistDrill(id) {
  const p = playlists[id];
  const hero = {
    key: 'hero',
    hero: true,
    kind: 'Playlist',
    title: p.title,
    cover: p.cover,
    facts: `Made by you · ${factsOf(p.trackIds)}`,
    context: id,
    first: p.trackIds[0],
  };
  return [hero, ...p.trackIds.map((t) => ({ ...trackItem(t), context: id }))];
}

function artistDrill(name) {
  const r = artists[name];
  const hero = {
    key: 'hero',
    hero: true,
    kind: 'Artist',
    title: name,
    cover: artistCover(name),
    round: true,
    facts: r.listeners,
    context: r.albums[0],
    first: r.top[0],
  };
  return [
    hero,
    head('Your most played'),
    ...r.top.map((id) => trackItem(id, { group: 'top' })),
    head('Albums'),
    ...r.albums.map(albumItem),
    ...(r.singles.length ? [head('Singles and EPs'), ...r.singles.map(albumItem)] : []),
  ];
}

const drills = { album: albumDrill, playlist: playlistDrill, artist: artistDrill };

// The queue: what plays now, what you queued (yours to reorder or
// remove), then what the album or playlist plays next (read only).
export function queueItems(state) {
  const context = albums[state.context] ?? null;
  const after = context
    ? context.tracks.map((t) => t.id).slice(context.tracks.findIndex((t) => t.id === state.track) + 1)
    : [];
  return [
    head('Playing now'),
    trackItem(state.track, { group: 'now' }),
    ...(state.queue.length
      ? [head('Queued by you'), ...state.queue.map((id, i) => trackItem(id, { group: `q${i}`, queued: i }))]
      : []),
    ...(after.length
      ? [head(`Next from ${context.title}`), ...after.map((id) => trackItem(id, { group: 'next', faint: true }))]
      : []),
  ];
}

// Every row the pane shows for `state`.
export function itemsOf(state) {
  if (state.drill) return drills[state.drill.kind](state.drill.id);
  if (state.query) return searchItems(state.query, state.filter);
  if (state.tab === 'queue') return queueItems(state);
  return (tabs[state.tab] ?? tabs.home)(state);
}

// Only rows that do something take the keyboard's selection.
export const pickable = (items) => items.filter((it) => !it.head && !it.hero);
