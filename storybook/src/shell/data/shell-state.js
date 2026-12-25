// The whole shell's starting state for the island stories (rest, hub, app and launcher views), and the page each launched app shows.
import { glyphs } from '../../kit/core/glyphs.js';
import { clipboard, glances, hubApps, notes, notifications, now, trayApps, workspaces } from './fixtures.js';

// `view` is 'rest', 'hub', 'app' or 'launcher'; the rest fields are
// RestRow's, the hub's follow ExpandedView; `menu` an open context menu
// ({kind, id, x, y, bounds}); `query`, `mode`, `sel` the launcher's.
export const shellBase = {
  view: 'rest',
  form: 'minimal',
  workspaces,
  active: 2,
  media: true,
  playing: true,
  inUse: [],
  micMuted: false,
  awake: false,
  dnd: false,
  game: false,
  now,
  status: { wifi: true, volume: 0.62, muted: false, bluetooth: true },
  hoverStatus: -1,
  glances,
  apps: hubApps,
  tray: trayApps,
  notes: notifications,
  expanded: false,
  fresh: true,
  app: null,
  menu: null,
  query: '',
  mode: 'apps',
  sel: 0,
  clips: clipboard,
};

const page = (detail, items, glyph) => ({
  detail,
  items: items.map(([title, sub], i) => ({ id: `${i}`, title, detail: sub, glyph })),
});

// What each app opens to: a line under its name and a list.
export const appPages = {
  notes: { detail: '4 notes, synced', items: notes.map((n) => ({ ...n, glyph: glyphs.noteText })) },
  mail: page(
    '12 unread',
    [
      ['Spring newsletter draft', 'Tomas Vale, 1 h'],
      ['Room booking confirmed', 'Front desk, 3 h'],
      ['Weekly summary', 'Team, yesterday'],
    ],
    glyphs.mail,
  ),
  chat: page(
    '3 unread in 2 chats',
    [
      ['Ana Ribeiro', 'Can you send the deck before four?'],
      ['Design team', 'Iris: new sketches are up'],
      ['Kenji Ota', 'Thanks, see you there'],
    ],
    glyphs.send,
  ),
  files: page(
    'Recent',
    [
      ['harbour-sketch.png', 'Pictures, 9 min ago'],
      ['newsletter.md', 'Documents, 1 h ago'],
      ['budget-2027.ods', 'Documents, yesterday'],
    ],
    glyphs.folder,
  ),
  calendar: page(
    'Today',
    [
      ['Design review', '15:00, Room 2'],
      ['Tea with Lena', '17:30'],
      ['Yoga', '19:00'],
    ],
    glyphs.calendarToday,
  ),
  browser: page(
    'Open tabs',
    [
      ['Weather, coast', 'forecast'],
      ['Tide tables', 'harbour guide'],
      ['Train times', 'timetable'],
    ],
    glyphs.web,
  ),
  music: page(
    'Slow Harbour, The Quiet Fields',
    [
      ['Slow Harbour', '3:58'],
      ['Low Tide', '4:12'],
      ['Paper Boats', '3:21'],
    ],
    glyphs.music,
  ),
};
