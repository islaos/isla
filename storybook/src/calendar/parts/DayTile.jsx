// The day tile (calendar-final card header): the weekday in danger caps over the day number, a calendar page at a glance.
import { dayNumberOf, weekdayOf } from '../data/time.js';

// SPEC: 46 x 50, radius 14 on `fill`; weekday 10 bold caps danger with
// 0.6 letter spacing; day 22 bold tabular.
export const dayTileSpec = { width: 46, height: 50, radius: 14, weekday: 10, day: 22 };

export function DayTile({ offset = 0, size = 1, face = 'var(--isla-fill)' }) {
  const s = dayTileSpec;
  return (
    <div
      aria-hidden="true"
      style={{
        width: s.width * size,
        height: s.height * size,
        borderRadius: s.radius * size,
        background: face,
        display: 'grid',
        alignContent: 'center',
        justifyItems: 'center',
        gap: 1,
        flex: 'none',
      }}
    >
      <span
        style={{
          fontSize: s.weekday * size,
          fontWeight: 700,
          letterSpacing: 0.6,
          textTransform: 'uppercase',
          color: 'var(--isla-danger)',
          lineHeight: 1.1,
        }}
      >
        {weekdayOf(offset)}
      </span>
      <span style={{ fontSize: s.day * size, fontWeight: 700, fontVariantNumeric: 'tabular-nums', lineHeight: 1 }}>
        {dayNumberOf(offset)}
      </span>
    </div>
  );
}
