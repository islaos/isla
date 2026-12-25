// The month view: six weeks from the Monday before the 1st, each day with its number and up to three events, then "+N more"; days outside the month recede, today wears the accent.
import { calendarOf } from '../data/events.js';
import { dateOf, dayNumberOf, eventsOn, timeText, weekStartOf, weekdayOf } from '../data/time.js';
import { Press } from '../parts/Press.jsx';
import { toneOf } from '../parts/tone.js';

// calendar-final SPEC (month): 6 x 7, up to 3 items then "+N". Proposed:
// a 28 px weekday row; items 18 high, radius 5, 11 px; all day items on
// the calendar's tint, timed ones a 6 px dot and the start time.
export const monthSpec = { weeks: 6, head: 28, item: 18, max: 3, radius: 5, text: 11, dot: 6 };

function Item({ event: e, selected, act }) {
  const s = monthSpec;
  const tone = toneOf(calendarOf(e).tone);
  return (
    <Press
      kind="row"
      radius={s.radius}
      face={e.allDay ? tone.tint : 'transparent'}
      selected={selected}
      onPress={() => act.select?.(e.id)}
      onContextMenu={(ev) => act.menu?.(ev, e)}
      aria-label={`${e.title}, ${e.allDay ? 'all day' : timeText(e.start)}`}
      style={{ height: s.item }}
    >
      <span
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 5,
          height: s.item,
          padding: '0 5px',
          fontSize: s.text,
          whiteSpace: 'nowrap',
          overflow: 'hidden',
        }}
      >
        {e.allDay ? null : (
          <span
            aria-hidden="true"
            style={{ width: s.dot, height: s.dot, borderRadius: 3, background: tone.ink, flex: 'none' }}
          />
        )}
        {e.allDay ? null : (
          <span style={{ color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>{timeText(e.start)}</span>
        )}
        <span style={{ fontWeight: 600, overflow: 'hidden', textOverflow: 'ellipsis' }}>{e.title}</span>
      </span>
    </Press>
  );
}

function Day({ offset, events, state, act, height }) {
  const s = monthSpec;
  const inMonth = dateOf(offset).getMonth() === dateOf(0).getMonth();
  const today = offset === 0;
  const list = eventsOn(events, offset);
  const more = list.length - s.max;
  return (
    <div
      role="gridcell"
      aria-label={`${weekdayOf(offset)} ${dayNumberOf(offset)}, ${list.length} events`}
      onDoubleClick={() => act.slot?.(offset)}
      style={{
        height,
        borderTop: '1px solid var(--isla-line)',
        borderLeft: '1px solid var(--isla-line)',
        padding: '4px 4px 0',
        boxSizing: 'border-box',
        display: 'grid',
        alignContent: 'start',
        gap: 1,
        opacity: inMonth ? 1 : 0.42,
        overflow: 'hidden',
      }}
    >
      <span
        style={{
          justifySelf: 'start',
          display: 'inline-grid',
          placeItems: 'center',
          minWidth: 22,
          height: 22,
          borderRadius: 11,
          padding: '0 4px',
          boxSizing: 'border-box',
          fontSize: 12,
          fontWeight: 700,
          fontVariantNumeric: 'tabular-nums',
          background: today ? 'var(--isla-accent)' : 'transparent',
          color: today ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)',
        }}
      >
        {dayNumberOf(offset)}
      </span>
      {list.slice(0, more > 0 ? s.max - 1 : s.max).map((e) => (
        <Item key={e.id} event={e} selected={state.selected === e.id} act={act} />
      ))}
      {more > 0 ? (
        <span style={{ fontSize: s.text, fontWeight: 700, color: 'var(--isla-inkDim)', padding: '1px 5px' }}>
          +{more + 1} more
        </span>
      ) : null}
    </div>
  );
}

// `state`, `events` (the month's), `width`, `height`, `act`.
export function MonthView({ state, events, width, height, act = {} }) {
  const s = monthSpec;
  const first = weekStartOf(1 - dayNumberOf(0));
  const rowH = (height - s.head) / s.weeks;
  const shown = state.load === 'loading' ? [] : events;
  return (
    <div role="grid" aria-label="Month" style={{ width }}>
      <div
        role="row"
        style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', height: s.head, alignItems: 'center' }}
      >
        {[0, 1, 2, 3, 4, 5, 6].map((i) => (
          <span key={i} role="columnheader" style={{ fontSize: 12, color: 'var(--isla-inkDim)', paddingLeft: 8 }}>
            {weekdayOf(first + i)}
          </span>
        ))}
      </div>
      {Array.from({ length: s.weeks }, (_, w) => (
        <div key={w} role="row" style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)' }}>
          {[0, 1, 2, 3, 4, 5, 6].map((i) => (
            <Day key={i} offset={first + w * 7 + i} events={shown} state={state} act={act} height={rowH} />
          ))}
        </div>
      ))}
    </div>
  );
}
