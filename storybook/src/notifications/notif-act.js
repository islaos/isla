// The Interactive stories' handlers over useHistory's `send`: a note arriving, the glance held and opened, the banner's expand, actions and reply, the panel with Do not disturb, groups, dismiss and clear all with undo, and the quick actions menu.
import { clock } from '../clock/clock.js';
import { glyphs } from '../kit/core/glyphs.js';
import { menuSpot } from '../media/spotify/spotify-act.js';
import { noteApps, notes } from './data/notes.js';
import { arrive, viewAt } from './data/notif-model.js';
import { readPatch } from './history/notes-menu.js';

const now = () => clock.get().time;
const toast = (text, glyph = glyphs.check) => ({ toast: { text, glyph, at: now() } });
const without = (st, ids) => st.items.filter((i) => !ids.includes(i.id));
const read = (st, ids) => st.items.map((i) => (ids.includes(i.id) ? { ...i, unread: false } : i));

function glanceAct(st, send, stage) {
  return {
    open: () => send({ view: 'banner', from: 'glance', expanded: false, reply: null, hold: false, menu: null }),
    hold: () => !st.hold && viewAt(st, now()) === 'glance' && send({ hold: true, holdAt: now() }),
    release: () => st.hold && send({ hold: false, arrivedAt: st.arrivedAt + (now() - st.holdAt) }),
    menu: (e) => (
      e.preventDefault(),
      send({ menu: { ids: [st.note], ...menuSpot(e, stage.current) }, hold: true, holdAt: st.hold ? st.holdAt : now() })
    ),
  };
}

function bannerAct(st, send, stage) {
  const close = (patch = {}) =>
    send({ view: st.from === 'history' ? 'history' : 'rest', reply: null, expanded: false, menu: null, ...patch });
  return {
    expand: () => send({ expanded: !st.expanded }),
    dismiss: () => close({ items: without(st, [st.note]) }),
    reply: () => send({ reply: { text: '', status: 'editing' } }),
    action: (label) =>
      close({ items: read(st, [st.note]), ...toast(label === 'Mark as read' ? 'Marked as read' : `${label}: done`) }),
    draft: (text) => send({ reply: { ...st.reply, text, status: 'editing' } }),
    send: () =>
      st.reply?.text.trim() &&
      send({ reply: { ...st.reply, status: 'sending', at: now() }, items: read(st, [st.note]), from: 'glance' }),
    cancel: () => send({ reply: null }),
    menu: (e) => (e.preventDefault(), send({ menu: { ids: [st.note], ...menuSpot(e, stage.current) } })),
    close,
  };
}

function historyAct(st, send, stage) {
  const dismiss = (ids) =>
    send({
      items: without(st, ids),
      undo: { items: st.items },
      ...toast(ids.length > 1 ? `Dismissed ${ids.length} notifications` : 'Dismissed', glyphs.close),
      menu: null,
    });
  return {
    show: () => send({ view: 'history', menu: null, hold: false }),
    close: () => send({ view: 'rest', menu: null }),
    dnd: () =>
      send({ dnd: !st.dnd, ...toast(st.dnd ? 'Do not disturb is off' : 'Do not disturb is on', glyphs.bellOff) }),
    readAll: () => send({ items: st.items.map((i) => ({ ...i, unread: false })), ...toast('All marked as read') }),
    clearAll: () =>
      send({
        items: [],
        open: [],
        undo: { items: st.items, open: st.open },
        ...toast(`Cleared ${st.items.length} notifications`, glyphs.clearAll),
      }),
    note: (id) =>
      send({ view: 'banner', from: 'history', note: id, stack: [], expanded: false, reply: null, menu: null }),
    toggle: (key) => send({ open: st.open.includes(key) ? st.open.filter((k) => k !== key) : [...st.open, key] }),
    dismiss,
    menu: (e, ids) => (e.preventDefault(), send({ menu: { ids, ...menuSpot(e, stage.current) } })),
  };
}

// `st` the state now, `send` from useHistory, `stage` the menu's box.
export function notifAct(st, send, stage) {
  const glance = glanceAct(st, send, stage);
  const banner = bannerAct(st, send, stage);
  const history = historyAct(st, send, stage);
  const trigger = (item) => {
    const ids = st.menu?.ids ?? [];
    const app = noteApps[notes[ids[0]].app].name;
    if (item.action === 'reply')
      return send({
        view: 'banner',
        from: viewAt(st, now()) === 'history' ? 'history' : 'glance',
        note: ids[0],
        stack: [],
        reply: { text: '', status: 'editing' },
        menu: null,
        hold: false,
      });
    if (item.action === 'read') return send({ ...readPatch(st, ids), menu: null, hold: false });
    if (item.action === 'mute')
      return send({ menu: null, hold: false, ...toast(`${app} is muted for 1 hour`, glyphs.bellOff) });
    if (item.action === 'settings')
      return send({ menu: null, hold: false, ...toast(`Opens Settings, ${app}`, glyphs.settings) });
    if (item.action === 'dismiss')
      return viewAt(st, now()) === 'history'
        ? history.dismiss(ids)
        : send({ view: 'rest', items: without(st, ids), menu: null, reply: null });
  };
  return {
    arrive: (id) => send({ ...arrive(st, id, now()), menu: null }),
    glance,
    banner,
    history,
    trigger,
    closeMenu: () =>
      send({
        menu: null,
        hold: false,
        ...(st.hold && viewAt(st, now()) === 'glance' ? { arrivedAt: st.arrivedAt + (now() - st.holdAt) } : {}),
      }),
    undo: () => send({ ...st.undo, undo: null, toast: null }),
    escape: () => {
      const view = viewAt(st, now());
      if (view === 'banner' && st.reply && st.reply.status !== 'sending') return banner.cancel();
      if (view === 'banner') return banner.close();
      if (view === 'history' || view === 'glance') return send({ view: 'rest', hold: false });
    },
  };
}
