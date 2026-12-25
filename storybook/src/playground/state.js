// The playground's one master state and the helpers that fold it: every app keeps its own state under `sub`, a projection turns it into the state that app's own components expect, and the notification engine's timeline is merged in so the island sizes from one history.
import { clock } from '../clock/clock.js';
import { arrive, notifBase, timelineOf as notifTimeline } from '../notifications/data/notif-model.js';
import { notes as noteData, noteApps } from '../notifications/data/notes.js';
import { stateAt } from '../pill/motion/frame.js';
import { shellBase } from '../shell/data/shell-state.js';
import { registry, hubApps, catalog, controlApp } from './apps.jsx';

export { hubApps, catalog, controlApp };

// The kinds the dev panel can send, each cycling through its notes.
export const kinds = [
  { id: 'whatsapp', label: 'WhatsApp', notes: ['ana', 'anaPhotos', 'lena'], app: 'whatsapp' },
  { id: 'slack', label: 'Slack', notes: ['platform', 'long', 'kenjiEarly'], app: 'slack' },
  { id: 'discord', label: 'Discord', notes: ['pixel'], app: 'discord' },
  { id: 'telegram', label: 'Telegram', notes: ['tgDana'], app: 'telegram' },
  { id: 'calendar', label: 'Calendar', notes: ['review'], app: 'calendar' },
  { id: 'system', label: 'System', notes: ['updates'], app: 'settings' },
  { id: 'mail', label: 'Mail', notes: ['invoice'], app: null },
];

const hubNotes = [
  {
    id: 'h1',
    app: 'WhatsApp',
    who: 'Ana Ribeiro',
    body: 'Can you send the deck before four?',
    when: '2 min',
    glyph: noteApps.whatsapp.glyph,
    target: 'whatsapp',
  },
  {
    id: 'h2',
    app: 'Slack',
    who: '#platform',
    body: 'Build is green on main.',
    when: '8 min',
    glyph: noteApps.slack.glyph,
    target: 'slack',
  },
  {
    id: 'h3',
    app: 'Calendar',
    who: 'Design review',
    body: 'Starts at 15:00 in Room 2',
    when: '12 min',
    glyph: noteApps.calendar.glyph,
    target: 'calendar',
  },
];

// The light or dark the island wears, from Settings' own two switches.
export function themeOf(m) {
  const s = m.sub.settings;
  if (s.prefs.scheme === 'light') return 'light';
  if (s.prefs.scheme === 'dark') return 'dark';
  return s.tiles.dark ? 'dark' : 'light';
}

// Both of Settings' switches say the same thing: 'light' or 'dark'.
export const schemePatch = (cur, variant) => ({
  ...cur.sub.settings,
  prefs: { ...cur.sub.settings.prefs, scheme: variant },
  tiles: { ...cur.sub.settings.tiles, dark: variant === 'dark' },
});

export function initialState(variant = 'dark') {
  const sub = {};
  for (const a of Object.values(registry)) sub[a.id] = a.base(variant);
  sub.notif = { ...notifBase, items: [] };
  return {
    ...shellBase,
    apps: hubApps,
    notes: hubNotes,
    catalog,
    launchFrom: null,
    launchSel: 0,
    arrivals: {},
    toast: null,
    undo: null,
    sub,
  };
}

// The app id a master view of `app` belongs to ('control' shares Settings').
export const ownerOf = (app) => (app === 'control' ? 'settings' : app);

// The state `id`'s own components read: its sub-state with the view the
// island's master view implies.
export function project(id, m) {
  const sub = m.sub[id];
  const open = m.view === 'app' && ownerOf(m.app) === id;
  return { ...sub, ...registry[id].view(sub, open, m) };
}

export const projectHistory = (tl, id) => tl.map((e) => ({ at: e.at, state: project(id, e.state) }));

export const notifHistory = (tl) => tl.map((e) => ({ at: e.at, state: e.state.sub.notif }));

