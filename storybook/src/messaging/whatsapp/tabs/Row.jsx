// The list parts the Status and Calls tabs share: a row, its section caption, and an avatar inside its status ring.
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { rowSpec as s } from '../../parts/chat-spec.js';
import { tabSpec } from './spec.js';

export const line = { minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' };

// An avatar inside its status ring: one arc per update, accent while new,
// `line` once seen.
export function Ringed({ name, count, seen, size = s.avatar }) {
  const step = 360 / count;
  const gap = count > 1 ? tabSpec.gapDeg : 0;
  const tone = seen ? 'var(--isla-inkFaint)' : 'var(--isla-accent)';
  const arcs = Array.from(
    { length: count },
    (_, i) =>
      `${tone} ${i * step + gap / 2}deg ${(i + 1) * step - gap / 2}deg, transparent ${(i + 1) * step - gap / 2}deg ${(i + 1) * step + gap / 2}deg`,
  ).join(', ');
  return (
    <span style={{ position: 'relative', display: 'inline-flex', flex: 'none', padding: 3, borderRadius: '50%' }}>
      <span
        aria-hidden="true"
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: '50%',
          background: `conic-gradient(${arcs})`,
          WebkitMask: `radial-gradient(farthest-side, transparent calc(100% - ${tabSpec.ring}px), #000 calc(100% - ${tabSpec.ring}px))`,
          mask: `radial-gradient(farthest-side, transparent calc(100% - ${tabSpec.ring}px), #000 calc(100% - ${tabSpec.ring}px))`,
        }}
      />
      <Avatar name={name} size={size - 6} ring="var(--isla-raised)" />
    </span>
  );
}

// A list row for the two tabs: `lead` node, `title`, `sub` node, `trail`.
export function Row({ id, lead, title, sub, trail, selected, label, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'row');
  return (
    <button
      type="button"
      data-row={id}
      aria-label={label}
      aria-current={selected || undefined}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        boxSizing: 'border-box',
        display: 'flex',
        alignItems: 'center',
        gap: s.gap,
        width: '100%',
        height: s.height,
        padding: `0 ${s.padX}px`,
        borderRadius: s.radius,
        background: selected ? 'var(--isla-selected)' : 'transparent',
        transform: `scale(${look.scale})`,
        textAlign: 'left',
        cursor: onPress ? 'pointer' : 'default',
      }}
    >
      <StateFills hover={selected ? 0 : look.hover} press={look.press} radius={s.radius} />
      <FocusRing level={look.focus} radius={s.radius} offset={-2} />
      {lead}
      <span style={{ flex: 1, minWidth: 0, display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)', gap: 3 }}>
        <span style={{ ...line, fontSize: s.title, fontWeight: 600, color: 'var(--isla-ink)' }}>{title}</span>
        <span
          style={{
            ...line,
            display: 'flex',
            alignItems: 'center',
            gap: 4,
            fontSize: s.preview,
            color: 'var(--isla-inkDim)',
          }}
        >
          {sub}
        </span>
      </span>
      {trail}
    </button>
  );
}

export const Caption = ({ children }) => (
  <div
    style={{
      padding: '12px 16px 4px',
      fontSize: 12,
      fontWeight: 700,
      letterSpacing: 0.4,
      textTransform: 'uppercase',
      color: 'var(--isla-inkFaint)',
    }}
  >
    {children}
  </div>
);
