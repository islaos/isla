// What the shell does when the viewer acts: each handler is a patch on the story's history (open the hub, launch an app, right click menus and their items, the launcher's results).
import { glyphs } from '../../kit/core/glyphs.js';
import { clock } from '../../clock/clock.js';
import { appPages } from '../data/shell-state.js';
import { actionOf } from '../launcher/launcher-model.js';

const header = (text) => ({ header: text });
const line = { separator: true };

// The right click menus (proposed: today only the tray has one, through
// the app's own DBus menu). The header names what the menu acts on.
const menus = {
  app: (app) => [
    header(app.name),
    { text: 'Open', glyph: glyphs.openInNew, action: 'open', shortcut: 'Enter' },
    { text: 'New window', glyph: glyphs.windowNew, action: 'window' },
    ...(app.id === 'browser' ? [{ text: 'Reload', glyph: glyphs.reload, action: 'reload' }] : []),
    { text: 'Unpin from the hub', glyph: glyphs.pin, action: 'unpin' },
    line,
    { text: 'Quit', glyph: glyphs.close, action: 'quit', danger: true, enabled: Boolean(app.running) },
  ],
  glance: (g) => [
    header(g.title),
    { text: 'Open', glyph: glyphs.openInNew, action: 'open' },
    { text: 'Hide from the hub', glyph: glyphs.close, action: 'hide' },
  ],
  tray: (t) => [
    header(t.name),
    { text: 'Open', glyph: glyphs.openInNew, action: 'open' },
    line,
    { text: 'Quit', glyph: glyphs.close, action: 'quit', danger: true },
  ],
  note: (n) => [
    header(n.app),
    { text: 'Open', glyph: glyphs.openInNew, action: 'open' },
    { text: `Mute ${n.app} for an hour`, glyph: glyphs.bellOff, action: 'mute' },
    line,
    { text: 'Dismiss', glyph: glyphs.close, action: 'dismiss' },
  ],
  result: (r) => [
    header(r.name),
    { text: actionOf(r), glyph: glyphs.enter, action: 'run', shortcut: 'Enter' },
    { text: 'Pin to the hub', glyph: glyphs.pin, action: 'pin', enabled: r.kind === 'app' },
  ],
  clip: () => [
    { text: 'Paste', glyph: glyphs.clipboard, action: 'run', shortcut: 'Enter' },
    { text: 'Copy again', glyph: glyphs.copy, action: 'copy' },
    line,
    { text: 'Forget', glyph: glyphs.trash, action: 'forget', danger: true, shortcut: 'Delete' },
  ],
};

const listOf = { app: 'apps', glance: 'glances', tray: 'tray', note: 'notes', clip: 'clips' };

// The thing the open menu points at, read from the state it was opened on.
export function menuTarget(st) {
  if (!st.menu) return null;
  if (st.menu.kind === 'result') return st.menu.item;
  return st[listOf[st.menu.kind]]?.find((x) => x.id === st.menu.id) ?? null;
}

export function menuItems(st) {
  const target = menuTarget(st);
  return target ? menus[st.menu.kind](target) : [];
}

export const toast = (text, glyph = glyphs.check, tone = 'success') => ({
  toast: { text, glyph, tone, at: clock.get().time },
});
export const without = (list, id) => list.filter((x) => x.id !== id);
export const appId = (name) => name.toLowerCase();

// The patch that opens an app inside the island, flying from `from`
// ('hub' or 'launcher', with the result row `sel`).
export function launch(id, from = 'hub', sel = 0) {
  return { view: 'app', app: id, launchFrom: from, launchSel: sel, menu: null, query: '', sel: 0 };
}

// A menu item's effect on the state `st` it was opened on.
export function menuPatch(st, action) {
  const t = menuTarget(st);
  const kind = st.menu.kind;
  const list = listOf[kind];
  const effects = {
    open: () =>
      kind === 'app'
        ? launch(t.id)
        : kind === 'note' && appPages[appId(t.app)]
          ? launch(appId(t.app))
          : toast(`Opening ${t.name ?? t.title}`, glyphs.openInNew, 'neutral'),
    window: () => ({
      apps: st.apps.map((a) => (a.id === t.id ? { ...a, running: true } : a)),
      ...toast(`New ${t.name} window`, glyphs.windowNew, 'neutral'),
    }),
    reload: () => toast('Reloaded', glyphs.reload, 'neutral'),
    unpin: () => ({ apps: without(st.apps, t.id), ...toast(`${t.name} unpinned`, glyphs.pin, 'neutral') }),
    quit: () =>
      kind === 'tray'
        ? { tray: without(st.tray, t.id) }
        : { apps: st.apps.map((a) => (a.id === t.id ? { ...a, running: false } : a)) },
    hide: () => ({ glances: without(st.glances, t.id) }),
    mute: () => ({
      notes: st.notes.filter((n) => n.app !== t.app),
      ...toast(`${t.app} muted for an hour`, glyphs.bellOff, 'neutral'),
    }),
    dismiss: () => ({ notes: without(st.notes, t.id) }),
    run: () => runPatch(st, t, kind === 'clip' ? 'clip' : 'apps'),
    pin: () => ({
      apps: st.apps.some((a) => a.id === t.id) ? st.apps : [...st.apps, t],
      ...toast(`${t.name} pinned`, glyphs.pin, 'neutral'),
    }),
    copy: () => toast('Copied'),
    forget: () => ({ [list]: without(st[list], t.id) }),
  };
  return { menu: null, ...effects[action]?.() };
}

// Enter or a press on a launcher result, per mode.
export function runPatch(_st, item, mode, sel = 0) {
  const close = { view: 'rest', query: '', sel: 0, menu: null };
  if (mode === 'calc') return item == null ? {} : { ...close, ...toast(`Copied ${item}`, glyphs.copy) };
  if (mode === 'emoji') return { ...close, ...toast(`Copied ${item.char}`, glyphs.copy) };
  if (mode === 'clip') return { ...close, ...toast(`Pasted "${item.text}"`, glyphs.clipboard) };
  if (!item) return {};
  if (appPages[item.id]) return launch(item.id, 'launcher', sel);
  return {
    ...close,
    ...toast(`Opening ${item.name} ${item.kind === 'setting' ? 'settings' : ''}`.trim(), glyphs.openInNew, 'neutral'),
  };
}
