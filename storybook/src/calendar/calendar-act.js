// The Calendar Interactive story's handlers over `send`: selecting and opening events, the views, quick add and the form, delete with Undo, the right click menu, the meeting cards and the keyboard.
import { clock } from '../clock/clock.js';
import { glyphs } from '../kit/core/glyphs.js';
import { menuSpot } from '../shell/flows/shell-act.js';
import { eventsOf } from './data/calendar-state.js';
import { monthExtras } from './data/events.js';

export const toastOf = (text, glyph = glyphs.check, tone = 'success', undo = false) => ({
  toast: { text, glyph, tone, undo, at: clock.get().time },
});

const find = (st, id) => [...eventsOf(st), ...monthExtras].find((e) => e.id === id);

const formBlank = {
  title: '',
  day: 0,
  allDay: false,
  cal: 'work',
  meet: false,
  guests: [],
  place: '',
  reminder: '10 minutes before',
  repeat: null,
  notes: '',
};
const formKeys = ['id', 'title', 'day', 'start', 'end', 'cal', 'guests', 'place', 'reminder', 'repeat', 'notes'];

// A form draft from an event (edit) or from a day and a start (new).
export function formOf(e, patch = {}) {
  if (!e) return { mode: 'create', ...formBlank, start: 15 * 60, end: 16 * 60, ...patch };
  const known = Object.fromEntries(formKeys.filter((k) => e[k] != null).map((k) => [k, e[k]]));
  return {
    mode: 'edit',
    ...formBlank,
    start: 9 * 60,
    end: 10 * 60,
    ...known,
    allDay: Boolean(e.allDay),
    meet: Boolean(e.meet),
  };
}

function eventOfForm(f, id) {
  return {
    id,
    cal: f.cal,
    day: f.day,
    title: f.title.trim(),
    allDay: f.allDay || undefined,
    start: f.allDay ? undefined : f.start,
    end: f.allDay ? undefined : f.end,
    place: f.place || undefined,
    guests: f.guests,
    meet: f.meet ? 'meet.example/new-call' : undefined,
    reminder: f.reminder,
    repeat: f.repeat ?? undefined,
    notes: f.notes || undefined,
  };
}

function removal(st, list, text) {
  const ids = list.map((e) => e.id);
  return {
    removed: [...st.removed, ...ids],
    added: st.added.filter((e) => !ids.includes(e.id)),
    selected: null,
    compose: null,
    menu: null,
    undoOf: { ids, added: st.added.filter((e) => ids.includes(e.id)), selected: st.selected },
    ...toastOf(text, glyphs.trash, 'neutral', true),
  };
}

function editAct(st, send) {
  const remove = (e) =>
    e.repeat
      ? send({ compose: 'scope', scope: e.id, scopePick: 'one', menu: null })
      : send(removal(st, [e], `Deleted ${e.title}`));
  return {
    compose: () => send({ compose: 'quick', quick: '', menu: null }),
    quickText: (quick) => send({ quick }),
    quickAdd: (d) => {
      const id = `new-${st.added.length + 1}`;
      const e = {
        id,
        cal: d.cal,
        day: d.day,
        title: d.title,
        start: d.start ?? undefined,
        end: d.end ?? undefined,
        allDay: d.start == null || undefined,
        place: d.place ?? undefined,
      };
      send({
        added: [...st.added, e],
        compose: null,
        selected: id,
        mode: st.mode === 'month' ? 'week' : st.mode,
        ...toastOf(`Added ${d.title}`),
      });
    },
    quickMore: (d) =>
      send({
        compose: 'form',
        form: formOf(null, {
          title: d.title,
          day: d.day,
          start: d.start ?? 9 * 60,
          end: d.end ?? 10 * 60,
          allDay: d.start == null,
          place: d.place ?? '',
          cal: d.cal,
        }),
      }),
    formPatch: (p) => send({ form: { ...st.form, ...p } }),
    save: () => {
      const f = st.form;
      if (!f.title.trim()) return send({ form: { ...f, tried: true } });
      const id = f.id ?? `new-${st.added.length + 1}`;
      const kept = st.added.filter((e) => e.id !== id);
      return send({
        added: [...kept, eventOfForm(f, id)],
        removed: f.id && !st.removed.includes(f.id) ? [...st.removed, f.id] : st.removed,
        compose: null,
        selected: id,
        ...toastOf(f.mode === 'edit' ? 'Changes saved' : `Added ${f.title.trim()}`),
      });
    },
    cancel: () => send({ compose: null }),
    edit: () => send({ compose: 'form', form: formOf(find(st, st.selected)), menu: null }),
    remove: () => remove(find(st, st.selected)),
    removeEvent: remove,
    scopePick: (scopePick) => send({ scopePick }),
    removeScoped: (e, pick) => {
      const same = [...eventsOf(st), ...monthExtras].filter((x) => x.title === e.title && x.repeat === e.repeat);
      const list = pick === 'one' ? [e] : pick === 'following' ? same.filter((x) => x.day >= e.day) : same;
      send(removal(st, list, list.length > 1 ? `Deleted ${list.length} events` : `Deleted ${e.title}`));
    },
    undo: () =>
      send({
        removed: st.removed.filter((id) => !st.undoOf?.ids.includes(id)),
        added: [...st.added, ...(st.undoOf?.added ?? [])],
        selected: st.undoOf?.selected ?? null,
        toast: null,
        undoOf: null,
      }),
  };
}

