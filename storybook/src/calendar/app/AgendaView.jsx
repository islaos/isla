// The agenda: the coming week as a list, a sticky header per day and a 46 px row per event with its time, calendar bar, title, where, guests and how soon; search narrows it.
import { glyphs } from '../../kit/core/glyphs.js';
import { EmptyState } from '../../kit/feedback/EmptyState.jsx';
import { RowPlaceholder } from '../../kit/feedback/Spinner.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { calendarOf, people } from '../data/events.js';
import { eventsOn, fullDateOf, soonText, timeText } from '../data/time.js';
import { Press } from '../parts/Press.jsx';
import { toneOf } from '../parts/tone.js';

// calendar-final SPEC (agenda): rows 46, sticky day headers 32. Proposed:
// the time column 64 (start 13 bold, end 11 inkFaint under it), a 4 x 28
// bar, guests as up to three 20 px faces, rows radius 12, 2 apart.
export const agendaSpec = { row: 46, head: 32, time: 64, bar: [4, 28], face: 20, radius: 12 };

const dayName = (d) => (d === 0 ? 'Today' : d === 1 ? 'Tomorrow' : null);

function Faces({ guests = [] }) {
  if (!guests.length) return null;
  return (
    <span aria-label={`${guests.length} guests`} style={{ display: 'inline-flex', alignItems: 'center' }}>
      {guests.slice(0, 3).map((g, i) => (
        <span key={g} style={{ marginLeft: i ? -6 : 0, borderRadius: '50%', boxShadow: '0 0 0 2px var(--isla-sheet)' }}>
          <Avatar name={people[g].name} size={agendaSpec.face} />
        </span>
      ))}
      {guests.length > 3 ? (
        <span style={{ fontSize: 11, color: 'var(--isla-inkDim)', marginLeft: 6, fontVariantNumeric: 'tabular-nums' }}>
          +{guests.length - 3}
        </span>
      ) : null}
    </span>
  );
}

function where(e) {
  if (e.place) return e.place;
  if (e.meet) return 'Video call';
  return calendarOf(e).name;
}

function AgendaRow({ event: e, state, act }) {
  const s = agendaSpec;
  const past = e.day < 0 || (e.day === 0 && !e.allDay && e.end <= state.minutes);
  const soon = soonText(e, state.minutes);
  return (
    <Press
      radius={s.radius}
      selected={state.selected === e.id}
      onPress={() => act.select?.(e.id)}
      onContextMenu={(ev) => act.menu?.(ev, e)}
      aria-label={`${e.title}, ${e.allDay ? 'all day' : timeText(e.start)}`}
      style={{ height: s.row }}
    >
      <span
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 12,
          height: s.row,
          padding: '0 12px 0 10px',
          opacity: past ? 0.42 : 1,
        }}
      >
        <span style={{ width: s.time, display: 'grid', flex: 'none', fontVariantNumeric: 'tabular-nums' }}>
          <span style={{ fontSize: 13, fontWeight: 700 }}>{e.allDay ? 'All day' : timeText(e.start)}</span>
          {e.allDay ? null : <span style={{ fontSize: 11, color: 'var(--isla-inkFaint)' }}>{timeText(e.end)}</span>}
        </span>
        <span
          aria-hidden="true"
          style={{
            width: s.bar[0],
            height: s.bar[1],
            borderRadius: 2,
            background: toneOf(calendarOf(e).tone).ink,
            flex: 'none',
          }}
        />
        <span style={{ flex: 1, minWidth: 0, display: 'grid' }}>
          <span
            style={{
              fontSize: 13,
              fontWeight: 600,
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {e.title}
          </span>
          <span
            style={{
              fontSize: 12,
              color: 'var(--isla-inkDim)',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {where(e)}
          </span>
        </span>
        <Faces guests={e.guests} />
        {soon ? (
          <span
            style={{
              width: 72,
              textAlign: 'right',
              fontSize: 12,
              fontWeight: 700,
              color: soon === 'Now' ? 'var(--isla-success)' : 'var(--isla-accent)',
              fontVariantNumeric: 'tabular-nums',
            }}
          >
            {soon}
          </span>
        ) : (
          <span style={{ width: 72 }} />
        )}
      </span>
    </Press>
  );
}

function DayHead({ offset }) {
  return (
    <div
      role="heading"
      aria-level={3}
      style={{
        position: 'sticky',
        top: 0,
        zIndex: 1,
        display: 'flex',
        alignItems: 'baseline',
        gap: 8,
        height: agendaSpec.head,
        padding: '8px 10px 0',
        boxSizing: 'border-box',
        background: 'var(--isla-sheet)',
        fontSize: 13,
      }}
    >
      <b style={{ color: offset === 0 ? 'var(--isla-accent)' : 'var(--isla-ink)' }}>
        {dayName(offset) ?? fullDateOf(offset)}
      </b>
      {dayName(offset) ? <span style={{ color: 'var(--isla-inkDim)' }}>{fullDateOf(offset)}</span> : null}
    </div>
  );
}

function Loading() {
  return (
    <div aria-busy="true" style={{ display: 'grid', gap: 2 }}>
      {[0, 1, 2, 3, 4, 5].map((i) => (
        <RowPlaceholder key={i} height={agendaSpec.row} lead={0} lines={[0.42, 0.24]} />
      ))}
    </div>
  );
}

// `state` ({load, search, selected, minutes}), `events`, `height`, `act`.
export function AgendaView({ state, events, height, act = {} }) {
  if (state.load === 'loading') return <Loading />;
  const q = (state.search ?? '').trim().toLowerCase();
  const list = q
    ? events.filter((e) => e.title.toLowerCase().includes(q) || (e.place ?? '').toLowerCase().includes(q))
    : events;
  const days = [0, 1, 2, 3, 4, 5].filter((d) => eventsOn(list, d).length);
  if (!days.length) {
    const searching = Boolean(q);
    return (
      <div style={{ height, display: 'grid', placeItems: 'center' }}>
        <EmptyState
          glyph={searching ? glyphs.search : glyphs.calendarToday}
          title={searching ? `No events match "${state.search}"` : 'Nothing coming up'}
          body={
            searching
              ? 'Search looks at titles and places in the next 30 days.'
              : 'Your next 7 days are free. Press N to add an event.'
          }
          action={
            searching
              ? { label: 'Clear search', onPress: () => act.search?.('') }
              : { label: 'New event', onPress: act.compose }
          }
        />
      </div>
    );
  }
  return (
    <div
      role="list"
      aria-label="Agenda"
      style={{ height, overflow: 'auto', display: 'grid', alignContent: 'start', gap: 2, paddingBottom: 12 }}
    >
      {days.map((d) => (
        <div key={d} role="presentation" style={{ display: 'contents' }}>
          <DayHead offset={d} />
          {eventsOn(list, d).map((e) => (
            <div key={e.id} role="listitem">
              <AgendaRow event={e} state={state} act={act} />
            </div>
          ))}
        </div>
      ))}
    </div>
  );
}
