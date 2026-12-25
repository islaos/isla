// The conversation's header (WhatsApp's header.css: 54 high on the sheet): an optional drawer toggle or back, the face, the name over a status that turns into "typing" in the accent, and quiet actions.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';

// `name`, `detail`, `typing` (replaces the detail), `glyph` and `shape`
// for the face (a channel shows its glyph), `lead` (a node before the
// face: the drawer toggle), `actions` ([{glyph, label, onPress, variant}]),
// `children` (extra nodes before the actions, like recents).
export function ChatHeader({
  name,
  detail,
  typing,
  glyph,
  shape,
  lead,
  actions = [],
  children,
  face = true,
  height = 54,
}) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 10, height, padding: '0 8px 0 6px' }}>
      {lead}
      {face ? (
        <Avatar name={name} size={36} glyph={glyph} shape={shape} ring="var(--isla-sheet)" />
      ) : glyph ? (
        <Glyph code={glyph} size={20} color="var(--isla-inkDim)" />
      ) : null}
      <div style={{ flex: 1, minWidth: 0 }}>
        <div
          style={{
            fontSize: 15.5,
            fontWeight: 700,
            color: 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {name}
        </div>
        <div
          aria-live="polite"
          style={{
            fontSize: 12,
            color: typing ? 'var(--isla-accent)' : 'var(--isla-inkDim)',
            fontWeight: typing ? 600 : 400,
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {typing ?? detail}
        </div>
      </div>
      {children}
      {actions.map((a) => (
        <CircleButton
          key={a.label}
          glyph={a.glyph}
          label={a.label}
          size={34}
          variant={a.variant ?? 'quiet'}
          badge={a.badge}
          onPress={a.onPress}
        />
      ))}
    </div>
  );
}
