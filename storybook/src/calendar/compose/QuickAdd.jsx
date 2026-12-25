// Quick add: one sentence in a 48 px field, what it understood as chips under it as you type, a warning line when it overlaps something, and Add or More options.
import { Button } from '../../kit/buttons/Button.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { TextField } from '../../kit/fields/TextField.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { calendars } from '../data/events.js';
import { dayMonthOf, rangeText, weekdayOf } from '../data/time.js';
import { Chip } from '../parts/Chip.jsx';
import { KeyHints } from '../parts/KeyHints.jsx';
import { conflictsOf, parseQuick, quickDayText } from './quick-parse.js';

// calendar-final SPEC (QuickAdd): 520 wide, the launcher's 48 px field,
// parsed chips 26 under it, a 32 px conflict line radius 12 on
// warningTint, footer buttons sm. Proposed: the chips say what was read
// (a faint chip for what was not, so the defaults are visible), and the
// calendar is guessed from the words (lunch goes to Personal).
export const quickSpec = { width: 520, radius: 24, pad: 12, gap: 10, conflict: 32, conflictRadius: 12 };

// Tuesday is 2: the story's today (6 October 2026).
const todayWeekday = 2;

export function quickDraft(text) {
  return parseQuick(text, todayWeekday, calendars);
}

function Parsed({ draft }) {
  const cal = calendars.find((c) => c.id === draft.cal);
  const dot = <span style={{ width: 8, height: 8, borderRadius: 4, background: `var(--isla-${cal.tone})` }} />;
  return (
    <div aria-label="Understood" style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
      <Chip
        glyph={glyphs.calendarToday}
        label={`${quickDayText(draft)}, ${dayMonthOf(draft.day)}`}
        on={draft.parts.day}
      />
      <Chip glyph={0xf0150} label={draft.start == null ? 'All day' : rangeText(draft)} on={draft.parts.time} />
      {draft.place ? <Chip glyph={0xf034e} label={draft.place} on /> : null}
      <Chip lead={dot} label={cal.name} on={draft.parts.cal} />
    </div>
  );
}

function Conflict({ draft, events }) {
  const hits = conflictsOf(draft, events);
  if (!hits.length) return null;
  const first = hits[0];
  return (
    <div
      role="status"
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        height: quickSpec.conflict,
        padding: '0 12px',
        borderRadius: quickSpec.conflictRadius,
        background: 'var(--isla-warningTint)',
        fontSize: 12,
      }}
    >
      <Glyph code={glyphs.alert} size={14} color="var(--isla-warning)" />
      <span style={{ flex: 1, minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
        Overlaps <b>{first.title}</b>, {weekdayOf(first.day)} {rangeText(first)}
        {hits.length > 1 ? ` and ${hits.length - 1} more` : ''}
      </span>
    </div>
  );
}

// `text` the sentence, `events` to check against, `act` ({quickText,
// quickAdd, quickMore, cancel}), `autoFocus`.
export function QuickAdd({ text, events, act = {}, autoFocus }) {
  const draft = quickDraft(text);
  const ready = draft.title.length > 0;
  const keys = (e) => {
    if (e.key === 'Enter' && ready) act.quickAdd?.(draft);
    if (e.key === 'Tab' && !e.shiftKey && ready) (e.preventDefault(), act.quickMore?.(draft));
  };
  return (
    <div
      role="dialog"
      aria-label="Quick add"
      style={{
        width: quickSpec.width,
        boxSizing: 'border-box',
        padding: quickSpec.pad,
        borderRadius: quickSpec.radius,
        background: 'var(--isla-overlay)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 12px 32px var(--isla-shadow)',
        display: 'grid',
        gap: quickSpec.gap,
      }}
    >
      <TextField
        size="lg"
        glyph={glyphs.plus}
        value={text}
        onChange={act.quickText}
        onKeyDown={keys}
        autoFocus={autoFocus}
        placeholder="Coffee with Ines Thursday 15:00 at Casa Verde"
        label="New event"
      />
      {text ? (
        <Parsed draft={draft} />
      ) : (
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', padding: '0 4px' }}>
          Type a title, a day, a time and a place, in any order.
        </span>
      )}
      {text ? <Conflict draft={draft} events={events} /> : null}
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, paddingTop: 2 }}>
        <KeyHints
          hints={[
            ['Enter', 'Add'],
            ['Tab', 'More options'],
            ['Esc', 'Cancel'],
          ]}
          style={{ flex: 1 }}
        />
        <Button size="sm" variant="quiet" disabled={!ready} onPress={() => act.quickMore?.(draft)}>
          More options
        </Button>
        <Button size="sm" variant="primary" disabled={!ready} onPress={() => act.quickAdd?.(draft)}>
          Add
        </Button>
      </div>
    </div>
  );
}
