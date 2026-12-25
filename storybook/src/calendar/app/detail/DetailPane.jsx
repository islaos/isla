// The event detail pane beside the grid: the hero, the call, where, the guests, the notes, the reminder and the account, with the answer bar pinned at the bottom.
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { Glyph } from '../../../pill/content/bits.jsx';
import { accountOf } from '../../data/events.js';
import { DetailHero } from './DetailHero.jsx';
import { Guests } from './Guests.jsx';
import { MeetBlock } from './MeetBlock.jsx';

// calendar-final SPEC: the pane 340 wide, radius 20, padding 10, its
// sections 16 apart, info lines 13 with a 16 px inkFaint glyph; the
// answer bar 52 at the bottom. Proposed: the answer is the kit's
// segmented control (it was three 28 px chips), Going / Maybe / No.
export const paneSpec = { width: 340, radius: 20, pad: 10, gap: 16, answer: 52 };

const answers = [
  { value: 'yes', label: 'Going' },
  { value: 'maybe', label: 'Maybe' },
  { value: 'no', label: 'No' },
];

function Line({ glyph, children, dim }) {
  return (
    <div
      style={{
        display: 'flex',
        gap: 10,
        alignItems: 'flex-start',
        fontSize: 13,
        lineHeight: '18px',
        color: dim ? 'var(--isla-inkDim)' : 'var(--isla-ink)',
      }}
    >
      <Glyph code={glyph} size={16} color="var(--isla-inkFaint)" style={{ marginTop: 1 }} />
      <span style={{ flex: 1, minWidth: 0 }}>{children}</span>
    </div>
  );
}

function Body({ event: e, minutes, act }) {
  return (
    <div
      style={{
        flex: 1,
        overflow: 'auto',
        display: 'grid',
        gridTemplateColumns: 'minmax(0, 1fr)',
        alignContent: 'start',
        gap: paneSpec.gap,
        padding: '0 6px 12px',
      }}
    >
      {e.meet ? <MeetBlock event={e} minutes={minutes} act={act} /> : null}
      {e.place ? <Line glyph={0xf034e}>{e.place}</Line> : null}
      {e.guests?.length ? <Guests guests={e.guests} /> : null}
      {e.notes ? <Line glyph={0xf0279}>{e.notes}</Line> : null}
      {e.repeat ? (
        <Line glyph={0xf0456} dim>
          {e.repeat}
        </Line>
      ) : null}
      <Line glyph={0xf009e} dim>
        {e.reminder ? `Reminder ${e.reminder}` : 'Reminder 10 minutes before'}
      </Line>
      <Line glyph={glyphs.account} dim>
        {accountOf(e).name}, {accountOf(e).address}
      </Line>
    </div>
  );
}

// `event`, `minutes`, `act` ({edit, remove, more, close, join, copy, answer}).
export function DetailPane({ event: e, minutes, height, act = {} }) {
  const s = paneSpec;
  return (
    <aside
      aria-label={`${e.title}, details`}
      style={{
        width: s.width,
        height,
        boxSizing: 'border-box',
        borderRadius: s.radius,
        background: 'var(--isla-raised)',
        padding: s.pad,
        display: 'flex',
        flexDirection: 'column',
        gap: 12,
      }}
    >
      <DetailHero event={e} minutes={minutes} act={act} />
      <Body event={e} minutes={minutes} act={act} />
      {e.guests?.length ? (
        <div
          style={{
            height: s.answer,
            display: 'flex',
            alignItems: 'center',
            gap: 10,
            padding: '0 6px',
            borderTop: '1px solid var(--isla-line)',
          }}
        >
          <span style={{ flex: 1, fontSize: 13, fontWeight: 700 }}>Your answer</span>
          <SegmentedControl
            options={answers}
            value={e.rsvp ?? 'yes'}
            onChange={(v) => act.answer?.(e, v)}
            label="Your answer"
          />
        </div>
      ) : null}
    </aside>
  );
}
