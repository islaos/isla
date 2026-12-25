// The right click menus on Spotify rows (a song, an album or playlist, an artist), each item's effect as a state patch, and the toast patch they share.
import { clock } from '../../clock/clock.js';
import { glyphs } from '../../kit/core/glyphs.js';
import { albums, artists, playlists, tracks } from '../data/catalog.js';
import { mediaGlyphs } from '../parts/Transport.jsx';
import { playPatch } from './spotify-model.js';

export const toast = (text, glyph = glyphs.check, tone = 'success') => ({
  toast: { text, glyph, tone, at: clock.get().time },
});

// The song ids an album, a playlist or an artist plays, in order.
export function idsOf(open) {
  if (!open) return [];
  if (open.kind === 'album') return albums[open.id]?.tracks.map((t) => t.id) ?? [];
  if (open.kind === 'playlist') return playlists[open.id]?.trackIds ?? [];
  return artists[open.id]?.top ?? [];
}

function songItems(st, item) {
  const tr = tracks[item.trackId];
  const liked = st.liked.includes(item.trackId);
  return [
    { header: tr.title },
    { text: 'Play next', glyph: mediaGlyphs.playlistPlus, action: 'next' },
    { text: 'Add to queue', glyph: mediaGlyphs.queue, shortcut: 'Q', action: 'queue' },
    { separator: true },
    { text: 'Go to album', glyph: mediaGlyphs.album, action: 'album' },
    { text: 'Go to artist', glyph: mediaGlyphs.artist, action: 'artist' },
    { separator: true },
    {
      text: liked ? 'Remove from Liked Songs' : 'Save to Liked Songs',
      glyph: liked ? mediaGlyphs.heartFilled : mediaGlyphs.heart,
      shortcut: 'L',
      action: 'like',
    },
    {
      text: 'Share',
      glyph: mediaGlyphs.share,
      sub: [
        { text: 'Copy song link', glyph: glyphs.link, action: 'link' },
        { text: 'Copy credits', glyph: glyphs.copy, action: 'credits' },
      ],
    },
    ...(item.queued != null
      ? [
          { separator: true },
          { text: 'Remove from queue', glyph: mediaGlyphs.playlistRemove, danger: true, action: 'unqueue' },
        ]
      : []),
  ];
}

function collectionItems(st, item) {
  const artist = item.open.kind === 'artist';
  const saved = (st.saved ?? []).includes(item.title);
  return [
    { header: item.title },
    { text: 'Play', glyph: glyphs.play, action: 'play' },
    { text: 'Add to queue', glyph: mediaGlyphs.queue, action: 'queueAll' },
    { text: 'Start radio', glyph: mediaGlyphs.radio, action: 'radio' },
    { separator: true },
    {
      text: artist ? (saved ? 'Unfollow' : 'Follow') : saved ? 'Remove from Your Library' : 'Save to Your Library',
      glyph: artist ? mediaGlyphs.artist : mediaGlyphs.heart,
      action: 'save',
    },
    { text: 'Copy link', glyph: glyphs.link, action: 'link' },
  ];
}

// The items for the menu open on `st`.
export function menuItems(st) {
  const item = st.menu?.item;
  if (!item) return [];
  if (item.trackId) return songItems(st, item);
  if (item.open) return collectionItems(st, item);
  return [{ header: item.title }, { text: 'Open in Spotify', glyph: glyphs.openInNew, action: 'external' }];
}

const titleOf = (d) => albums[d.id]?.title ?? playlists[d.id]?.title ?? d.id;

// The patch that opens an album, a playlist or an artist in browse, with
// a way back to where it was opened from.
export const drillTo = (st, kind, id) => ({
  view: 'browse',
  drill: { kind, id, back: st.view === 'browse' && st.drill ? { ...st.drill, title: titleOf(st.drill) } : null },
  selected: -1,
  menu: null,
});

const toggle = (list, x) => (list.includes(x) ? list.filter((y) => y !== x) : [...list, x]);

// The patch for menu item `action` on the row the menu was opened on.
export function menuPatch(st, action) {
  const item = st.menu?.item ?? {};
  const tr = tracks[item.trackId];
  const at = clock.get().time;
  const drill = (kind, id) => drillTo(st, kind, id);
  const effects = {
    next: () => ({
      queue: [item.trackId, ...st.queue],
      ...toast(`${tr.title} plays next`, mediaGlyphs.playlistPlus, 'neutral'),
    }),
    queue: () => ({
      queue: [...st.queue, item.trackId],
      ...toast(`Added ${tr.title} to the queue`, mediaGlyphs.queue, 'neutral'),
    }),
    queueAll: () => ({
      queue: [...st.queue, ...idsOf(item.open)],
      ...toast(`Added ${item.title} to the queue`, mediaGlyphs.queue, 'neutral'),
    }),
    album: () => drill('album', tr.album),
    artist: () => drill('artist', tr.artist),
    like: () => ({
      liked: toggle(st.liked, item.trackId),
      ...toast(
        st.liked.includes(item.trackId) ? 'Removed from Liked Songs' : 'Saved to Liked Songs',
        mediaGlyphs.heart,
        'neutral',
      ),
    }),
    unqueue: () => ({
      queue: st.queue.filter((_, i) => i !== item.queued),
      ...toast(`Removed ${tr.title} from the queue`, mediaGlyphs.playlistRemove, 'neutral'),
      undo: { queue: st.queue },
    }),
    play: () =>
      playPatch(idsOf(item.open)[0], at, item.open.kind === 'artist' ? artists[item.open.id].albums[0] : item.open.id),
    radio: () => toast(`${item.title} radio is starting`, mediaGlyphs.radio, 'neutral'),
    save: () => ({
      saved: toggle(st.saved ?? [], item.title),
      ...toast(
        (st.saved ?? []).includes(item.title) ? `Removed ${item.title}` : `Saved ${item.title}`,
        mediaGlyphs.heart,
        'neutral',
      ),
    }),
    link: () => toast('Link copied', glyphs.link),
    credits: () => toast('Credits copied', glyphs.copy),
    external: () => toast(`Opening ${item.title} in Spotify`, glyphs.openInNew, 'neutral'),
  };
  return { menu: null, undo: null, ...effects[action]?.() };
}