// The master history as the island lives it: the notification engine's
// expiry entries merged in, and the master view reading 'notif' while a
// glance or banner shows over the rest pill.
export function timelineOf(raw) {
  const nh = notifTimeline(raw.map((e) => ({ at: e.at, state: e.state.sub.notif })));
  const times = [...new Set([...raw.map((e) => e.at), ...nh.map((e) => e.at)])].sort((a, b) => a - b);
  return times.map((at) => {
    const m = stateAt(raw, at);
    const n = stateAt(nh, at);
    const showing = m.view === 'rest' && (n.view === 'glance' || n.view === 'banner');
    // A pinned pill keeps the expanded form, whatever the pointer does.
    const form = m.sub.settings.prefs.pin ? 'full' : m.form;
    return {
      at,
      state: {
        ...m,
        form,
        view: showing ? 'notif' : m.view,
        sub: { ...m.sub, notif: { ...n, view: showing ? n.view : 'rest' } },
      },
    };
  });
}

const idle = (n) => ({ ...n, view: 'rest', hold: false, menu: null, reply: null, expanded: false });

// The master send: a patch to the master, a function of the latest master,
// or a patch to one app's sub-state. Leaving the rest pill hides any glance.
export function masterSend(send) {
  const wrap = (patch) => (cur) => {
    const next = typeof patch === 'function' ? patch(cur) : patch;
    const leaving = next.view && next.view !== 'rest' && next.view !== 'notif' && cur.sub.notif.view !== 'rest';
    return leaving ? { ...next, sub: { ...(next.sub ?? cur.sub), notif: idle((next.sub ?? cur.sub).notif) } } : next;
  };
  return (patch) => send(wrap(patch));
}

// A send that edits one sub-state: `patch` is a patch (or a function of that
// sub-state) and `extras(cur, merged)` adds master fields, such as closing.
export function subSend(send, id) {
  return (patch) =>
    send((cur) => {
      const prev = cur.sub[id];
      const change = typeof patch === 'function' ? patch(prev) : patch;
      const extras = registry[id]?.closes?.(change, prev, cur) ?? {};
      const merged = { ...prev, ...change };
      return { ...extras, sub: { ...cur.sub, [id]: merged, ...(extras.sub ?? {}) } };
    });
}

// The patch that opens `id` from the hub, the launcher (row `sel`) or
// directly (a notification), on the master state `cur`.
export function openPatch(cur, id, from = 'hub', sel = 0, page) {
  const owner = ownerOf(id);
  const def = registry[owner];
  const sub = { ...cur.sub, [owner]: def.opened?.(cur.sub[owner], id, page) ?? cur.sub[owner] };
  return {
    view: 'app',
    app: id,
    launchFrom: from,
    launchSel: sel,
    menu: null,
    query: '',
    sel: 0,
    hoverStatus: -1,
    form: 'minimal',
    sub,
  };
}

// A note arriving from the dev panel: always on the hub's list, and over the
// pill when the island is at rest and Do not disturb is off.
export function arrivalPatch(cur, kindId) {
  const kind = kinds.find((k) => k.id === kindId);
  const n = cur.arrivals[kindId] ?? 0;
  const id = kind.notes[n % kind.notes.length];
  const note = noteData[id];
  const at = clock.get().time;
  const hub = {
    id: `${id}-${n}-${Math.round(at * 10)}`,
    app: noteApps[note.app].name,
    who: note.from,
    body: note.body,
    when: 'now',
    glyph: noteApps[note.app].glyph,
    target: kind.app,
  };
  const notif = cur.sub.notif;
  const stack = notif.view === 'glance' ? [notif.note, ...notif.stack].filter((x) => x !== id) : [];
  const arrived = arrive({ ...notif, stack }, id, at);
  const showing = cur.view === 'rest' && !cur.dnd;
  return {
    arrivals: { ...cur.arrivals, [kindId]: n + 1 },
    notes: [hub, ...cur.notes].slice(0, 8),
    sub: {
      ...cur.sub,
      notif: showing ? { ...notif, ...arrived, dnd: cur.dnd, menu: null } : { ...notif, items: arrived.items },
    },
  };
}
