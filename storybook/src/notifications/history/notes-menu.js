// The quick actions a right click opens on a notification (the glance, the banner or a history row) and what each one does to the state.
import { glyphs } from '../../kit/core/glyphs.js';
import { canReply, noteApps, notes } from '../data/notes.js';

const reply = 0xf045a;

// QuickActions in glances/notification (Reply, Mark as read, Dismiss)
// plus Mute for an hour and the app's settings (proposed).
export function noteMenu(st) {
  const ids = st.menu?.ids ?? [];
  if (!ids.length) return [];
  const id = ids[0];
  const unread = st.items.some((i) => ids.includes(i.id) && i.unread);
  const many = ids.length > 1;
  return [
    { header: many ? `${notes[id].from}, ${ids.length}` : notes[id].from },
    ...(canReply(id) ? [{ text: 'Reply', glyph: reply, shortcut: 'R', action: 'reply' }] : []),
    { text: unread ? 'Mark as read' : 'Mark as unread', glyph: glyphs.check, action: 'read' },
    { text: `Mute ${noteApps[notes[id].app].name} for 1 hour`, glyph: glyphs.bellOff, action: 'mute' },
    { separator: true },
    { text: `${noteApps[notes[id].app].name} notification settings`, glyph: glyphs.settings, action: 'settings' },
    { text: many ? 'Dismiss all' : 'Dismiss', glyph: glyphs.close, shortcut: 'Del', danger: true, action: 'dismiss' },
  ];
}

// Marks `ids` read (or unread when every one is already read).
export function readPatch(st, ids) {
  const unread = st.items.some((i) => ids.includes(i.id) && i.unread);
  return { items: st.items.map((i) => (ids.includes(i.id) ? { ...i, unread: !unread } : i)) };
}
