// The event form for New and Edit: the title, when (with All day), the calendar, a video call, guests, place, reminder and repeat, and notes, labelled rows on a 560 panel with Save on Ctrl+Enter.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { Toggle } from '../../kit/controls/Toggle.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { TextField } from '../../kit/fields/TextField.jsx';
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { calendars, people } from '../data/events.js';
import { dayMonthOf, lengthText, timeText, weekdayOf } from '../data/time.js';
import { Chip } from '../parts/Chip.jsx';
import { KeyHints } from '../parts/KeyHints.jsx';

// calendar-final SPEC (EventForm): 560 wide, radius 24, title 18 bold in
// the field, rows 36 high 10 apart with a 92 px label column, footer
// buttons sm. Proposed: one form for create and edit (the shell had two
// layouts), the account follows the calendar (no separate account
// picker), and the length is shown beside the times.
export const formSpec = { width: 560, radius: 24, pad: 16, label: 92, row: 36, gap: 10 };

function Row({ label, children, top }) {
  return (
    <div style={{ display: 'flex', alignItems: top ? 'flex-start' : 'center', gap: 12, minHeight: formSpec.row }}>
      <span
        style={{
          width: formSpec.label,
          flex: 'none',
          fontSize: 13,
          color: 'var(--isla-inkDim)',
          paddingTop: top ? 9 : 0,
        }}
      >
        {label}
      </span>
      <div style={{ flex: 1, minWidth: 0, display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 6 }}>
        {children}
      </div>
    </div>
  );
}

function When({ form: f, set }) {
  return (
    <Row label="When">
      <Button
        size="sm"
        glyph={glyphs.calendarToday}
        trailing={glyphs.chevronDown}
        onPress={() => set({ day: (f.day + 1) % 7 })}
      >
        {weekdayOf(f.day)}, {dayMonthOf(f.day)}
      </Button>
      {f.allDay ? null : (
        <>
          <Button size="sm" onPress={() => set({ start: f.start + 30, end: f.end + 30 })}>
            {timeText(f.start)}
          </Button>
          <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)' }}>to</span>
          <Button size="sm" onPress={() => set({ end: f.end + 15 })}>
            {timeText(f.end)}
          </Button>
          <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>
            {lengthText(f)}
          </span>
        </>
      )}
      <span style={{ flex: 1 }} />
      <span style={{ fontSize: 13 }}>All day</span>
      <Toggle checked={Boolean(f.allDay)} onChange={(v) => set({ allDay: v })} label="All day" />
    </Row>
  );
}

function Calendars({ form: f, set }) {
  return (
    <Row label="Calendar">
      {calendars
        .filter((c) => c.id !== 'holidays')
        .map((c) => (
          <Chip
            key={c.id}
            label={c.name}
            on={f.cal === c.id}
            onPress={() => set({ cal: c.id })}
            lead={<span style={{ width: 8, height: 8, borderRadius: 4, background: `var(--isla-${c.tone})` }} />}
          />
        ))}
    </Row>
  );
}

function Guests({ form: f, set }) {
  return (
    <Row label="Guests">
      {f.guests.map((id) => (
        <Chip
          key={id}
          label={people[id].name.split(' ')[0]}
          lead={<Avatar name={people[id].name} size={18} ring="var(--isla-fill)" />}
          onRemove={() => set({ guests: f.guests.filter((g) => g !== id) })}
          style={{ paddingLeft: 0 }}
        />
      ))}
      <TextField
        value={f.guestQuery ?? ''}
        onChange={(v) => set({ guestQuery: v })}
        placeholder={f.guests.length ? 'Add more' : 'Add guests by name or email'}
        label="Add guests"
        style={{ flex: 1, minWidth: 150 }}
      />
    </Row>
  );
}