function viewAct(st, send, stage) {
  const slotAt = (offset, ev) => {
    const box = ev.currentTarget.getBoundingClientRect();
    const start = 8 * 60 + Math.floor(((ev.clientY - box.top) / 40) * 2) * 30;
    send({ compose: 'form', form: formOf(null, { day: offset, start, end: start + 60 }), menu: null });
  };
  return {
    select: (id) => send({ selected: id, menu: null }),
    close: () => send({ selected: null }),
    menu: (ev, e) => (ev.preventDefault(), send({ menu: { id: e.id, ...menuSpot(ev, stage.current) } })),
    more: () => {
      const box = stage.current.getBoundingClientRect();
      const at = document.activeElement?.getBoundingClientRect() ?? box;
      send({
        menu: {
          id: st.selected,
          x: at.left - box.left,
          y: at.bottom - box.top + 4,
          bounds: { width: box.width, height: box.height },
        },
      });
    },
    closeMenu: () => send({ menu: null }),
    slot: (offset, ev) =>
      ev
        ? slotAt(offset, ev)
        : send({ compose: 'form', form: formOf(null, { day: offset, start: 9 * 60, end: 10 * 60 }) }),
    search: (search) => send({ search, mode: search ? 'agenda' : st.mode, selected: null }),
    mode: (mode) => send({ mode }),
    step: () => send(toastOf('This story holds one week of October', glyphs.information, 'neutral')),
    today: () => {},
    calendars: () => send(toastOf('Showing all 5 calendars', glyphs.calendarToday, 'neutral')),
    copy: () => send(toastOf('Call link copied', glyphs.copy)),
    answer: (e, v) =>
      send({
        rsvp: { ...st.rsvp, [e.id]: v },
        ...toastOf(
          v === 'yes' ? 'You are going' : v === 'maybe' ? 'Answered maybe' : 'You are not going',
          glyphs.check,
          v === 'no' ? 'neutral' : 'success',
        ),
      }),
  };
}

function liveAct(st, send) {
  const now = () => clock.get().time;
  const devices = (k) => send({ devices: { ...st.devices, [k]: !st.devices[k] } });
  return {
    join: (e) => {
      const x = (e?.title ? e : null) ?? find(st, st.selected) ?? find(st, st.meeting?.id);
      send({ view: 'call', meeting: { id: x.id, elapsed: 0, at: now() }, selected: null, menu: null, compose: null });
    },
    openApp: () => send({ view: 'app', menu: null }),
    open: (e) => send({ view: 'app', selected: e.id, mode: 'week', menu: null }),
    snooze: () => send({ view: 'rest', ...toastOf('Reminding you again in 1 minute', glyphs.timer, 'neutral') }),
    decline: () =>
      send({
        view: 'rest',
        rsvp: { ...st.rsvp, [st.meeting.id]: 'no' },
        ...toastOf('You are not going', glyphs.check, 'neutral'),
      }),
    leave: () => send({ view: 'rest', meeting: null, ...toastOf('Left the call', glyphs.check, 'neutral') }),
    toggleMic: () => devices('mic'),
    toggleCam: () => devices('cam'),
    toggleShare: () => devices('share'),
    expand: () => send(toastOf('The call opens in its own window', glyphs.openInNew, 'neutral')),
    dismiss: () => send({ view: 'rest' }),
    rest: () => send({ view: st.view === 'rest' ? 'card' : 'rest', menu: null }),
  };
}

// `st` the state now, `send` from useHistory, `stage` the menu's ref.
export function calendarAct(st, send, stage) {
  const edit = editAct(st, send);
  const view = viewAct(st, send, stage);
  const live = liveAct(st, send);
  const trigger = (item) => {
    const e = find(st, st.menu?.id);
    const a = item.action ?? '';
    send({ menu: null });
    if (a === 'open') return send({ selected: e.id, view: 'app', menu: null });
    if (a === 'join') return live.join(e);
    if (a === 'copy') return view.copy();
    if (a.startsWith('answer-')) return view.answer(e, a.slice(7));
    if (a === 'edit') return send({ compose: 'form', form: formOf(e), menu: null, view: 'app' });
    if (a === 'duplicate')
      return send({
        added: [...st.added, { ...e, id: `${e.id}-copy`, title: `${e.title} (copy)` }],
        selected: `${e.id}-copy`,
        menu: null,
        ...toastOf('Duplicated'),
      });
    if (a.startsWith('move-'))
      return send({
        added: [...st.added.filter((x) => x.id !== e.id), { ...e, cal: a.slice(5) }],
        removed: [...st.removed, e.id],
        menu: null,
        ...toastOf('Moved'),
      });
    if (a === 'delete') return edit.removeEvent(e);
    return null;
  };
  return { ...edit, ...view, ...live, trigger };
}
