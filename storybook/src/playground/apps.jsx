// The playground's app registry: for each island app, how its own state projects from the master one, how big its body is, its handlers, its Esc layers, its right click menu, its toast and the surface it draws, all reused from the area's own modules.
import { glyphs } from '../kit/core/glyphs.js';
import { chats } from './apps/chats.jsx';
import { calendar, files } from './apps/desk.jsx';
import { spotify, ytmusic } from './apps/media.jsx';
import { settings } from './apps/settings.jsx';

export const registry = Object.fromEntries(
  [...chats, spotify, ytmusic, calendar, files, settings].map((a) => [a.id, a]),
);

// The nine tiles on the hub, in the order they sit.
const order = ['whatsapp', 'slack', 'discord', 'telegram', 'spotify', 'ytmusic', 'calendar', 'files', 'settings'];
export const hubApps = order.map((id) => {
  const a = registry[id];
  return {
    id,
    name: a.name,
    glyph: a.glyph,
    tone: a.tone,
    running: id === 'spotify',
    badge: id === 'whatsapp' ? 3 : undefined,
  };
});

export const controlApp = { id: 'control', name: 'Control center', glyph: glyphs.settings, tone: 2 };

// What the launcher searches: the nine apps, the Control center, and a few of Settings' pages.
export const catalog = [
  ...hubApps.map((a) => ({ ...a, kind: 'app', detail: 'App, opens in the island', island: true })),
  { ...controlApp, kind: 'app', detail: 'Quick settings, opens in the island', island: true },
  { id: 'sound', name: 'Sound', detail: 'Settings', glyph: glyphs.volumeHigh, tone: 0, kind: 'setting' },
  { id: 'displays', name: 'Displays', detail: 'Settings', glyph: glyphs.monitor, tone: 0, kind: 'setting' },
  {
    id: 'network',
    name: 'Network',
    detail: 'Settings',
    glyph: glyphs.wifi ?? glyphs.settings,
    tone: 0,
    kind: 'setting',
  },
  {
    id: 'appearance',
    name: 'Appearance',
    detail: 'Settings, light and dark',
    glyph: glyphs.settings,
    tone: 0,
    kind: 'setting',
  },
  { id: 'keyboard', name: 'Keyboard', detail: 'Settings', glyph: glyphs.keyboard, tone: 0, kind: 'setting' },
];
