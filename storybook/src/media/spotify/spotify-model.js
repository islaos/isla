// Isla Spotify's state in story time: the island's size per view, where the flying cover sits in each, the playhead, and the base state every story patches.
import { tracks } from '../data/catalog.js';

// spotify-final SPEC: the player 580 x 200 (238 with the lyric strip,
// 212 when nothing plays), radius 32; browse and lyrics 580 x 458, radius
// 30. The glance (proposed widths): 32 tall on the resting pill, 56 when
// it is the page on screen.
export const spotifySpec = {
  width: 580,
  player: { height: 200, strip: 238, idle: 212, radius: 32 },
  browse: {
    height: 458,
    radius: 30,
    field: 52,
    tabs: 34,
    pane: { x: 8, y: 92, w: 564, h: 288 },
    mini: { x: 10, y: 388, w: 560, h: 60 },
  },
  lyrics: { height: 458, radius: 30, head: 68 },
  glance: { compact: { w: 224, h: 32, r: 16 }, row: { w: 384, h: 56, r: 26 } },
  springs: { cover: { response: 0.46, dampingFraction: 0.82 } },
  crossfadeMs: 360,
  crossfadeFrom: 1.08,
};

const s = spotifySpec;

export const spotifyBase = {
  view: 'player',
  glance: 'compact',
  tab: 'home',
  query: '',
  drill: null,
  track: 'sal',
  context: 'correnteza',
  playing: true,
  pos: 34,
  posAt: 0,
  shuffle: false,
  repeat: 'off',
  volume: 0.72,
  muted: false,
  liked: ['sal', 'cafe', 'weightless', 'still', 'prism'],
  queue: ['cafe', 'weightless'],
  load: null,
  nothing: false,
  strip: true,
  selected: -1,
};

// The island's target for a state, for islandAt.
export function sizeOf(state) {
  if (state.view === 'glance') {
    const g = s.glance[state.glance] ?? s.glance.compact;
    return { activity: 'pager', w: g.w, h: g.h, r: g.r };
  }
  if (state.view === 'browse') return { activity: 'app', w: s.width, h: s.browse.height, r: s.browse.radius };
  if (state.view === 'lyrics') return { activity: 'app', w: s.width, h: s.lyrics.height, r: s.lyrics.radius };
  const h = state.nothing ? s.player.idle : state.strip ? s.player.strip : s.player.height;
  return { activity: 'app', w: s.width, h, r: s.player.radius };
}

export const viewWidth = (state) => sizeOf(state).w;

// The cover's spot in a view, from the body's top centre: {x, y, size, r}.
export function coverSpot(state) {
  const w = viewWidth(state);
  const at = (x, y, size, r) => ({ x: x - w / 2, y, size, r });
  if (state.view === 'glance') return state.glance === 'row' ? at(10, 8, 40, 10) : at(6, 5, 22, 6);
  if (state.view === 'browse') return at(s.browse.mini.x + 10, s.browse.mini.y + 10, 40, 8);
  if (state.view === 'lyrics') return at(20, 12, 44, 10);
  return at(20, 18, 72, 14);
}

// The playhead at `time` (seconds into the track): `pos` was set at
// `posAt` and runs on while playing, held at the track's end.
export function elapsedAt(state, time) {
  const length = tracks[state.track]?.length ?? 1;
  const run = state.playing ? Math.max(0, time - (state.posAt ?? 0)) : 0;
  return Math.min(length, (state.pos ?? 0) + run);
}

// A patch that seeks to `pos` now (`at` the clock time).
export const seekPatch = (pos, at) => ({ pos, posAt: at });

// A patch that keeps the playhead where it is while `playing` flips.
export const togglePatch = (state, at) => ({ playing: !state.playing, pos: elapsedAt(state, at), posAt: at });

// A patch that starts `track` from the top now.
export const playPatch = (track, at, context) => ({
  track,
  playing: true,
  pos: 0,
  posAt: at,
  nothing: false,
  ...(context ? { context } : {}),
});
