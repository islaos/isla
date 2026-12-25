// Apps/Spotify/Browse: search, the library's tabs, an album, a playlist and an artist page, the queue, a song's right click menu, and the pane's loading, empty, error and offline states.
import { SpotifyStory, menuAt, spotifyStill } from '../SpotifyStage.jsx';

export default {
  title: 'Apps/Spotify/Browse',
  component: SpotifyStory,
  parameters: { isla: { end: 1.2 } },
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

const browse = (patch) => ({ view: 'browse', ...patch });

export const Home = spotifyStill(
  browse({}),
  'Home: what you were in last, then your top songs. The song playing now carries the equalizer.',
);
export const Search = spotifyStill(
  browse({ query: 'mare' }),
  'Search is accent blind ("mare" finds Maré Alta): artists, songs and albums, with filter chips in place of the tabs.',
);
export const SearchSongs = spotifyStill(
  browse({ query: 'a', filter: 'songs', selected: 1 }),
  'Filtered to songs, the second row picked from the keyboard: tinted, with its Enter hint.',
);
export const Album = spotifyStill(
  browse({ drill: { kind: 'album', id: 'correnteza' } }),
  'An album: the hero with play, shuffle and save, then the numbered songs.',
);
export const Playlist = spotifyStill(
  browse({ drill: { kind: 'playlist', id: 'estrada' }, saved: ['Estrada à noite'] }),
  'A playlist of yours, saved, so the heart is filled.',
);
export const Artist = spotifyStill(
  browse({ drill: { kind: 'artist', id: 'Maré Alta' } }),
  'An artist: round portrait, listeners, follow, your most played, albums and singles.',
);
export const Queue = spotifyStill(
  browse({ tab: 'queue' }),
  'The queue: playing now, what you queued (removable), then what the album plays next, faint and read only.',
);

const song = { key: 't-farol', trackId: 'farol', title: 'Farol Apagado' };
export const TrackMenu = spotifyStill(
  browse({ menu: menuAt(song, 330, 236) }),
  'Right click on a song: play next, queue, go to album or artist, like, share in a submenu.',
);
const queued = { key: 't-cafe-q0', trackId: 'cafe', title: 'Café Frio', queued: 0 };
export const QueuedMenu = spotifyStill(
  browse({ tab: 'queue', menu: menuAt(queued, 330, 236) }),
  'On a queued song the menu ends with Remove from queue, in the danger colour.',
);

export const Loading = spotifyStill(
  browse({ load: 'loading' }),
  'Loading: row shaped placeholders with one slow sweep, not a spinner.',
);
export const Empty = spotifyStill(
  browse({ tab: 'liked', liked: [] }),
  'Empty: says what goes here and how to put it there.',
);
export const NoResults = spotifyStill(
  browse({ query: 'zzq' }),
  'No results: echoes the query and suggests what to try.',
);
export const Failed = spotifyStill(
  browse({ load: 'error' }),
  'Spotify did not answer: a retry, and a reminder nothing is lost.',
);
export const Offline = spotifyStill(
  browse({ load: 'offline' }),
  'Offline: no retry to press, it comes back with the network.',
);
