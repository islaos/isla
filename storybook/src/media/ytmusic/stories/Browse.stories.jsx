// Apps/YouTube Music/Browse: the island's own rebuild of the page, audio only: home with mood chips, explore, library, search with its states, an album, a playlist, an artist, the song menu, loading and failures.
import { YtStory, ytMenuAt, ytStill } from '../YtStage.jsx';

export default {
  title: 'Apps/YouTube Music/Browse',
  component: YtStory,
  parameters: { isla: { end: 1.2 } },
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

export const Home = ytStill(
  {},
  'Home: mood chips over the quick picks in two columns, then Listen again and the artists. The guide and the player bar stay put.',
);
export const HomeFocus = ytStill(
  { mood: 'focus' },
  'A mood chip re-deals the quick picks; the lit pill springs to it.',
);
export const Explore = ytStill({ page: 'explore' }, 'Explore: new releases, then the week’s top songs numbered.');
export const Library = ytStill({ page: 'library' }, 'Library: your playlists, then every liked song.');
export const LibraryEmpty = ytStill(
  { page: 'library', liked: [] },
  'No liked songs: the list says how to fill it and offers Explore.',
);
export const SearchRecent = ytStill(
  { page: 'search', back: { page: 'home', open: null, query: '', back: null } },
  'An empty field shows recent searches; each one can be removed, or all cleared with Undo.',
);
export const Search = ytStill(
  { page: 'search', query: 'lumen', back: { page: 'home', open: null, query: '', back: null } },
  'Results: filter chips, the top result with its own Play, then songs and albums.',
);
export const SearchSongs = ytStill(
  { page: 'search', query: 'ma', filter: 'songs', back: { page: 'home', open: null, query: '', back: null } },
  'The Songs filter: every matching song, accents ignored.',
);
export const SearchNoResults = ytStill(
  { page: 'search', query: 'zzq', back: { page: 'home', open: null, query: '', back: null } },
  'Nothing matches: the query echoed back with what to try instead.',
);
export const Album = ytStill(
  {
    page: 'open',
    open: { kind: 'album', id: 'glassHorizon' },
    back: { page: 'home', open: null, query: '', back: null },
  },
  'An album: cover, title, facts, Play, Shuffle and Save, then numbered songs with the playing one lit.',
);
export const Playlist = ytStill(
  {
    page: 'open',
    open: { kind: 'playlist', id: 'estrada' },
    back: { page: 'home', open: null, query: '', back: null },
  },
  'A playlist: covers lead its rows since the songs come from many albums.',
);
export const Artist = ytStill(
  {
    page: 'open',
    open: { kind: 'artist', id: 'Maré Alta' },
    back: { page: 'home', open: null, query: '', back: null },
  },
  'An artist: a round portrait, Follow, top songs and the albums.',
);
export const TrackMenu = ytStill(
  { menu: ytMenuAt({ trackId: 'frost', context: 'quietWeather' }, 560, 150) },
  'Right click (or the Menu key) on a song: the kit menu, with Share opening a submenu.',
);
export const Loading = ytStill(
  { load: 'loading' },
  'Loading: rows shaped like the ones on their way, one sweep across them.',
  {},
);
export const Failed = ytStill(
  { load: 'error' },
  'A failed load says so in danger, keeps the bar playing and offers Try again.',
);
export const Offline = ytStill({ load: 'offline' }, 'Offline: no button to press, Isla reconnects on its own.');
