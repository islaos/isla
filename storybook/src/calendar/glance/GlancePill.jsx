// The calendar glance in the pill (shell/glances/calendar): the next event's dot, its title and when it starts, 32 high, sized to its words.
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { calendarOf } from '../data/events.js';
import { soonText } from '../data/time.js';
import { textWidth } from '../parts/measure.js';
import { toneOf } from '../parts/tone.js';

// calendar-final SPEC (glance): 32 high, padding 0 16 0 14, gap 8, an
// 8 px dot in the calendar's tone, title 13 semibold at most 220, the
// "when" 13 bold accent, tabular.
export const glanceSpec = { height: 32, padLeft: 14, padRight: 16, gap: 8, dot: 8, titleMax: 220, text: 13 };

export function glanceWidth(event, minutes, family) {
  const s = glanceSpec;
  const title = Math.min(s.titleMax, textWidth(event.title, s.text, 600, family));
  const when = textWidth(soonText(event, minutes) ?? '', s.text, 700, family);
  return s.padLeft + s.dot + s.gap + title + s.gap + when + s.padRight;
}

export function GlancePill({ event, minutes, width }) {
  const s = glanceSpec;
  const tone = toneOf(calendarOf(event).tone);
  const when = soonText(event, minutes);
  return (
    <div
      style={{
        position: 'absolute',
        top: 0,
        left: (width - glanceWidth(event, minutes, useIslaTheme().fonts.font)) / 2,
        height: s.height,
        display: 'flex',
        alignItems: 'center',
        gap: s.gap,
        padding: `0 ${s.padRight}px 0 ${s.padLeft}px`,
        whiteSpace: 'nowrap',
        fontSize: s.text,
      }}
    >
      <span
        aria-hidden="true"
        style={{ width: s.dot, height: s.dot, borderRadius: s.dot / 2, background: tone.ink, flex: 'none' }}
      />
      <span style={{ fontWeight: 600, maxWidth: s.titleMax, overflow: 'hidden', textOverflow: 'ellipsis' }}>
        {event.title}
      </span>
      <span style={{ fontWeight: 700, color: 'var(--isla-accent)', fontVariantNumeric: 'tabular-nums' }}>{when}</span>
    </div>
  );
}
