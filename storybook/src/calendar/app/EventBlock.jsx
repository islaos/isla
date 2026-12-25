// An event on the week grid: the calendar's tint with a 3 px bar in its ink, the title wrapping to the room it has, the time under it when it fits; past events fade, free time is dashed.
import { calendarOf } from '../data/events.js';
import { timeText } from '../data/time.js';
import { Press } from '../parts/Press.jsx';
import { toneOf } from '../parts/tone.js';

// Proposed (the mock truncated titles to one word at narrow columns):
// radius 8, padding 4 6 4 9, title 12 semibold at 15 px lines, as many
// lines as fit; the time 11 inkDim only from 36 px; a block under 26 px
// shows "09:30 Title" on one line. Selected: a 2 px ring in its ink.
// Narrow blocks (a column under `narrow` px, as when the detail pane is
// open) give the title priority: no time in the one line block, and the
// time line only once the block is tall enough for two title lines too.
export const blockSpec = {
  radius: 8,
  bar: 3,
  title: 12,
  line: 15,
  time: 11,
  timeFrom: 36,
  oneLine: 26,
  pastOpacity: 0.5,
  narrow: 110,
};

function Lines({ event, height, narrow }) {
  const s = blockSpec;
  if (height < s.oneLine) {
    return (
      <span
        style={{
          display: 'block',
          fontSize: s.time,
          lineHeight: `${height - 2}px`,
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {event.allDay || narrow ? null : (
          <b style={{ fontVariantNumeric: 'tabular-nums', color: 'var(--isla-inkDim)' }}>{timeText(event.start)} </b>
        )}
        <b>{event.title}</b>
      </span>
    );
  }
  const withTime = height >= (narrow ? s.timeFrom + s.line : s.timeFrom);
  const lines = Math.max(1, Math.floor((height - 8 - (withTime ? 14 : 0)) / s.line));
  return (
    <>
      <span
        style={{
          display: '-webkit-box',
          WebkitLineClamp: lines,
          WebkitBoxOrient: 'vertical',
          overflow: 'hidden',
          fontSize: s.title,
          fontWeight: 600,
          lineHeight: `${s.line}px`,
          wordBreak: 'break-word',
        }}
      >
        {event.title}
      </span>
      {withTime ? (
        <span
          style={{
            display: 'block',
            fontSize: s.time,
            color: 'var(--isla-inkDim)',
            fontVariantNumeric: 'tabular-nums',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
          }}
        >
          {timeText(event.start)}
          {event.place ? `, ${event.place}` : ''}
        </span>
      ) : null}
    </>
  );
}

// `event`, `height`, `width` (of the block, when known), `selected`, `past`, `onPress`, `onMenu`.
export function EventBlock({ event, height, width, selected, past, onPress, onMenu, style }) {
  const s = blockSpec;
  const tone = toneOf(calendarOf(event).tone);
  const free = event.busy === 'free';
  const label = event.allDay
    ? `${event.title}, all day`
    : `${event.title}, ${timeText(event.start)} to ${timeText(event.end)}`;
  return (
    <Press
      kind="tile"
      radius={s.radius}
      face={free ? 'transparent' : tone.tint}
      onPress={onPress}
      onContextMenu={onMenu}
      aria-label={label}
      title={label}
      aria-pressed={selected}
      style={{
        height,
        opacity: past && !selected ? s.pastOpacity : 1,
        outline: free ? `1px dashed ${tone.ink}` : undefined,
        outlineOffset: -1,
        boxShadow: selected ? `0 0 0 2px ${tone.ink}` : undefined,
        overflow: 'hidden',
        ...style,
      }}
    >
      <span
        aria-hidden="true"
        style={{ position: 'absolute', left: 0, top: 0, bottom: 0, width: s.bar, background: tone.ink }}
      />
      <span style={{ display: 'block', padding: height < s.oneLine ? '0 4px 0 9px' : '4px 4px 4px 9px' }}>
        <Lines event={event} height={height} narrow={width != null && width < s.narrow} />
      </span>
    </Press>
  );
}
