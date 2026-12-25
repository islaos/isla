// The account list that takes the form's place when the machine has more than one account: a row each, the current one marked.
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';
import spec from '../session.spec.json';

const { picker } = spec;

export const listHeight = (n) => n * picker.row + (n - 1) * picker.gap;

function Entry({ person, current, onPress, forced }) {
  const { handlers, look } = usePressable({ forced }, 'row');
  return (
    <button
      type="button"
      aria-current={current}
      onClick={onPress}
      {...mergeHandlers(handlers, {})}
      style={{
        ...bare,
        position: 'relative',
        height: picker.row,
        borderRadius: 18,
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: '0 16px 0 10px',
        color: 'var(--isla-ink)',
        textAlign: 'left',
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills
        hover={look.hover}
        press={look.press}
        radius={18}
        hoverColor={current ? 'var(--isla-accentTint)' : undefined}
      />
      {current ? (
        <span
          aria-hidden="true"
          style={{ position: 'absolute', inset: 0, borderRadius: 18, background: 'var(--isla-accentTint)' }}
        />
      ) : null}
      <Avatar name={person.name} size={picker.avatar} style={{ position: 'relative' }} />
      <span style={{ position: 'relative', flex: 1, display: 'grid' }}>
        <span style={{ fontSize: 14, fontWeight: 700 }}>{person.name}</span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{person.handle}</span>
      </span>
      {current ? (
        <Glyph code={glyphs.check} size={16} color="var(--isla-accent)" style={{ position: 'relative' }} />
      ) : null}
      <FocusRing level={look.focus} radius={18} />
    </button>
  );
}

// `people`, `current` (an id), `onPick(id)`, `focused` (an id a still
// rings).
export function UserList({ people, current, onPick, focused }) {
  return (
    <div role="group" aria-label="Accounts" style={{ display: 'grid', gap: picker.gap }}>
      {people.map((p) => (
        <Entry
          key={p.id}
          person={p}
          current={p.id === current}
          onPress={() => onPick(p.id)}
          forced={focused === p.id ? { focus: true } : undefined}
        />
      ))}
    </div>
  );
}
