// The Calendar and Files apps, over their own areas' surfaces and handlers.
import { glyphs } from '../../kit/core/glyphs.js';
import { calendarKeys } from '../../calendar/calendar-keys.js';
import { calendarAct } from '../../calendar/calendar-act.js';
import { CalendarApp } from '../../calendar/app/CalendarApp.jsx';
import { eventMenu } from '../../calendar/app/event-menu.js';
import { appBox, calBase, eventsOf } from '../../calendar/data/calendar-state.js';
import { monthExtras } from '../../calendar/data/events.js';
import { FilesApp } from '../../files/browser/FilesApp.jsx';
import { filesBase, filesSizer } from '../../files/data/files-state.js';
import { filesAct } from '../../files/files-act.js';
import { filesKeys } from '../../files/files-keys.js';
import { menuItems as filesMenu } from '../../files/FilesStory.jsx';
import { ViewerApp } from '../../files/viewer/ViewerApp.jsx';
import { alive, toHub } from './shared.jsx';

export const calendar = {
  id: 'calendar',
  name: 'Calendar',
  glyph: glyphs.calendarToday,
  tone: 3,
  base: () => ({ ...calBase }),
  view: (_sub, open) => ({ view: open ? 'app' : 'rest' }),
  closes: (patch) => (patch.view === 'rest' ? toHub : {}),
  size: () => ({ activity: 'app', w: appBox.width, h: appBox.height, r: appBox.radius }),
  act: (p, send, stage) => calendarAct(p, send, stage),
  keys: (p, act) => calendarKeys(p, act),
  layered: (p) => Boolean(p.selected || p.compose || p.search || p.menu),
  menu: (p) => {
    const event = [...eventsOf(p), ...monthExtras].find((e) => e.id === p.menu?.id);
    return { open: Boolean(event), items: event ? eventMenu(event) : [], label: event?.title ?? 'Event' };
  },
  toast: (p) => p.toast ?? null,
  Surface: ({ history, time, state, act, body }) => (
    <CalendarApp history={history} time={time} state={state} width={body.w} act={act} />
  ),
};

export const files = {
  id: 'files',
  name: 'Files',
  glyph: glyphs.folder,
  tone: 0,
  base: () => ({ ...filesBase }),
  view: (sub, open) => ({ view: open ? (sub.view === 'viewer' ? 'viewer' : 'files') : 'rest' }),
  closes: (patch) => (patch.view === 'rest' ? toHub : {}),
  size: (p, family) => filesSizer(family)(p),
  act: (p, send, stage) => filesAct(p, send, stage),
  keys: (p, act) => filesKeys(p, act),
  layered: (p) =>
    p.view === 'viewer' || Boolean(p.search) || p.selected.length > 0 || Boolean(p.sheet || p.renaming || p.menu),
  menu: (p) => {
    const items = filesMenu(p);
    return { open: items.length > 0, items, label: items[0]?.header ?? 'Actions' };
  },
  toast: (p) => p.toast ?? null,
  Surface: ({ history, time, state, act, body }) => (
    <>
      {alive(history, time, 'files') ? (
        <FilesApp history={history} time={time} state={state} width={body.w} act={act} />
      ) : null}
      {alive(history, time, 'viewer') ? (
        <ViewerApp history={history} time={time} state={state} body={body} act={act} />
      ) : null}
    </>
  ),
};
