// YouTube Music rebuilt in the island: the frame's sizes (from shell/apps/ytmusic/web/css), the home and explore shelves, search, the base state every story patches and the island's size per view.
import { albums, artists, playlists, tracks } from '../data/catalog.js';

// The window is 940 x 600 (the web view's minimum width, 940); the
// guide card, the search pill, the shelves and the floating player bar
// keep the restyle's sizes. Audio only: there is no video anywhere.
export const ytSpec = {
  width: 940,
  height: 600,
  radius: 30,
  gap: 8,
  guide: { w: 200, item: 40, itemRadius: 12 },
  search: { h: 40, w: 420 },
  content: { x: 216, y: 56, w: 716, h: 456, padX: 16 },
  shelf: { head: 20, headLine: 28, card: 148, cardGap: 16, cardRadius: 12, title: 14, sub: 13 },
  bar: { y: 520, h: 72, r: 16, cover: 48, coverRadius: 8, play: 40, skip: 36, scrub: 420 },
  playing: { cover: 300, coverRadius: 24, panel: 300, glow: 0.38 },
  lyrics: { line: 26, text: 16 },
  glance: { w: 224, h: 32, r: 16 },
};

export const ytBase = {
  view: 'app',
  page: 'home',
  open: null,
  back: null,
  query: '',
  filter: 'all',
  mood: 'all',
  track: 'satellite',
  context: 'glassHorizon',
  playing: true,
  pos: 61,
  posAt: 0,
  queue: ['cafe', 'frost'],
  liked: ['sal', 'cafe', 'weightless', 'still', 'prism'],
  panel: 'next',
  autoplay: true,
  load: null,
  nothing: false,
  recent: ['lumen drift', 'kettle song', 'maré'],
};

// The island's target: the resting glance, or the window.
export function ytSizeOf(state) {
  const g = ytSpec.glance;
  if (state.view === 'glance') return { activity: 'pager', w: g.w, h: g.h, r: g.r };
  return { activity: 'app', w: ytSpec.width, h: ytSpec.height, r: ytSpec.radius };
}

// The home page's mood chips and the quick picks each one deals.
export const moods = [
  { id: 'all', label: 'All', picks: ['farol', 'satellite', 'frost', 'cafe', 'weightless', 'mare'] },
  { id: 'relax', label: 'Relax', picks: ['frost', 'still', 'cafe', 'lanterns', 'kettle', 'cloud'] },
  { id: 'energize', label: 'Energize', picks: ['farol', 'afterglow', 'satellite', 'prism', 'mare', 'weightless'] },
  { id: 'focus', label: 'Focus', picks: ['still', 'mirror', 'cloud', 'frost', 'prism', 'kettle'] },
  { id: 'commute', label: 'Commute', picks: ['farol', 'noite', 'satellite', 'afterglow', 'mare', 'cafe'] },
];

// A card for a shelf: what it opens and what it shows.
const albumCard = (id) => ({
  key: id,
  open: { kind: 'album', id },
  title: albums[id].title,
  sub: `${albums[id].kind}, ${albums[id].artist}`,
  cover: albums[id].cover,
});
const playlistCard = (id) => ({
  key: id,
  open: { kind: 'playlist', id },
  title: playlists[id].title,
  sub: `Playlist, ${playlists[id].artist}`,
  cover: playlists[id].cover,
});
const artistCard = (name) => ({
  key: name,
  open: { kind: 'artist', id: name },
  title: name,
  sub: 'Artist',
  cover: albums[artists[name].albums[0]].cover,
  round: true,
});

export const shelves = {
  again: {
    title: 'Listen again',
    cards: [
      albumCard('glassHorizon'),
      playlistCard('estrada'),
      albumCard('correnteza'),
      albumCard('quietWeather'),
      albumCard('cafeFrio'),
    ],
  },
  artists: { title: 'Artists for you', cards: Object.keys(artists).map(artistCard) },
  releases: {
    title: 'New releases',
    cards: [albumCard('mareCheia'), albumCard('cafeFrio'), albumCard('weightless'), albumCard('glassHorizon')],
  },
  playlists: { title: 'Your playlists', cards: [playlistCard('liked'), playlistCard('estrada')] },
};

export const charts = ['satellite', 'mare', 'cafe', 'farol', 'weightless'];

// Folded for search: lower case, no accents.
const fold = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

// Hits for `query`: {songs, albums, artists, top}; top the best one.
export function searchOf(query) {
  const q = fold(query.trim());
  if (!q) return { songs: [], albums: [], artists: [], top: null };
  const hit = (...fields) => fields.some((f) => fold(f).includes(q));
  const found = {
    artists: Object.keys(artists)
      .filter((n) => hit(n))
      .map(artistCard),
    albums: Object.keys(albums)
      .filter((id) => hit(albums[id].title, albums[id].artist))
      .map(albumCard),
    songs: Object.values(tracks)
      .filter((t) => hit(t.title, t.artist))
      .map((t) => t.id),
  };
  const top = found.artists[0] ?? found.albums[0] ?? (found.songs[0] ? { song: found.songs[0] } : null);
  return { ...found, top };
}

// The songs an opened album, playlist or artist plays; Liked Songs is
// the state's own `liked` list.
export function songsOf(open, liked = playlists.liked.trackIds) {
  if (!open) return [];
  if (open.kind === 'album') return albums[open.id]?.tracks.map((t) => t.id) ?? [];
  if (open.kind === 'playlist') return open.id === 'liked' ? liked : (playlists[open.id]?.trackIds ?? []);
  return artists[open.id]?.top ?? [];
}

// The key a page is drawn under, so a change of page reveals fresh.
export const pageKey = (st) => `${st.page}:${st.open?.kind ?? ''}:${st.open?.id ?? ''}`;
