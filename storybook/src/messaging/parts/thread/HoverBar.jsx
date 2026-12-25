// The toolbar a hovered or focused message shows: three quick reactions, reply, a thread where the app has them, and more (the same menu as a right click).
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { Glyph } from '../../../pill/content/bits.jsx';
import { hoverBarSpec as s } from '../chat-spec.js';
import { chatGlyphs as g } from '../glyphs.js';

function Tool({ label, glyph, emoji, onPress }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'circle');
  return (
    <button
      type="button"
      aria-label={label}
      title={label}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        width: s.button,
        height: s.button,
        borderRadius: s.buttonRadius,
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={s.buttonRadius} />
      <FocusRing level={look.focus} radius={s.buttonRadius} offset={1} />
      {emoji ? (
        <span style={{ position: 'relative', fontSize: 16, lineHeight: 1 }}>{emoji}</span>
      ) : (
        <Glyph code={glyph} size={18} color="var(--isla-inkDim)" />
      )}
    </button>
  );
}

// `onReact(emoji)`, `onReply`, `onThread` (Slack, Discord), `onMore(e)`.
// It sits on `overlay`, radius 14, 3 px padding (slack-final SPEC.md).
export function HoverBar({ onReact, onReply, onThread, onMore, quick = ['👍', '❤️', '😂'], style }) {
  return (
    <div
      role="toolbar"
      aria-label="Message actions"
      style={{
        display: 'flex',
        gap: 1,
        padding: s.pad,
        borderRadius: s.radius,
        background: 'var(--isla-overlay)',
        boxShadow: '0 4px 14px var(--isla-shadow), 0 0 0 1px var(--isla-line)',
        ...style,
      }}
    >
      {quick.map((e) => (
        <Tool key={e} label={`React ${e}`} emoji={e} onPress={onReact ? () => onReact(e) : undefined} />
      ))}
      <span aria-hidden="true" style={{ width: 1, margin: '6px 3px', background: 'var(--isla-line)' }} />
      <Tool label="Reply" glyph={g.reply} onPress={onReply} />
      {onThread !== undefined ? <Tool label="Reply in thread" glyph={g.thread} onPress={onThread} /> : null}
      <Tool label="More" glyph={g.dots} onPress={onMore} />
    </div>
  );
}
