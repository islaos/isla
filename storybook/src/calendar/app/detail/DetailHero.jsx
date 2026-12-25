// The detail pane's hero: the calendar's tint behind the calendar chip and the event's actions, the title, when it is and how soon.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { calendarOf } from '../../data/events.js';
import { dayMonthOf, lengthText, rangeText, soonText, weekdayLongOf } from '../../data/time.js';
import { toneOf } from '../../parts/tone.js';

// calendar-final SPEC (detail): the hero radius 20 on the calendar's
// tint, padding 14 16 16, the calendar chip 24, the title 19 bold, the
// when line 13 inkDim and the status pill 22 on accentTint.
export const heroSpec = { radius: 20, pad: [14, 16, 16], chip: 24, title: 19, pill: 22 };

const dayWords = (d) =>
  d === 0 ? 'Today' : d === 1 ? 'Tomorrow' : d === -1 ? 'Yesterday' : `${weekdayLongOf(d)} ${dayMonthOf(d)}`;

export function DetailHero({ event: e, minutes, act = {} }) {
  const s = heroSpec;
  const cal = calendarOf(e);
  const tone = toneOf(cal.tone);
  const soon = soonText(e, minutes);
  return (
    <div
      style={{
        borderRadius: s.radius,
        background: tone.tint,
        padding: `${s.pad[0]}px ${s.pad[1]}px ${s.pad[2]}px`,
        display: 'grid',
        gap: 8,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 2 }}>
        <span
          style={{
            display: 'inline-flex',
            alignItems: 'center',
            gap: 6,
            height: s.chip,
            padding: '0 10px',
            borderRadius: s.chip / 2,
            background: 'var(--isla-fill)',
            fontSize: 12,
            fontWeight: 600,
            marginRight: 'auto',
          }}
        >
          <span aria-hidden="true" style={{ width: 8, height: 8, borderRadius: 4, background: tone.ink }} />
          {cal.name}
        </span>
        <CircleButton glyph={glyphs.pencil} label="Edit" size={30} variant="quiet" onPress={act.edit} />
        <CircleButton glyph={glyphs.trash} label="Delete" size={30} variant="quiet" onPress={act.remove} />
        <CircleButton glyph={glyphs.dotsVertical} label="More actions" size={30} variant="quiet" onPress={act.more} />
        <CircleButton glyph={glyphs.close} label="Close details" size={30} variant="quiet" onPress={act.close} />
      </div>
      <h3 style={{ margin: 0, fontSize: s.title, fontWeight: 700, lineHeight: '24px', textWrap: 'balance' }}>
        {e.title}
      </h3>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 8,
          flexWrap: 'wrap',
          fontSize: 13,
          color: 'var(--isla-inkDim)',
        }}
      >
        <span>
          {dayWords(e.day)}, {rangeText(e)}
        </span>
        <span aria-hidden="true">/</span>
        <span>{lengthText(e)}</span>
        {soon ? (
          <span
            style={{
              height: s.pill,
              lineHeight: `${s.pill}px`,
              padding: '0 9px',
              borderRadius: s.pill / 2,
              background: soon === 'Now' ? 'var(--isla-successTint)' : 'var(--isla-accentTint)',
              color: soon === 'Now' ? 'var(--isla-success)' : 'var(--isla-accent)',
              fontSize: 12,
              fontWeight: 700,
            }}
          >
            {soon}
          </span>
        ) : null}
      </div>
    </div>
  );
}
