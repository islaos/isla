// Tabs as a sidebar nav (vertical, an app's sections) or a row of capsules (horizontal, a screen's views), the current one lit and arrow keys walking them.
import { useRef } from 'react';
import { Glyph } from '../../pill/content/bits.jsx';
import { FocusRing, StateFills, bare } from '../core/Layers.jsx';
import { usePressable } from '../core/use-press.js';
import { useTween } from '../core/use-track.js';

// Proposed, from the settings sidebar and the gestures mock's chips:
// vertical items 36 high, radius 12, padding 0 10, glyph 16 8 before a 13
// label; horizontal items 32 high, radius 16, padding 0 14. The current
// item sits on `selected` with its glyph in the accent and its label bold;
// a count (Badge-like, 11 bold tnum) trails.
export const tabsSpec = {
  vertical: { height: 36, radius: 12, padX: 10, font: 13, glyph: 16, gap: 8 },
  horizontal: { height: 32, radius: 16, padX: 14, font: 13, glyph: 16, gap: 8 },
};

function Tab({ item, on, s, vertical, onPick, onKey, forced }) {
  const { handlers, look } = usePressable({ forced }, vertical ? 'row' : 'capsule');
  const lit = useTween(on);
  return (
    <button
      type="button"
      role="tab"
      aria-selected={on}
      tabIndex={on ? 0 : -1}
      data-tab={item.id}
      onClick={() => onPick(item.id)}
      {...handlers}
      onKeyDown={(e) => {
        handlers.onKeyDown?.(e);
        onKey(e);
      }}
      style={{
        ...bare,
        display: 'flex',
        alignItems: 'center',
        gap: s.gap,
        height: s.height,
        padding: `0 ${s.padX}px`,
        borderRadius: s.radius,
        width: vertical ? '100%' : undefined,
        boxSizing: 'border-box',
        transform: `scale(${look.scale})`,
      }}
    >
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: s.radius,
          background: 'var(--isla-selected)',
          opacity: lit,
        }}
      />
      <StateFills hover={on ? 0 : look.hover} press={look.press} radius={s.radius} />
      {item.glyph ? (
        <Glyph
          code={item.glyph}
          size={s.glyph}
          color={on ? 'var(--isla-accent)' : 'var(--isla-inkDim)'}
          style={{ position: 'relative' }}
        />
      ) : null}
      <span
        style={{
          position: 'relative',
          flex: vertical ? 1 : undefined,
          textAlign: 'left',
          fontSize: s.font,
          fontWeight: on ? 700 : 400,
          color: on ? 'var(--isla-ink)' : 'var(--isla-inkDim)',
          whiteSpace: 'nowrap',
        }}
      >
        {item.label}
      </span>
      {item.count ? (
        <span
          style={{
            position: 'relative',
            fontSize: 11,
            fontWeight: 700,
            fontVariantNumeric: 'tabular-nums',
            color: 'var(--isla-inkFaint)',
          }}
        >
          {item.count}
        </span>
      ) : null}
      <FocusRing level={look.focus} radius={s.radius} offset={vertical ? 0 : 3} />
    </button>
  );
}

// `items` [{id, label, glyph?, count?}], `value`, `onChange(id)`,
// `orientation` ('vertical' or 'horizontal'), `label`, `forced` ({focus:
// id}). Arrow keys, Home and End move the selection and the focus.
export function Tabs({ items, value, onChange, orientation = 'vertical', label, forced = {}, style }) {
  const root = useRef(null);
  const vertical = orientation === 'vertical';
  const s = tabsSpec[orientation];
  const at = items.findIndex((i) => i.id === value);
  const onKey = (e) => {
    const back = vertical ? 'ArrowUp' : 'ArrowLeft';
    const fwd = vertical ? 'ArrowDown' : 'ArrowRight';
    const keys = { [back]: at - 1, [fwd]: at + 1, Home: 0, End: items.length - 1 };
    if (!(e.key in keys)) return;
    e.preventDefault();
    const next = items[(keys[e.key] + items.length) % items.length];
    onChange?.(next.id);
    requestAnimationFrame(() => root.current?.querySelector(`[data-tab="${next.id}"]`)?.focus());
  };
  return (
    <div
      ref={root}
      role="tablist"
      aria-label={label}
      aria-orientation={orientation}
      style={{ display: 'flex', flexDirection: vertical ? 'column' : 'row', gap: vertical ? 2 : 4, ...style }}
    >
      {items.map((item) => (
        <Tab
          key={item.id}
          item={item}
          on={item.id === value}
          s={s}
          vertical={vertical}
          onPick={onChange}
          onKey={onKey}
          forced={forced.focus === item.id ? { focus: true } : undefined}
        />
      ))}
    </div>
  );
}
