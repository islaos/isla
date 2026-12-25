// The Interactive stories' handlers for YouTube Music over useHistory's `send`: the guide's pages, opening and going back, search, playback from the bar, the now playing page's panels, the row menu and undo.
import { clock } from '../../clock/clock.js';
import { tracks } from '../data/catalog.js';
import { mediaGlyphs } from '../parts/Transport.jsx';
import { menuSpot, nextPatch, previousPatch } from '../spotify/spotify-act.js';
import { menuPatch, toast } from '../spotify/spotify-menu.js';
import { playPatch, seekPatch, togglePatch } from '../spotify/spotify-model.js';
import { songsOf } from './yt-model.js';

const now = () => clock.get().time;

// Where the page is now, kept so Back returns to it.
const here = (st) => ({ page: st.page, open: st.open, query: st.query, back: st.back });

const toggleIn = (list, x) => (list.includes(x) ? list.filter((y) => y !== x) : [...list, x]);

// A search that led somewhere joins the recent ones, newest first.
const remember = (st) =>
  st.page === 'search' && st.query.trim()
    ? { recent: [st.query.trim(), ...st.recent.filter((q) => q !== st.query.trim())].slice(0, 5) }
    : {};

function navAct(st, send) {
  const open = (target) => send({ page: 'open', open: target, back: here(st), menu: null, ...remember(st) });
  return {
    page: (id) => send({ page: id, open: null, back: null, menu: null }),
    open,
    back: () => st.back && send({ ...st.back, menu: null }),
    query: (q) =>
      send({
        query: q,
        page: 'search',
        open: null,
        filter: q ? st.filter : 'all',
        ...(st.page === 'search' ? {} : { back: here(st) }),
      }),
    filter: (id) => send({ filter: id }),
    mood: (id) => send({ mood: id }),
    clearRecent: () =>
      send({
        recent: [],
        undo: { recent: st.recent },
        ...toast('Cleared recent searches', mediaGlyphs.history, 'neutral'),
      }),
    forget: (q) => send({ recent: st.recent.filter((x) => x !== q) }),
    retry: () => send({ load: null }),
  };
}

// The hero of an album, playlist or artist page: Play (or pause the one
// playing), Shuffle, and Save or Follow.
function heroAct(st, send, at) {
  const saveText = (saved, title, kind) =>
    saved ? `Removed ${title}` : kind === 'Artist' ? `Following ${title}` : `Saved ${title} to your library`;
  return {
    play: ({ context, first }) =>
      send(st.context === context && !st.nothing ? togglePatch(st, at) : playPatch(first, at, context)),
    shuffle: ({ context, first }) =>
      send({
        ...playPatch(first, at, context),
        shuffle: true,
        ...toast('Shuffle is on', mediaGlyphs.shuffle, 'neutral'),
      }),
    save: ({ title, kind }) => {
      const saved = (st.saved ?? []).includes(title);
      send({
        saved: toggleIn(st.saved ?? [], title),
        ...toast(saveText(saved, title, kind), mediaGlyphs.heart, 'neutral'),
      });
    },
  };
}

// Playback from anywhere: a song, a set, the open page, and the bar's controls.
function playAct(st, send) {
  const at = now();
  const start = (ids, context, extra = {}) => ids.length && send({ ...playPatch(ids[0], at, context), ...extra });
  return {
    play: (item) =>
      send({ ...playPatch(item.trackId, at, item.context ?? tracks[item.trackId].album), ...remember(st) }),
    playAll: (ids) =>
      start(ids, tracks[ids[0]].album, {
        queue: ids.slice(1),
        ...toast(`Playing ${ids.length} quick picks`, mediaGlyphs.queue, 'neutral'),
      }),
    playOpen: (target) =>
      start(
        songsOf(target, st.liked),
        target.kind === 'artist' ? tracks[songsOf(target)[0]].album : target.id,
        remember(st),
      ),
    toggle: () => send(togglePatch(st, at)),
    next: () => send(nextPatch(st)),
    previous: () => send(previousPatch(st)),
    seek: (pos) => send(seekPatch(pos, at)),
    like: () =>
      send({
        liked: toggleIn(st.liked, st.track),
        ...toast(
          st.liked.includes(st.track) ? 'Removed from Liked Songs' : 'Saved to Liked Songs',
          mediaGlyphs.heart,
          'neutral',
        ),
      }),
    autoplay: () => send({ autoplay: !st.autoplay }),
    hero: heroAct(st, send, at),
  };
}

// `st` the state now, `send` from useHistory, `stage` the menu's box.
export function ytAct(st, send, stage) {
  const nav = navAct(st, send);
  const play = playAct(st, send);
  const toPlayer = (panel) =>
    send({ page: 'player', panel, back: st.page === 'player' ? st.back : here(st), menu: null });
  const leavePlayer = () => send(st.back ? { ...st.back, menu: null } : { page: 'home', open: null, back: null });
  return {
    ...nav,
    ...play,
    menu: (e, item) => {
      e.preventDefault();
      send({ menu: { item, ...menuSpot(e, stage.current) } });
    },
    bar: {
      ...play,
      open: () => (st.page === 'player' ? leavePlayer() : toPlayer(st.panel)),
      panel: (id) => (st.page === 'player' && st.panel === id ? leavePlayer() : toPlayer(id)),
    },
    panel: (id) => send({ panel: id }),
    trigger: (item) => {
      const tr = tracks[st.menu?.item?.trackId];
      if (item.action === 'album') return nav.open({ kind: 'album', id: tr.album });
      if (item.action === 'artist') return nav.open({ kind: 'artist', id: tr.artist });
      return send(menuPatch(st, item.action));
    },
    closeMenu: () => send({ menu: null }),
    undo: () => send({ ...st.undo, undo: null, toast: null }),
    escape: () => (st.page === 'player' ? leavePlayer() : st.back ? nav.back() : null),
  };
}
