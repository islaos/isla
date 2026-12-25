// One chat in a list: avatar with presence, name and time over the last message or a typing line, the muted and pinned marks and the unread badge; press, hover, focus and right click.
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { mergeHandlers, usePressable } from '../../../kit/core/use-press.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Badge } from '../../../kit/identity/Badge.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { rowSpec as s } from '../chat-spec.js';
import { chatGlyphs as g } from '../glyphs.js';

const line = { minWidth: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' };

function Marks({ chat }) {
  const lit = chat.unread || chat.marked;
  return (
    <span style={{ display: 'flex', alignItems: 'center', gap: 4, flex: 'none' }}>
      {chat.muted ? <Glyph code={g.bellOff} size={14} color="var(--isla-inkFaint)" /> : null}
      {chat.pinned && !lit ? <Glyph code={g.pin} size={14} color="var(--isla-inkFaint)" /> : null}
      {chat.mention ? (
        <span
          role="img"
          aria-label="Mentions you"
          style={{
            width: 20,
            height: 20,
            borderRadius: 10,
            background: 'var(--isla-accent)',
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          <Glyph code={g.at} size={13} color="var(--isla-inkOnAccent)" />
        </span>
      ) : null}
      {chat.unread ? (
        <Badge count={chat.unread} tone={chat.muted ? 'neutral' : 'accent'} label={`${chat.unread} unread`} />
      ) : chat.marked ? (
        <Badge dot label="Marked unread" style={{ width: 12, height: 12 }} />
      ) : null}
    </span>
  );
}

function Preview({ chat, typing }) {
  if (typing) return <span style={{ ...line, flex: 1, color: 'var(--isla-accent)', fontWeight: 600 }}>{typing}</span>;
  const lit = chat.unread || chat.marked;
  return (
    <span style={{ ...line, flex: 1, color: lit ? 'var(--isla-ink)' : 'var(--isla-inkDim)' }}>
      {chat.draft ? (
        <>
          <span style={{ color: 'var(--isla-danger)' }}>Draft: </span>
          {chat.draft}
        </>
      ) : (
        chat.preview
      )}
    </span>
  );
}

// `chat` ({name, preview, time, unread, marked, muted, pinned, presence,
// glyph, shape}), `typing` (a line in the accent instead of the preview),
// `selected`, `focusable` (its roving tab stop), `onPress`, `onMenu(e)`.
export function ChatRow({ chat, typing, selected = false, focusable = false, forced, onPress, onMenu }) {
  const { handlers, look } = usePressable({ disabled: !onPress, forced }, 'row');
  const lit = chat.unread || chat.marked;
  const keys = { onKeyDown: (e) => (e.key === 'ContextMenu' || (e.shiftKey && e.key === 'F10')) && onMenu?.(e) };
  return (
    <button
      type="button"
      data-row={chat.id}
      tabIndex={focusable ? 0 : -1}
      aria-current={selected || undefined}
      aria-label={`${chat.name}${chat.unread ? `, ${chat.unread} unread` : ''}${chat.muted ? ', muted' : ''}`}
      onClick={onPress}
      onContextMenu={onMenu}
      {...mergeHandlers(handlers, keys)}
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
      <Avatar
        name={chat.name}
        size={s.avatar}
        glyph={chat.glyph}
        shape={chat.shape ?? 'circle'}
        presence={chat.presence}
        ring={selected ? 'var(--isla-selected)' : 'var(--isla-raised)'}
      />
      <span
        style={{
          position: 'relative',
          flex: 1,
          minWidth: 0,
          display: 'grid',
          gridTemplateColumns: 'minmax(0, 1fr)',
          gap: 3,
        }}
      >
        <span style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
          <span style={{ ...line, flex: 1, fontSize: s.title, fontWeight: lit ? 700 : 600, color: 'var(--isla-ink)' }}>
            {chat.name}
          </span>
          <span
            style={{
              fontSize: s.time,
              fontVariantNumeric: 'tabular-nums',
              color: lit && !chat.muted ? 'var(--isla-accent)' : 'var(--isla-inkFaint)',
              fontWeight: lit ? 700 : 400,
            }}
          >
            {chat.time}
          </span>
        </span>
        <span
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 6,
            fontSize: s.preview,
            lineHeight: '18px',
            minHeight: 20,
          }}
        >
          <Preview chat={chat} typing={typing} />
          <Marks chat={chat} />
        </span>
      </span>
    </button>
  );
}
