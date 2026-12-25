// The calendar app the island opens into: the toolbar, the agenda, week or month crossfaded by mode, the detail pane sliding in beside them, the status line, and quick add, the form, the scope sheet and the toast over it.
import { glyphs } from '../../kit/core/glyphs.js';
import { motion } from '../../kit/core/use-track.js';
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { useSpringOf } from '../../clock/history.js';
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { Section } from '../../shell/hub/parts/Section.jsx';
import { monthExtras } from '../data/events.js';
import { appBox, eventsOf } from '../data/calendar-state.js';
import { AgendaView } from './AgendaView.jsx';
import { DetailPane, paneSpec } from './detail/DetailPane.jsx';
import { MonthView } from './MonthView.jsx';
import { StatusLine } from './StatusLine.jsx';
import { Toolbar } from './Toolbar.jsx';
import { WeekView } from './WeekView.jsx';
import { ComposeLayer, clockedToast } from '../compose/Overlays.jsx';

// calendar-final SPEC: content inset 16; toolbar at 12, 40 high; the body
// from 58, 592 high (08:00 to 21:00 at 40 px an hour with the day heads
// and the all-day row, no scroll); the status line the last 30. Proposed:
// the sections reveal 120 / 170 / 220 ms after the island opens (the
// AppView rhythm), the views crossfade in 220 ms with a 6 px rise, and
// the pane slides in on the kit's slide spring while the grid gives way.
export const appLayout = {
  pad: 16,
  toolbarY: 12,
  bodyY: 58,
  bodyH: 592,
  statusY: 650,
  paneGap: 12,
  modeIn: 220,
  modeOut: 120,
  rise: 6,
  delays: { toolbar: 120, body: 170, status: 220 },
};

function ModeLayer({ history, time, mode, children }) {
  const p = revealAt(
    changesOf(history, (s) => s.mode === mode),
    time,
    { inDuration: appLayout.modeIn, outDuration: appLayout.modeOut },
  );
  if (p <= 0.001) return null;
  const hidden = p < 0.5 ? true : undefined;
  return (
    <div
      aria-hidden={hidden}
      inert={hidden}
      style={{ position: 'absolute', inset: 0, opacity: p, transform: `translateY(${(1 - p) * appLayout.rise}px)` }}
    >
      {children}
    </div>
  );
}

// The last event selected up to now: the pane keeps showing it while it
// slides away.
function lastSelected(history, time) {
  const seen = history.filter((h) => h.at <= time && h.state.selected);
  return seen[seen.length - 1]?.state.selected ?? null;
}

// Proposed (the shell shows a bare grid): no account gets the whole body
// as an empty state with its one action; an empty week keeps its grid
// (the shape of the week is still useful) with a note floating over it.
function Blank({ state: st, act }) {
  if (st.load === 'signedOut') {
    return (
      <div
        style={{
          position: 'absolute',
          inset: 0,
          display: 'grid',
          placeItems: 'center',
          background: 'var(--isla-sheet)',
        }}
      >
        <EmptyState
          glyph={glyphs.calendarToday}
          title="No calendar accounts"
          body="Add a Google or CalDAV account to see your events here and in the island."
          action={{ label: 'Add account', glyph: glyphs.plus, onPress: act.calendars }}
        />
      </div>
    );
  }
  if (st.load !== 'empty' || st.mode === 'agenda') return null;
  return (
    <div
      style={{
        position: 'absolute',
        left: 0,
        right: 0,
        top: 220,
        display: 'flex',
        justifyContent: 'center',
        pointerEvents: 'none',
      }}
    >
      <div
        style={{
          pointerEvents: 'auto',
          padding: '14px 18px',
          borderRadius: 22,
          background: 'var(--isla-raised)',
          boxShadow: '0 8px 24px var(--isla-shadow)',
        }}
      >
        <EmptyState
          compact
          glyph={glyphs.calendarToday}
          title="Nothing this week"
          body="Double click a time to add an event there."
          action={{ label: 'New event', glyph: glyphs.plus, onPress: act.compose }}
        />
      </div>
    </div>
  );
}

function Body({ history, time, state: st, width, act }) {
  const list = st.load === 'empty' || st.load === 'signedOut' ? [] : eventsOf(st);
  const h = appLayout.bodyH;
  return (
    <>
      <ModeLayer history={history} time={time} mode="week">
        <WeekView state={st} events={list} width={width} act={act} />
      </ModeLayer>
      <ModeLayer history={history} time={time} mode="agenda">
        <AgendaView state={st} events={list} height={h} act={act} />
      </ModeLayer>
      <ModeLayer history={history} time={time} mode="month">
        <MonthView
          state={st}
          events={list.length ? [...list, ...monthExtras] : list}
          width={width}
          height={h}
          act={act}
        />
      </ModeLayer>
      <Blank state={st} act={act} />
    </>
  );
}

function Pane({ history, time, state: st, p, act }) {
  const id = lastSelected(history, time);
  const event = [...eventsOf(st), ...monthExtras].find((e) => e.id === id);
  if (!event || p <= 0.001) return null;
  const hidden = p < 0.5 ? true : undefined;
  return (
    <div
      aria-hidden={hidden}
      inert={hidden}
      style={{
        position: 'absolute',
        right: 0,
        top: 0,
        width: paneSpec.width,
        height: appLayout.bodyH,
        opacity: Math.min(1, p * 2),
        transform: `translateX(${(1 - p) * (paneSpec.width + appLayout.paneGap)}px)`,
      }}
    >
      <DetailPane event={event} minutes={st.minutes} height={appLayout.bodyH} act={act} />
    </div>
  );
}

// `history`, `time`, `state`, `width` (the body's), `act` (calendarAct).
export function CalendarApp({ history, time, state: st, width, act = {} }) {
  const L = appLayout;
  const open = changesOf(history, (s) => s.view === 'app');
  const raw = useSpringOf(history, (s) => (s.view === 'app' && s.selected ? 1 : 0), motion.slide);
  const p = Math.max(0, Math.min(1.04, raw));
  const inner = appBox.width - L.pad * 2;
  const bodyW = Math.round(inner - Math.min(1, p) * (paneSpec.width + L.paneGap));
  return (
    <div
      style={{
        position: 'absolute',
        top: 0,
        left: (width - appBox.width) / 2,
        width: appBox.width,
        height: appBox.height,
      }}
    >
      <Section
        changes={open}
        time={time}
        delay={L.delays.toolbar}
        x={L.pad}
        y={L.toolbarY}
        width={inner}
        height={40}
        origin="top"
        fromScale={0.98}
      >
        <Toolbar state={st} act={act} />
      </Section>
      <Section
        changes={open}
        time={time}
        delay={L.delays.body}
        x={L.pad}
        y={L.bodyY}
        width={inner}
        height={L.bodyH}
        origin="top"
        fromScale={0.98}
        label="Events"
      >
        <div style={{ position: 'absolute', left: 0, top: 0, width: bodyW, height: L.bodyH, overflow: 'hidden' }}>
          <Body history={history} time={time} state={st} width={bodyW} act={act} />
        </div>
        <Pane history={history} time={time} state={st} p={p} act={act} />
      </Section>
      <Section
        changes={open}
        time={time}
        delay={L.delays.status}
        x={L.pad}
        y={L.statusY}
        width={inner}
        height={30}
        origin="bottom"
        fromScale={1}
      >
        <StatusLine state={st} />
      </Section>
      {clockedToast(time, st, act, { bottom: 44 })}
      <ComposeLayer history={history} time={time} state={st} act={act} />
    </div>
  );
}
