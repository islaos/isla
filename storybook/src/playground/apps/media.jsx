// The two music apps, Spotify and YT Music, over the media area's own surfaces and handlers.
import { glyphs } from '../../kit/core/glyphs.js';
import { SpotifySurface } from '../../media/spotify/SpotifyStage.jsx';
import { spotifyAct } from '../../media/spotify/spotify-act.js';
import { menuItems as songMenu } from '../../media/spotify/spotify-menu.js';
import { sizeOf as spotifySizeOf, spotifyBase } from '../../media/spotify/spotify-model.js';
import { YtSurface } from '../../media/ytmusic/YtStage.jsx';
import { ytAct } from '../../media/ytmusic/yt-act.js';
import { ytBase, ytSizeOf } from '../../media/ytmusic/yt-model.js';
import { toHub } from './shared.jsx';

export const spotify = {
  id: 'spotify',
  name: 'Spotify',
  glyph: glyphs.spotify,
  tone: 1,
  base: () => ({ ...spotifyBase }),
  view: (sub, open) => ({ view: open ? (sub.view === 'glance' ? 'player' : sub.view) : 'glance' }),
  closes: (patch) => (patch.view === 'glance' ? toHub : {}),
  size: (p) => spotifySizeOf(p),
  act: (p, send, stage) => spotifyAct(p, send, stage),
  keys: () => () => {},
  layered: (p) => p.view !== 'player',
  escape: (_p, act) => act.escape?.(),
  menu: (p) => ({ open: Boolean(p.menu), items: songMenu(p), label: 'Song actions' }),
  toast: (p) => (p.toast ? { ...p.toast, undo: Boolean(p.undo) } : null),
  Surface: ({ history, time, state, act, body }) => (
    <SpotifySurface history={history} time={time} state={state} act={act} body={body} glance={false} />
  ),
};

export const ytmusic = {
  id: 'ytmusic',
  name: 'YT Music',
  glyph: glyphs.playlist,
  tone: 2,
  base: () => ({ ...ytBase }),
  view: (_sub, open) => ({ view: open ? 'app' : 'glance' }),
  closes: (patch) => (patch.view === 'glance' ? toHub : {}),
  size: (p) => ytSizeOf(p),
  act: (p, send, stage) => ytAct(p, send, stage),
  keys: () => () => {},
  layered: (p) => p.page === 'player' || Boolean(p.back),
  escape: (_p, act) => act.escape?.(),
  menu: (p) => ({ open: Boolean(p.menu), items: songMenu(p), label: 'Song actions' }),
  toast: (p) => (p.toast ? { ...p.toast, undo: Boolean(p.undo) } : null),
  Surface: ({ history, time, state, act, body }) => (
    <YtSurface history={history} time={time} state={state} act={act} body={body} glance={false} />
  ),
};
