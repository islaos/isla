// The Interactive stories' handlers for Isla Spotify, built over useHistory's `send`: playback, seeking, the views, browse's search, tabs and drills, the queue and the right click menu.
import { clock } from '../../clock/clock.js';
import { glyphs } from '../../kit/core/glyphs.js';
import { mediaGlyphs } from '../parts/Transport.jsx';
import { albums, playlists, tracks } from '../data/catalog.js';
import { drillTo, menuPatch, toast } from './spotify-menu.js';
import { elapsedAt, playPatch, seekPatch, togglePatch } from './spotify-model.js';

const now = () => clock.get().time;

// The songs the current context plays, in order.
const contextIds = (st) => albums[st.context]?.tracks.map((t) => t.id) ?? playlists[st.context]?.trackIds ?? [st.track];

// Next: your queue first, then the context, wrapping at its end.
export function nextPatch(st) {
  if (st.queue.length) return { ...playPatch(st.queue[0], now()), queue: st.queue.slice(1) };
  const ids = contextIds(st);
  return playPatch(ids[(ids.indexOf(st.track) + 1) % ids.length], now());
}

// Previous: back to the top after 3 s, else the song before.
export function previousPatch(st) {
  if (elapsedAt(st, now()) > 3) return seekPatch(0, now());
  const ids = contextIds(st);
  return playPatch(ids[Math.max(0, ids.indexOf(st.track) - 1)], now());
}

// Where a right click (or the Menu key) opens, in the stage's box.
export function menuSpot(event, stage) {
  const box = stage.getBoundingClientRect();
  const keyed = event.type === 'keydown' || (event.clientX === 0 && event.clientY === 0);
  const target = event.currentTarget.getBoundingClientRect();
  const x = keyed ? target.left + 24 : event.clientX;
  const y = keyed ? target.bottom + 4 : event.clientY;
  return { x: x - box.left, y: y - box.top, bounds: { width: box.width, height: box.height } };
}

function playerAct(st, send) {
  const repeats = { off: 'all', all: 'one', one: 'off' };
  return {
    toggle: () => send({ ...togglePatch(st, now()), nothing: false }),
    next: () => send(nextPatch(st)),
    previous: () => send(previousPatch(st)),
    shuffle: () => send({ shuffle: !st.shuffle }),
    repeat: () => send({ repeat: repeats[st.repeat ?? 'off'] }),
    seek: (pos) => send(seekPatch(pos, now())),
    like: () =>
      send({ liked: st.liked.includes(st.track) ? st.liked.filter((x) => x !== st.track) : [...st.liked, st.track] }),
    volume: (v) => send({ volume: v, muted: false }),
    mute: () => send({ muted: !st.muted }),
    lyrics: () => send({ view: 'lyrics', menu: null }),
    queue: () => send({ view: 'browse', tab: 'queue', drill: null, query: '', selected: -1, menu: null }),
    search: () => send({ view: 'browse', drill: null, selected: -1, menu: null }),
    artist: () => send(drillTo(st, 'artist', tracks[st.track].artist)),
    album: () => send(drillTo(st, 'album', tracks[st.track].album)),
  };
}

function browseAct(st, send, stage) {
  return {
    query: (q) => send({ query: q, drill: null, selected: -1, filter: q ? st.filter : 'all' }),
    tab: (id) => send({ tab: id, selected: -1 }),
    filter: (id) => send({ filter: id, selected: -1 }),
    back: () => send({ drill: st.drill?.back ?? null, selected: -1 }),
    close: () => send({ view: 'player', menu: null }),
    select: (i) => send({ selected: i }),
    open: (target) => send(drillTo(st, target.kind, target.id)),
    play: (item) => send(playPatch(item.trackId, now(), item.context ?? tracks[item.trackId].album)),
    unqueue: (i) =>
      send({
        queue: st.queue.filter((_, j) => j !== i),
        ...toast(`Removed ${tracks[st.queue[i]].title} from the queue`, glyphs.close, 'neutral'),
        undo: { queue: st.queue },
      }),
    retry: () => send({ load: 'loading' }),
    menu: (e, item) => {
      e.preventDefault();
      send({ menu: { item, ...menuSpot(e, stage.current) } });
    },
    hero: {
      play: (item) =>
        send(
          st.context === item.context && !st.nothing
            ? togglePatch(st, now())
            : playPatch(item.first, now(), item.context),
        ),
      shuffle: (item) => send({ ...playPatch(item.first, now(), item.context), shuffle: true }),
      save: (item) =>
        send({
          saved: (st.saved ?? []).includes(item.title)
            ? st.saved.filter((x) => x !== item.title)
            : [...(st.saved ?? []), item.title],
          ...toast(
            item.kind === 'Artist' ? `Following ${item.title}` : `Saved ${item.title}`,
            mediaGlyphs.heart,
            'neutral',
          ),
        }),
    },
  };
}

// `st` the state now, `send` from useHistory, `stage` a ref to the
// positioned element the menu draws in.
export function spotifyAct(st, send, stage) {
  const player = playerAct(st, send);
  const browse = browseAct(st, send, stage);
  return {
    player,
    browse: { ...browse, mini: { open: () => send({ view: 'player' }), toggle: player.toggle, next: player.next } },
    lyrics: { close: () => send({ view: 'player' }), seek: player.seek, toggle: player.toggle },
    glance: { open: () => send({ view: 'player' }), toggle: player.toggle, next: player.next },
    trigger: (item) => send(menuPatch(st, item.action)),
    closeMenu: () => send({ menu: null }),
    playLiked: () => send(playPatch(playlists.liked.trackIds[0], now(), 'liked')),
    undo: () => send({ ...st.undo, undo: null, toast: null }),
    escape: () => send(st.view === 'player' ? { view: 'glance' } : { view: 'player', menu: null }),
  };
}
