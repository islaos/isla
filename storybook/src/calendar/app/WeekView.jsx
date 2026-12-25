// The week view: seven day columns from Monday under their headers, the all day row when the week has one, hour lines, the events in lanes and the now line across today.
import { useClock } from '../../clock/clock.js';
import { prefersReducedMotion } from '../../kit/core/use-track.js';
import { dayNumberOf, eventsOn, timeText, weekStartOf, weekdayOf } from '../data/time.js';
import { NowLine } from '../parts/NowLine.jsx';
import { EventBlock } from './EventBlock.jsx';
import { lanesOf, weekSpec as s, yOf } from './week-layout.js';

const hours = Array.from({ length: s.to - s.from }, (_, i) => s.from + i);

function DayHead({ offset, width }) {
  const today = offset === 0;
  return (
    <div style={{ width, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 6, height: s.header }}>
      <span
        style={{
          fontSize: 12,
          color: today ? 'var(--isla-accent)' : 'var(--isla-inkDim)',
          fontWeight: today ? 700 : 400,
        }}
      >
        {weekdayOf(offset)}
      </span>
      <span
        style={{
          display: 'inline-grid',
          placeItems: 'center',
          minWidth: 26,
          height: 26,
          borderRadius: 13,
          fontSize: 15,
          fontWeight: 700,
          fontVariantNumeric: 'tabular-nums',
          background: today ? 'var(--isla-accent)' : 'transparent',
          color: today ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)',
        }}
      >
        {dayNumberOf(offset)}
      </span>
    </div>
  );
}

function AllDayRow({ days, col, events, state, act }) {
  return (
    <div style={{ display: 'flex', height: s.allDay, borderBottom: '1px solid var(--isla-line)' }}>
      <span
        style={{
          width: s.gutter,
          fontSize: 10,
          color: 'var(--isla-inkFaint)',
          textAlign: 'right',
          paddingRight: 8,
          boxSizing: 'border-box',
          lineHeight: `${s.allDay}px`,
        }}
      >
        All day
      </span>
      {days.map((d) => (
        <div key={d} style={{ width: col, padding: '3px 2px', boxSizing: 'border-box' }}>
          {eventsOn(events, d)
            .filter((e) => e.allDay)
            .slice(0, 1)
            .map((e) => (
              <EventBlock
                key={e.id}
                event={e}
                height={s.allDay - 6}
                width={col - 4}
                selected={state.selected === e.id}
                onPress={() => act.select?.(e.id)}
                onMenu={(ev) => act.menu?.(ev, e)}
              />
            ))}
        </div>
      ))}
    </div>
  );
}

function Lines({ width }) {
  return hours.map((h) => (
    <div key={h} aria-hidden="true" style={{ position: 'absolute', top: yOf(h * 60), left: 0, width, height: 0 }}>
      <span
        style={{
          position: 'absolute',
          left: 0,
          width: s.gutter - 8,
          top: -7,
          fontSize: 11,
          color: 'var(--isla-inkFaint)',
          textAlign: 'right',
          fontVariantNumeric: 'tabular-nums',
        }}
      >
        {h === s.from ? '' : timeText(h * 60)}
      </span>
      <span
        style={{ position: 'absolute', left: s.gutter, right: 0, top: 0, height: 1, background: 'var(--isla-line)' }}
      />
    </div>
  ));
}

// Breathing blocks where events usually sit while the week loads.
function Placeholders({ col }) {
  const { time } = useClock();
  const breath = prefersReducedMotion() ? 0.5 : 0.5 + 0.5 * Math.sin((time * 2 * Math.PI) / 1.6);
  const spots = [
    [0, 90, 15],
    [1, 180, 60],
    [1, 360, 90],
    [2, 90, 15],
    [2, 120, 150],
    [3, 300, 90],
    [4, 420, 60],
    [5, 60, 90],
  ];
  return spots.map(([d, start, len]) => (
    <span
      key={`${d}-${start}`}
      aria-hidden="true"
      style={{
        position: 'absolute',
        left: s.gutter + d * col + 3,
        width: col - 6,
        top: yOf(s.from * 60 + start) + 1,
        height: (len / 60) * s.hour - 2,
        borderRadius: 8,
        background: 'var(--isla-fill)',
        opacity: 0.6 + 0.4 * breath,
      }}
    />
  ));
}

function DayColumn({ offset, col, x, events, state, act }) {
  const today = offset === 0;
  return (
    <div
      role="list"
      aria-label={`${weekdayOf(offset)} ${dayNumberOf(offset)}`}
      onDoubleClick={(e) => act.slot?.(offset, e)}
      style={{
        position: 'absolute',
        left: x,
        top: 0,
        width: col,
        height: yOf(s.to * 60),
        borderLeft: '1px solid var(--isla-line)',
        background: today ? 'var(--isla-fill)' : undefined,
        backgroundClip: 'padding-box',
      }}
    >
      {lanesOf(eventsOn(events, offset)).map(({ event: e, lane, lanes }) => {
        const w = (col - 4) / lanes;
        return (
          <div
            key={e.id}
            role="listitem"
            style={{
              position: 'absolute',
              top: yOf(e.start) + 1,
              left: 2 + lane * w,
              width: w - s.lanePad,
              zIndex: state.selected === e.id ? 1 : 0,
            }}
          >
            <EventBlock
              event={e}
              width={w - s.lanePad}
              height={Math.max(s.minBlock, ((Math.min(e.end, s.to * 60) - e.start) / 60) * s.hour - s.blockGap)}
              selected={state.selected === e.id}
              past={offset < 0 || (today && e.end <= state.minutes)}
              onPress={() => act.select?.(e.id)}
              onMenu={(ev) => act.menu?.(ev, e)}
            />
          </div>
        );
      })}
      {today ? <NowLine top={yOf(state.minutes)} label={`Now, ${timeText(state.minutes)}`} /> : null}
    </div>
  );
}

// `state`, `events`, `width` of the view, `act` ({select, menu, slot}).
export function WeekView({ state, events, width, act = {} }) {
  const start = weekStartOf(0);
  const days = Array.from({ length: 7 }, (_, i) => start + i);
  const col = (width - s.gutter) / 7;
  const allDay = days.some((d) => eventsOn(events, d).some((e) => e.allDay));
  const loading = state.load === 'loading';
  return (
    <div style={{ width, position: 'relative' }}>
      <div style={{ display: 'flex', paddingLeft: s.gutter }}>
        {days.map((d) => (
          <DayHead key={d} offset={d} width={col} />
        ))}
      </div>
      {allDay && !loading ? <AllDayRow days={days} col={col} events={events} state={state} act={act} /> : null}
      <div style={{ position: 'relative', height: yOf(s.to * 60) + 2, marginTop: 4, overflow: 'hidden' }}>
        <Lines width={width} />
        {days.map((d, i) => (
          <DayColumn
            key={d}
            offset={d}
            col={col}
            x={s.gutter + i * col}
            events={loading ? [] : events}
            state={state}
            act={act}
          />
        ))}
        {loading ? <Placeholders col={col} /> : null}
      </div>
    </div>
  );
}
