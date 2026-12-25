// A keyboard list of rows with one choice: Up and Down move it, Home and End jump, the chosen row stays in view. Used by language, keyboard, zones, networks and disks.
import { useEffect, useRef } from 'react';
import { Row, glyphs } from '../../kit';
import { Glyph } from '../../pill/content/bits.jsx';

// `items`: [{id, title, detail, glyph, trailing, disabled}]; `onPick(id)`.
export function PickList({
  items,
  value,
  onPick,
  label,
  density = 'list',
  height,
  empty = 'Nothing matches.',
  hint,
  onActivate,
}) {
  const box = useRef(null);
  const at = items.findIndex((i) => i.id === value);
  useEffect(() => {
    box.current?.querySelector('[aria-current="true"]')?.scrollIntoView({ block: 'nearest' });
  }, [value]);
  const move = (by) => {
    const open = items.filter((i) => !i.disabled);
    const now = open.findIndex((i) => i.id === value);
    const next = open[Math.max(0, Math.min(open.length - 1, now + by))];
    if (next) onPick(next.id);
  };
  const keys = { ArrowDown: () => move(1), ArrowUp: () => move(-1), Home: () => move(-999), End: () => move(999) };
  return (
    <div
      ref={box}
      role="listbox"
      tabIndex={0}
      aria-label={label}
      aria-activedescendant={at >= 0 ? `pick-${value}` : undefined}
      onKeyDown={(e) => {
        if (keys[e.key]) {
          e.preventDefault();
          keys[e.key]();
        }
        if (e.key === ' ' && onActivate) {
          e.preventDefault();
          onActivate(value);
        }
      }}
      style={{
        height,
        overflowY: 'auto',
        display: 'flex',
        flexDirection: 'column',
        gap: 2,
        outline: 'none',
        scrollbarWidth: 'thin',
        margin: '0 -6px',
        padding: '0 6px',
      }}
    >
      {items.length === 0 ? (
        <p style={{ margin: '32px 0', textAlign: 'center', color: 'var(--isla-inkFaint)', fontSize: 13 }}>{empty}</p>
      ) : null}
      {items.map((i) => (
        <Row
          key={i.id}
          id={`pick-${i.id}`}
          role="option"
          tabIndex={-1}
          density={density}
          title={i.title}
          detail={i.detail}
          glyph={i.glyph}
          trailing={i.id === value ? <Glyph code={glyphs.check} size={16} color="var(--isla-accent)" /> : i.trailing}
          disabled={i.disabled}
          selected={i.id === value}
          hint={i.id === value ? hint : undefined}
          onPress={() => onPick(i.id)}
        />
      ))}
    </div>
  );
}