function Fields({ form: f, set }) {
  return (
    <div style={{ display: 'grid', gap: formSpec.gap }}>
      <When form={f} set={set} />
      <Calendars form={f} set={set} />
      <Row label="Video call">
        <span style={{ flex: 1, fontSize: 13, color: f.meet ? 'var(--isla-ink)' : 'var(--isla-inkDim)' }}>
          {f.meet ? 'A call link is added when you save' : 'No call'}
        </span>
        <Toggle checked={Boolean(f.meet)} onChange={(v) => set({ meet: v })} label="Video call" />
      </Row>
      <Guests form={f} set={set} />
      <Row label="Place">
        <TextField
          glyph={0xf034e}
          value={f.place ?? ''}
          onChange={(v) => set({ place: v })}
          placeholder="Add a place"
          label="Place"
          style={{ flex: 1 }}
        />
      </Row>
      <Row label="Reminder">
        <Button
          size="sm"
          glyph={0xf009e}
          trailing={glyphs.chevronDown}
          onPress={() => set({ reminder: f.reminder === '10 minutes before' ? '1 hour before' : '10 minutes before' })}
        >
          {f.reminder}
        </Button>
        <Button
          size="sm"
          glyph={glyphs.repeat}
          trailing={glyphs.chevronDown}
          onPress={() => set({ repeat: f.repeat ? null : 'Every week' })}
        >
          {f.repeat ?? 'Does not repeat'}
        </Button>
      </Row>
      <Row label="Notes">
        <textarea
          className="isla-field"
          value={f.notes ?? ''}
          onChange={(e) => set({ notes: e.target.value })}
          placeholder="Add notes for the guests"
          aria-label="Notes"
          rows={2}
          style={{
            flex: 1,
            minWidth: 0,
            resize: 'none',
            border: 0,
            borderRadius: 14,
            padding: '9px 14px',
            background: 'var(--isla-fill)',
            color: 'var(--isla-ink)',
            caretColor: 'var(--isla-accent)',
            font: 'inherit',
            fontSize: 13,
            lineHeight: '18px',
          }}
        />
      </Row>
    </div>
  );
}

// `form` (the draft: {mode, title, day, start, end, allDay, cal, meet,
// guests, place, reminder, repeat, notes}), `act` ({formPatch, save,
// cancel}), `autoFocus`.
export function EventForm({ form: f, act = {}, autoFocus }) {
  const set = (patch) => act.formPatch?.(patch);
  const ok = f.title.trim().length > 0;
  const keys = (e) => e.key === 'Enter' && (e.ctrlKey || e.metaKey) && ok && act.save?.();
  return (
    <div
      role="dialog"
      aria-label={f.mode === 'edit' ? 'Edit event' : 'New event'}
      onKeyDown={keys}
      style={{
        width: formSpec.width,
        boxSizing: 'border-box',
        padding: formSpec.pad,
        borderRadius: formSpec.radius,
        background: 'var(--isla-overlay)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 12px 32px var(--isla-shadow)',
        display: 'grid',
        gap: 14,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
        <h2 style={{ margin: 0, flex: 1, fontSize: 15, fontWeight: 700 }}>
          {f.mode === 'edit' ? 'Edit event' : 'New event'}
        </h2>
        <CircleButton glyph={glyphs.close} label="Cancel" size={30} variant="quiet" onPress={act.cancel} />
      </div>
      <TextField
        size="lg"
        value={f.title}
        onChange={(v) => set({ title: v })}
        placeholder="Title"
        label="Title"
        autoFocus={autoFocus}
        error={f.tried && !ok ? 'Give the event a title' : undefined}
        style={{ fontSize: 18 }}
      />
      <Fields form={f} set={set} />
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 8,
          paddingTop: 4,
          borderTop: '1px solid var(--isla-line)',
          marginTop: 2,
        }}
      >
        <KeyHints
          hints={[
            [['Ctrl', 'Enter'], 'Save'],
            ['Esc', 'Cancel'],
          ]}
          style={{ flex: 1, paddingTop: 10 }}
        />
        <Button size="sm" variant="quiet" onPress={act.cancel} style={{ marginTop: 10 }}>
          Cancel
        </Button>
        <Button size="sm" variant="primary" disabled={!ok} onPress={act.save} style={{ marginTop: 10 }}>
          {f.mode === 'edit' ? 'Save changes' : 'Save'}
        </Button>
      </div>
    </div>
  );
}
