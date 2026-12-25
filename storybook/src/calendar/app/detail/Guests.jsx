// The guest list in the event detail: the count with how they answered, then each guest's face, name, role and answer mark, in two columns.
import { glyphs } from '../../../kit/core/glyphs.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { people } from '../../data/events.js';

// calendar-final SPEC: guests in two columns, 24 px faces, the name 12
// semibold over the answer 11 inkFaint, a 14 px mark. The answers are
// fictional and fixed per guest.
const answers = ['yes', 'yes', 'maybe', 'yes', 'waiting', 'no'];
const marks = {
  yes: { glyph: glyphs.check, ink: 'var(--isla-success)', text: 'Going' },
  maybe: { glyph: glyphs.information, ink: 'var(--isla-warning)', text: 'Maybe' },
  no: { glyph: glyphs.close, ink: 'var(--isla-danger)', text: 'Not going' },
  waiting: { glyph: null, ink: 'var(--isla-inkFaint)', text: 'No answer yet' },
};

export function guestAnswers(guests) {
  return guests.map((g, i) => ({
    id: g,
    ...people[g],
    answer: i === 0 ? 'yes' : answers[i % answers.length],
    organizer: i === 0,
  }));
}

export function Guests({ guests = [] }) {
  const list = guestAnswers(guests);
  const count = (a) => list.filter((g) => g.answer === a).length;
  const summary = [
    count('yes') && `${count('yes')} going`,
    count('maybe') && `${count('maybe')} maybe`,
    count('waiting') && `${count('waiting')} waiting`,
  ]
    .filter(Boolean)
    .join(', ');
  return (
    <section aria-label="Guests" style={{ display: 'grid', gap: 10 }}>
      <div style={{ display: 'flex', alignItems: 'baseline', gap: 8, fontSize: 13 }}>
        <b>{list.length + 1} guests</b>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{summary}</span>
      </div>
      <ul
        style={{
          listStyle: 'none',
          margin: 0,
          padding: 0,
          display: 'grid',
          gridTemplateColumns: '1fr 1fr',
          gap: '10px 12px',
        }}
      >
        {list.map((g) => {
          const m = marks[g.answer];
          return (
            <li key={g.id} style={{ display: 'flex', alignItems: 'center', gap: 8, minWidth: 0 }}>
              <Avatar name={g.name} size={24} />
              <span style={{ flex: 1, minWidth: 0, display: 'grid' }}>
                <span
                  style={{
                    fontSize: 12,
                    fontWeight: 600,
                    whiteSpace: 'nowrap',
                    overflow: 'hidden',
                    textOverflow: 'ellipsis',
                  }}
                >
                  {g.name}
                </span>
                <span style={{ fontSize: 11, color: g.organizer ? 'var(--isla-accent)' : 'var(--isla-inkFaint)' }}>
                  {g.organizer ? 'Organizer' : m.text}
                </span>
              </span>
              {m.glyph ? <Glyph code={m.glyph} size={14} color={m.ink} /> : null}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
