// The reminder ten minutes before an event: the island as a 56 px banner with the day tile, the title, how soon and where, and Join when there is a call.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { calendarOf } from '../data/events.js';
import { soonText } from '../data/time.js';
import { DayTile } from '../parts/DayTile.jsx';
import { toneOf } from '../parts/tone.js';

// pill.spec.json (the notification pill): 56 high, radius 26, pad 8.
// Proposed: the reminder is the notification pill with the calendar's day
// tile as its icon and Join in place of Open, so a call is one press away.
export const reminderSpec = { width: 404, height: 56, pad: 8, tile: 40 };

// `event`, `minutes`, `act` ({join, open, dismiss}).
export function ReminderBanner({ event: e, minutes, act = {} }) {
  const s = reminderSpec;
  const tone = toneOf(calendarOf(e).tone);
  const where = e.meet ? 'Video call' : (e.place ?? calendarOf(e).name);
  return (
    <div
      role="alert"
      aria-label={`${e.title}, ${soonText(e, minutes)}`}
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: `0 ${s.pad + 2}px 0 ${s.pad}px`,
      }}
    >
      <DayTile offset={e.day} size={s.tile / 50} face={tone.tint} />
      <div style={{ flex: 1, minWidth: 0, display: 'grid' }}>
        <span
          style={{ fontSize: 13, fontWeight: 700, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}
        >
          {e.title}
        </span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', whiteSpace: 'nowrap' }}>
          <b style={{ color: 'var(--isla-accent)', fontVariantNumeric: 'tabular-nums' }}>{soonText(e, minutes)}</b>,{' '}
          {where}
        </span>
      </div>
      {e.meet ? (
        <Button variant="primary" size="sm" glyph={glyphs.video} onPress={act.join}>
          Join
        </Button>
      ) : (
        <Button size="sm" onPress={act.open}>
          Open
        </Button>
      )}
      <CircleButton glyph={glyphs.close} label="Dismiss" size={32} variant="quiet" onPress={act.dismiss} />
    </div>
  );
}
