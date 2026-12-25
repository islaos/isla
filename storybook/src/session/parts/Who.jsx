// Who is signing in: the avatar and the name under the clock; with more than one account on the machine the line is a button that opens the account list.
import { Avatar } from '../../kit/identity/Avatar.jsx';
import { Glyph } from '../../pill/content/bits.jsx';
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../kit/core/use-press.js';
import { glyphs } from '../../kit/core/glyphs.js';

// `person` ({name}), `switchable` (more accounts), `open` (the list is
// out), `onPress`, `forced`.
export function Who({ person, switchable = false, open = false, onPress, forced }) {
  const { handlers, look } = usePressable({ disabled: !switchable, forced }, 'row');
  const Tag = switchable ? 'button' : 'div';
  return (
    <Tag
      {...(switchable
        ? {
            type: 'button',
            'aria-expanded': open,
            'aria-label': `${person.name}, switch account`,
            onClick: onPress,
            ...mergeHandlers(handlers, {}),
          }
        : {})}
      style={{
        ...bare,
        position: 'relative',
        justifySelf: 'center',
        height: 36,
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: switchable ? '0 12px 0 0' : 0,
        borderRadius: 18,
        color: 'var(--isla-ink)',
        transform: `scale(${switchable ? look.scale : 1})`,
      }}
    >
      {switchable ? <StateFills hover={look.hover} press={look.press} radius={18} /> : null}
      <Avatar name={person.name} size={36} style={{ position: 'relative' }} />
      <span style={{ position: 'relative', fontSize: 15, fontWeight: 700 }}>{person.name}</span>
      {switchable ? (
        <Glyph
          code={open ? glyphs.chevronUp : glyphs.chevronDown}
          size={16}
          color="var(--isla-inkDim)"
          style={{ position: 'relative' }}
        />
      ) : null}
      {switchable ? <FocusRing level={look.focus} radius={18} /> : null}
    </Tag>
  );
}
