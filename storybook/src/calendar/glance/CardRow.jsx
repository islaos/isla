// One row of the today card: the start time, the calendar's bar, the title with its place, and the trailing state (a Join pill from ten minutes before, "in 18 min", or nothing for the past).
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { calendarOf } from '../data/events.js';
import { soonText, timeText } from '../data/time.js';
import { Press } from '../parts/Press.jsx';
import { toneOf } from '../parts/tone.js';

// SPEC (card list): rows 40, radius 14, time 40 wide 12 bold tabular,
// bar 4 x 20 radius 2, title 13 semibold, past rows at 0.42, the Join
// pill 28 high from T-10.
export const cardRowSpec = {
  height: 40,
  radius: 14,
  time: 40,
  bar: [4, 20],
  pastOpacity: 0.42,
  join: 28,
  joinFrom: 10,
};

// A sibling of the row's button, never inside it (one control per press).
function JoinPill({ title, onJoin }) {
  return (
    <Press
      kind="capsule"
      radius={cardRowSpec.join / 2}
      face="var(--isla-accent)"
      onPress={onJoin}
      aria-label={`Join ${title}`}
      style={{ width: 'auto', height: cardRowSpec.join, color: 'var(--isla-inkOnAccent)' }}
    >
      <span
        style={{
          display: 'inline-flex',
          alignItems: 'center',
          gap: 6,
          height: cardRowSpec.join,
          padding: '0 12px',
          fontSize: 12,
          fontWeight: 700,
        }}
      >
        <Glyph code={glyphs.video} size={14} color="var(--isla-inkOnAccent)" />
        Join
      </span>
    </Press>
  );
}

export const joinOpen = (event, minutes) =>
  Boolean(event.meet) && event.start - minutes <= cardRowSpec.joinFrom && minutes < event.end;

function Trailing({ event, minutes, onJoin }) {
  if (joinOpen(event, minutes)) return <JoinPill title={event.title} onJoin={onJoin} />;
  const when = soonText(event, minutes);
  if (!when) return null;
  return (
    <span
      style={{
        fontSize: 12,
        fontWeight: 700,
        color: when === 'Now' ? 'var(--isla-success)' : 'var(--isla-accent)',
        fontVariantNumeric: 'tabular-nums',
      }}
    >
      {when}
    </span>
  );
}

export function CardRow({ event, minutes, onOpen, onJoin, onMenu }) {
  const s = cardRowSpec;
  const past = !event.allDay && event.end <= minutes;
  const tone = toneOf(calendarOf(event).tone);
  const join = joinOpen(event, minutes);
  return (
    <div style={{ position: 'relative' }}>
      <Press
        radius={s.radius}
        onPress={onOpen}
        onContextMenu={onMenu}
        aria-label={`${event.title}, ${event.allDay ? 'all day' : timeText(event.start)}`}
        style={{ height: s.height }}
      >
        <span
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 10,
            height: s.height,
            padding: '0 8px 0 10px',
            opacity: past ? s.pastOpacity : 1,
          }}
        >
          <span
            style={{
              width: s.time,
              fontSize: 12,
              fontWeight: 700,
              fontVariantNumeric: 'tabular-nums',
              color: 'var(--isla-inkDim)',
              flex: 'none',
            }}
          >
            {event.allDay ? 'Day' : timeText(event.start)}
          </span>
          <span
            aria-hidden="true"
            style={{ width: s.bar[0], height: s.bar[1], borderRadius: 2, background: tone.ink, flex: 'none' }}
          />
          <span
            style={{
              flex: 1,
              minWidth: 0,
              display: 'flex',
              alignItems: 'baseline',
              gap: 8,
              whiteSpace: 'nowrap',
              overflow: 'hidden',
            }}
          >
            <span style={{ fontSize: 13, fontWeight: 600, overflow: 'hidden', textOverflow: 'ellipsis' }}>
              {event.title}
            </span>
            {event.place ? (
              <span
                style={{ fontSize: 12, color: 'var(--isla-inkFaint)', overflow: 'hidden', textOverflow: 'ellipsis' }}
              >
                {event.place}
              </span>
            ) : null}
          </span>
          {join ? <span style={{ width: 64 }} /> : <Trailing event={event} minutes={minutes} />}
        </span>
      </Press>
      {join ? (
        <span style={{ position: 'absolute', right: 6, top: (s.height - s.join) / 2 }}>
          <Trailing event={event} minutes={minutes} onJoin={onJoin} />
        </span>
      ) : null}
    </div>
  );
}
