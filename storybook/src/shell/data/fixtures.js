// Fictional content every shell screen shares: the time, workspaces, media, glances, apps, notifications and launcher results (the site is public, so no real people).
import { glyphs } from '../../kit/core/glyphs.js';

export const now = {
  clock: '14:32',
  date: 'Thursday, 19 December',
  weather: '18°',
  sky: 'Cloudy',
  skyGlyph: glyphs.cloudy,
};

// Five workspaces: 2 is on screen, 1 to 3 hold windows, 4 asks for attention.
export const workspaces = [
  { id: 1, occupied: true },
  { id: 2, occupied: true },
  { id: 3, occupied: true },
  { id: 4, occupied: true, urgent: true },
  { id: 5, occupied: false },
];

export const media = {
  title: 'Slow Harbour',
  artist: 'The Quiet Fields',
  device: 'Desk speakers',
  elapsed: '1:42',
  length: '3:58',
  fraction: 0.43,
  playing: true,
};

// The hub's glance tiles (HubGrid): a title, a value line and a glyph.
export const glances = [
  { id: 'calendar', title: 'Design review', detail: 'In 28 min', glyph: glyphs.calendarToday, tone: 3 },
  { id: 'timer', title: 'Tea', detail: '03:12 left', glyph: glyphs.timer, tone: 2 },
  { id: 'weather', title: '18° Cloudy', detail: 'Rain at 17:00', glyph: glyphs.cloudy, tone: 0 },
  { id: 'battery', title: 'Headphones', detail: '72%', glyph: glyphs.bluetooth, tone: 1 },
  { id: 'focus', title: 'Focus', detail: 'Until 16:00', glyph: glyphs.focus, tone: 4 },
];

// The pinned apps (AppGrid), each {id, name, glyph, tone, running, badge}.
export const hubApps = [
  { id: 'files', name: 'Files', glyph: glyphs.folder, tone: 0, running: true },
  { id: 'browser', name: 'Browser', glyph: glyphs.web, tone: 0, running: true },
  { id: 'chat', name: 'Chat', glyph: glyphs.send, tone: 1, running: true, badge: 3 },
  { id: 'mail', name: 'Mail', glyph: glyphs.mail, tone: 4, badge: 12 },
  { id: 'calendar', name: 'Calendar', glyph: glyphs.calendarToday, tone: 3 },
  { id: 'notes', name: 'Notes', glyph: glyphs.noteText, tone: 2 },
  { id: 'music', name: 'Music', glyph: glyphs.music, tone: 1, running: true },
];

// Apps with a tray icon (TrayRow): {id, name, glyph}.
export const trayApps = [
  { id: 'sync', name: 'Cloud folder, up to date', glyph: glyphs.sync },
  { id: 'vpn', name: 'Office VPN, connected', glyph: glyphs.vpn },
  { id: 'keyboard', name: 'Keyboard layout: US', glyph: glyphs.keyboard },
];

export const notifications = [
  {
    id: 'n1',
    app: 'Chat',
    who: 'Ana Ribeiro',
    body: 'Can you send the deck before four?',
    when: '2 min',
    glyph: glyphs.send,
  },
  {
    id: 'n2',
    app: 'Calendar',
    who: 'Design review',
    body: 'Starts at 15:00 in Room 2',
    when: '12 min',
    glyph: glyphs.calendarToday,
  },
  {
    id: 'n3',
    app: 'Mail',
    who: 'Tomas Vale',
    body: 'Draft for the spring newsletter',
    when: '1 h',
    glyph: glyphs.mail,
  },
];

// Notes the launched app shows.
export const notes = [
  { id: 'a', title: 'Spring newsletter', detail: 'Edited 10 min ago' },
  { id: 'b', title: 'Trip to the coast', detail: 'Packing list, 12 items' },
  { id: 'c', title: 'Reading list', detail: 'Three books left' },
  { id: 'd', title: 'Design review notes', detail: 'Yesterday' },
];

// The launcher's app results for "no": [{id, name, detail, glyph, tone, open}].
export const launcherApps = [
  { id: 'notes', name: 'Notes', detail: 'Write and keep notes', glyph: glyphs.noteText, tone: 2, open: false },
  { id: 'notifications', name: 'Notifications', detail: 'Settings', glyph: glyphs.bell, tone: 0, open: false },
  { id: 'nowplaying', name: 'Now playing', detail: 'Music, Slow Harbour', glyph: glyphs.music, tone: 1, open: true },
];

export const clipboard = [
  { id: 'c1', text: 'Room 2, third floor', detail: 'Text, 2 min ago', glyph: glyphs.noteText },
  { id: 'c2', text: 'harbour-sketch.png', detail: 'Image, 9 min ago', glyph: glyphs.image },
  { id: 'c3', text: 'Meet at the north entrance at 9', detail: 'Text, 1 h ago', glyph: glyphs.noteText },
];

export const emoji = ['😀', '😂', '🥲', '😍', '🤔', '😴', '👍', '👏', '🙏', '🔥', '✨', '🎉', '☕', '🌧️', '🌊', '📎'];
