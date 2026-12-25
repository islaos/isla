// The story wrapper every Calendar screen shares: one history over calBase, the island sized for the view (glance, card, app, meeting, reminder), each view revealed in story time, the event menu, the toast and the keyboard.
import { useRef } from 'react';
import { useHistory } from '../clock/history.js';
import { ContextMenu } from '../kit/menu/ContextMenu.jsx';
import { changesOf } from '../pill/motion/deck.js';
import { revealAt } from '../pill/motion/tween.js';
import { Section } from '../shell/hub/parts/Section.jsx';
import { useIslaTheme } from '../theme/IslaTheme.jsx';
import { CalendarApp } from './app/CalendarApp.jsx';
import { eventMenu } from './app/event-menu.js';
import { calendarAct } from './calendar-act.js';
import { clockedToast } from './compose/Overlays.jsx';
import { calBase, calendarSizer, eventsOf, nextEvent } from './data/calendar-state.js';
import { monthExtras } from './data/events.js';
import { cardSpec, TodayCard } from './glance/TodayCard.jsx';
import { GlancePill } from './glance/GlancePill.jsx';
import { CallCard } from './live/CallCard.jsx';
import { ReminderBanner } from './live/ReminderBanner.jsx';
import { WaitingCard } from './live/WaitingCard.jsx';
import { IslandStage } from './parts/IslandStage.jsx';
import { calendarKeys } from './calendar-keys.js';

// The shell keeps a view mounted from the instant it is asked for until
// its 300 ms fade out ends (Shell.jsx alive()).
const alive = (history, time, view) =>
  revealAt(
    changesOf(history, (s) => s.view === view),
    time,
    { inDuration: 1, outDuration: 300 },
  ) > 0;

function Card({ history, time, view, body, width, height, delay = 120, children }) {
  return (
    <Section
      changes={changesOf(history, (s) => s.view === view)}
      time={time}
      delay={delay}
      x={(body.w - width) / 2}
      y={0}
      width={width}
      height={height}
      origin="top"
      fromScale={0.97}
    >
      {children}
    </Section>
  );
}

function Views({ history, time, state: st, body, act }) {
  const on = (v) => alive(history, time, v);
  const meetingEvent = [...eventsOf(st), ...monthExtras].find((e) => e.id === st.meeting?.id);
  const since = st.meeting ? Math.max(0, time - st.meeting.at) : 0;
  const next = nextEvent(st);
  return (
    <>
      {on('rest') && next ? (
        <Card history={history} time={time} view="rest" body={body} width={body.w} height={32} delay={60}>
          <GlancePill event={next} minutes={st.minutes} width={body.w} />
        </Card>
      ) : null}
      {on('card') ? (
        <Card history={history} time={time} view="card" body={body} width={cardSpec.width} height={body.h}>
          <TodayCard state={st} events={eventsOf(st)} act={act} />
        </Card>
      ) : null}
      {on('app') ? <CalendarApp history={history} time={time} state={st} width={body.w} act={act} /> : null}
      {on('waiting') && meetingEvent ? (
        <Card history={history} time={time} view="waiting" body={body} width={420} height={body.h}>
          <WaitingCard
            event={meetingEvent}
            seconds={Math.max(0, (st.meeting.left ?? 0) - since)}
            time={time}
            devices={st.devices}
            act={act}
          />
        </Card>
      ) : null}
      {on('call') && meetingEvent ? (
        <Card history={history} time={time} view="call" body={body} width={420} height={body.h}>
          <CallCard
            event={meetingEvent}
            elapsed={(st.meeting.elapsed ?? 0) + since}
            devices={st.devices}
            speaking={st.meeting.speaking ?? 'ines'}
            act={act}
          />
        </Card>
      ) : null}
      {on('reminder') && next ? (
        <Card history={history} time={time} view="reminder" body={body} width={404} height={56} delay={80}>
          <ReminderBanner event={st.meeting ? meetingEvent : next} minutes={st.minutes} act={act} />
        </Card>
      ) : null}
    </>
  );
}

function Floating({ time, state: st, body, act }) {
  const menuEvent = [...eventsOf(st), ...monthExtras].find((e) => e.id === st.menu?.id);
  return (
    <>
      {st.view !== 'app' ? clockedToast(time, st, act, { top: body.h + 14 }) : null}
      <ContextMenu
        open={Boolean(menuEvent)}
        x={st.menu?.x}
        y={st.menu?.y}
        bounds={st.menu?.bounds}
        items={menuEvent ? eventMenu(menuEvent) : []}
        label={menuEvent?.title ?? 'Event'}
        onTrigger={act.trigger}
        onClose={act.closeMenu}
      />
    </>
  );
}

// `script` ([{at, state}] patches over calBase), `interactive`, `height`
// of the desk (720 when the app shows anywhere in the script), `caption`.
export function CalendarStory({ script, interactive = false, height, caption }) {
  const { history, time, state: st, send } = useHistory(script);
  const { fonts } = useIslaTheme();
  const stage = useRef(null);
  const act = interactive ? calendarAct(st, send, stage) : {};
  const tall = history.some((h) => h.state.view === 'app');
  const rest =
    st.view === 'rest' && act.rest
      ? {
          role: 'button',
          tabIndex: 0,
          'aria-label': 'Today, open',
          onClick: act.rest,
          onKeyDown: (e) => e.key === 'Enter' && act.rest(),
          style: { cursor: 'pointer' },
        }
      : undefined;
  return (
    <div onKeyDown={interactive ? calendarKeys(st, act) : undefined}>
      <IslandStage
        history={history}
        time={time}
        sizeOf={calendarSizer(fonts.font)}
        label={`Calendar, ${st.view}`}
        height={height ?? (tall ? 720 : 440)}
        stage={stage}
        bodyProps={rest}
        overlay={(body) => <Floating time={time} state={st} body={body} act={act} />}
        caption={caption}
      >
        {(body) => <Views history={history} time={time} state={st} body={body} act={act} />}
      </IslandStage>
    </div>
  );
}

// A script that starts from calBase with `patch`, then the `steps`.
export const scriptOf = (patch = {}, steps = []) => [{ at: 0, state: { ...calBase, ...patch } }, ...steps];

// A still story of the calendar in `patch`.
export const still = (patch, caption, height) => ({ args: { script: scriptOf(patch), caption, height } });

// A scripted event menu at (`x`, `y`) on the stage, `width` wide.
export const menuAt = (id, x, y, width = 1100, height = 720) => ({ id, x, y, bounds: { width, height } });
