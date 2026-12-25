// The calendar app's toolbar: back and forward, Today, the range as a heading, search, the view switch, calendars and New, on one 40 px line.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { SegmentedControl } from '../../kit/controls/SegmentedControl.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { SearchField } from '../../kit/fields/TextField.jsx';
import { dayMonthOf, dayNumberOf, monthYearOf, weekStartOf } from '../data/time.js';

// calendar-final SPEC (toolbar): 40 high; back and forward 34 round;
// Today a pill; the range 15 bold; search 180; the view switch; an accent
// New. Proposed: the range is a heading (it was a date chip with a
// chevron that opened nothing in the shell yet), and Today is disabled
// while today is on screen.
export const toolbarSpec = { height: 40, search: 200 };

const modes = [
  { value: 'agenda', label: 'Agenda' },
  { value: 'week', label: 'Week' },
  { value: 'month', label: 'Month' },
];

export function rangeTitle(mode) {
  if (mode === 'month') return monthYearOf(0);
  if (mode === 'agenda') return `From ${dayMonthOf(0)}`;
  const start = weekStartOf(0);
  return `${dayNumberOf(start)} to ${dayMonthOf(start + 6)} ${monthYearOf(0).split(' ')[1]}`;
}

// `state` ({mode, search}), `act` ({mode, search, compose, calendars}).
export function Toolbar({ state, act = {} }) {
  return (
    <div
      role="toolbar"
      aria-label="Calendar"
      style={{ display: 'flex', alignItems: 'center', gap: 8, height: toolbarSpec.height }}
    >
      <CircleButton glyph={glyphs.chevronLeft} label="Previous" size={34} variant="quiet" onPress={act.step} />
      <CircleButton glyph={glyphs.chevronRight} label="Next" size={34} variant="quiet" onPress={act.step} />
      <Button size="sm" disabled onPress={act.today}>
        Today
      </Button>
      <h2
        style={{
          margin: '0 0 0 8px',
          fontSize: 15,
          fontWeight: 700,
          whiteSpace: 'nowrap',
          flex: 1,
          minWidth: 0,
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {rangeTitle(state.mode)}
      </h2>
      <SearchField
        value={state.search ?? ''}
        onChange={act.search}
        placeholder="Search events"
        label="Search events"
        style={{ width: toolbarSpec.search }}
      />
      <SegmentedControl options={modes} value={state.mode} onChange={act.mode} label="View" />
      <CircleButton glyph={glyphs.calendarToday} label="Calendars" size={36} onPress={act.calendars} />
      <Button variant="primary" size="sm" glyph={glyphs.plus} onPress={act.compose}>
        New
      </Button>
    </div>
  );
}
