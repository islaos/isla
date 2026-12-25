// The Interactive stories' handlers for every shell view, built over `send`: the hub's buttons, the launcher's field and results, the open app, and the right click menus placed on the stage.
import { glyphs } from '../../kit/core/glyphs.js';
import { appPages } from '../data/shell-state.js';
import { appId, launch, menuPatch, runPatch, toast, without } from './shell-actions.js';

// Where a right click (or the Menu key) opens, in the stage's box: at the
// pointer, or under the focused element from the keyboard.
export function menuSpot(event, stage) {
  const box = stage.getBoundingClientRect();
  const keyed = event.type === 'keydown' || (event.clientX === 0 && event.clientY === 0);
  const target = event.currentTarget.getBoundingClientRect();
  const x = keyed ? target.left + 8 : event.clientX;
  const y = keyed ? target.bottom + 4 : event.clientY;
  return { x: x - box.left, y: y - box.top, bounds: { width: box.width, height: box.height } };
}

const clamp = (v) => Math.max(0, Math.min(1, v));

function hubAct(st, send, stage) {
  const menu = (e, kind, item) => {
    e.preventDefault();
    send({ menu: { kind, id: item.id, item: kind === 'result' ? item : undefined, ...menuSpot(e, stage.current) } });
  };
  const cleared = st.notes;
  return {
    hoverStatus: (i) => send({ hoverStatus: i }),
    toggleStatus: (key) => send({ status: { ...st.status, [key]: !st.status[key] } }),
    volume: (d) => send({ status: { ...st.status, muted: false, volume: clamp(st.status.volume + d) } }),
    togglePlay: () => send({ playing: !st.playing }),
    skip: (dir) => send(toast(dir > 0 ? 'Next: Low Tide' : 'Back to the start', glyphs.music, 'neutral')),
    seek: (f) => send({ fraction: f }),
    openGlance: (g) =>
      send(toast(g ? `Opening ${g.title}` : 'Every glance opens in the full view', glyphs.openInNew, 'neutral')),
    openApp: (app) => send(launch(app.id)),
    menu,
    openTray: (t) => send(toast(`Opening ${t.name.split(',')[0]}`, glyphs.openInNew, 'neutral')),
    tool: (id) =>
      id === 'search'
        ? send({ view: 'launcher', query: '', sel: 0, menu: null })
        : send(toast(`${id[0].toUpperCase()}${id.slice(1)} opens in its own window`, glyphs.openInNew, 'neutral')),
    openNote: (n) =>
      send(appPages[appId(n.app)] ? launch(appId(n.app)) : toast(`Opening ${n.app}`, glyphs.openInNew, 'neutral')),
    dismiss: (n) => send({ notes: without(st.notes, n.id) }),
    expand: () => send({ expanded: !st.expanded }),
    toggleDnd: () => send({ dnd: !st.dnd }),
    clear: () =>
      send({
        notes: [],
        expanded: false,
        ...toast(`Cleared ${cleared.length} notifications`, glyphs.clearAll, 'neutral'),
        undo: { notes: cleared },
      }),
  };
}

function launcherAct(st, send, menu) {
  const kind = st.query.startsWith('>') ? 'clip' : 'result';
  return {
    query: (q) => send({ query: q, sel: 0 }),
    select: (i) => send({ sel: i }),
    run: (item, i, mode) => send(runPatch(st, item, mode.id, i)),
    close: () => send({ view: 'rest', query: '', sel: 0, menu: null }),
    forget: (clip) => send({ clips: without(st.clips, clip.id), sel: Math.max(0, st.sel - 1) }),
    menu: (e, item) => menu(e, kind, item),
  };
}

// `st` the state now, `send` from useHistory, `stage` a ref to the
// positioned element menus draw in. Every key is a no-argument patch
// sender or takes what its part hands it.
export function shellAct(st, send, stage) {
  const hub = hubAct(st, send, stage);
  return {
    ...hub,
    launcher: launcherAct(st, send, hub.menu),
    open: (view) => send({ view, menu: null, hoverStatus: -1, form: 'minimal' }),
    hover: (hot) => st.view === 'rest' && send({ form: hot ? 'full' : 'minimal' }),
    pick: (id) =>
      send({ active: id, workspaces: st.workspaces.map((w) => (w.id === id ? { ...w, urgent: false } : w)) }),
    back: () => send({ view: 'hub', launchFrom: null, menu: null }),
    newItem: () => send(toast(`New ${st.app ?? 'item'} draft`, glyphs.plus, 'neutral')),
    trigger: (item) => send(menuPatch(st, item.action)),
    closeMenu: () => send({ menu: null }),
    undo: () => send({ ...st.undo, undo: null, toast: null }),
  };
}
