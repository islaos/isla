// One message in either of the family's two forms: a bubble (WhatsApp, Telegram) or a flat row (Slack, Discord), with its quote, media, reactions, ticks, hover toolbar, arrival motion, right click and keys.
import { curves, prefersReducedMotion } from '../../../kit/core/use-track.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { bubbleSpec as b, chatMotion, flatSpec as f } from '../chat-spec.js';
import { chatGlyphs as g } from '../glyphs.js';
import { HoverBar } from './HoverBar.jsx';
import { Media, ReplyQuote } from './Media.jsx';
import { Reactions } from './Reactions.jsx';

// A message sent in story time rises 8 px and fades in over 220 ms.
export function arrival(m, time) {
  if (m.at == null || prefersReducedMotion()) return {};
  const k = Math.max(0, Math.min(1, (time - m.at) / (chatMotion.sendMs / 1000)));
  return { opacity: k, transform: `translateY(${(1 - curves.outCubic(k)) * chatMotion.rise}px)` };
}

// Mine: one tick when sent, two in the accent once read (1.4 s later in
// story time for a message sent in the story).
function Ticks({ m, time }) {
  const read = m.status === 'read' || (m.at != null && time - m.at > 1.4);
  return (
    <Glyph code={read ? g.checkAll : g.check} size={15} color={read ? 'var(--isla-accent)' : 'var(--isla-inkDim)'} />
  );
}

function Meta({ m, own, time }) {
  return (
    <span
      style={{
        float: 'right',
        display: 'inline-flex',
        alignItems: 'center',
        gap: 3,
        margin: '6px -4px -4px 10px',
        fontSize: b.meta,
        color: own ? 'var(--isla-inkDim)' : 'var(--isla-inkFaint)',
        fontVariantNumeric: 'tabular-nums',
      }}
    >
      {m.pinned ? <Glyph code={g.pin} size={12} color="var(--isla-inkDim)" /> : null}
      {m.edited ? 'edited ' : ''}
      {m.time}
      {own ? <Ticks m={m} time={time} /> : null}
    </span>
  );
}

// `keys` the message's handlers ({onContextMenu, onKeyDown, onPointerEnter,
// onFocus}); `bar` the HoverBar props, shown when `hovered`.
function shell(m, { focusable, keys, label }) {
  return { 'data-msg': m.id, tabIndex: focusable ? 0 : -1, role: 'article', 'aria-label': label, ...keys };
}

// `m`, `own`, `sender` (shown on a group's first incoming bubble),
// `quote` ({who, text}), `first` / `last` of a run, `avatar` (the face
// beside the last bubble in a group), `hovered`, `bar`, `keys`, `time`.
export function BubbleMessage({
  m,
  own,
  sender,
  quote,
  last = true,
  avatar,
  hovered,
  bar,
  keys = {},
  focusable,
  time,
  onToggle,
}) {
  const r = b.radius;
  const radius = own ? `${r}px ${r}px ${last ? b.tail : r}px ${r}px` : `${r}px ${r}px ${r}px ${last ? b.tail : r}px`;
  const label = `${own ? 'You' : (sender ?? 'Message')} at ${m.time}: ${m.text ?? m.media?.kind ?? ''}`;
  return (
    <div
      {...shell(m, { focusable, keys, label })}
      style={{
        position: 'relative',
        display: 'flex',
        alignItems: 'flex-end',
        gap: 8,
        justifyContent: own ? 'flex-end' : 'flex-start',
        outline: 'none',
        marginTop: last ? 0 : 0,
        ...arrival(m, time),
      }}
    >
      {avatar !== undefined ? (
        <span style={{ width: 28, flex: 'none' }}>
          {avatar ? <Avatar name={avatar} size={28} ring="var(--isla-sheet)" /> : null}
        </span>
      ) : null}
      <div
        style={{
          position: 'relative',
          maxWidth: `${b.maxWidth * 100}%`,
          display: 'flex',
          flexDirection: 'column',
          alignItems: own ? 'flex-end' : 'flex-start',
        }}
      >
        <div
          style={{
            padding: m.media?.kind === 'image' ? 4 : `${b.padY}px ${b.padX}px`,
            borderRadius: radius,
            background: own ? 'var(--isla-accentTint)' : 'var(--isla-raised)',
            color: 'var(--isla-ink)',
            boxShadow: hovered ? '0 0 0 2px var(--isla-fillHover)' : 'none',
            display: 'grid',
            gap: 6,
            minWidth: 64,
          }}
        >
          {sender && !own ? (
            <span
              style={{
                fontSize: 12.5,
                fontWeight: 700,
                color: 'var(--isla-accent)',
                padding: m.media?.kind === 'image' ? '3px 8px 0' : 0,
              }}
            >
              {sender}
            </span>
          ) : null}
          {quote ? <ReplyQuote who={quote.who} text={quote.text} compact /> : null}
          <Media media={m.media} />
          <div
            style={{
              fontSize: b.text,
              lineHeight: `${b.line}px`,
              overflowWrap: 'anywhere',
              padding: m.media?.kind === 'image' ? '0 8px 4px' : 0,
            }}
          >
            {m.text}
            <Meta m={m} own={own} time={time} />
          </div>
        </div>
        <Reactions reactions={m.reactions} time={time} onToggle={onToggle} align={own ? 'flex-end' : 'flex-start'} />
        {hovered && bar ? (
          <HoverBar
            {...bar}
            style={{ position: 'absolute', top: -22, [own ? 'right' : 'left']: 'calc(100% - 60px)', zIndex: 2 }}
          />
        ) : null}
      </div>
    </div>
  );
}

function FlatHead({ m, sender, tag }) {
  return (
    <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
      <span style={{ fontSize: f.sender, fontWeight: 700, color: 'var(--isla-ink)' }}>{sender}</span>
      {tag ? (
        <span
          style={{
            fontSize: 10.5,
            fontWeight: 700,
            color: 'var(--isla-accent)',
            background: 'var(--isla-accentTint)',
            borderRadius: 6,
            padding: '1px 5px',
          }}
        >
          {tag}
        </span>
      ) : null}
      <span style={{ fontSize: 12, color: 'var(--isla-inkFaint)', fontVariantNumeric: 'tabular-nums' }}>{m.time}</span>
      {m.edited ? <span style={{ fontSize: 11.5, color: 'var(--isla-inkFaint)' }}>(edited)</span> : null}
    </div>
  );
}

// Slack's "3 replies" line under a message that has a thread.
function Replies({ m, onOpen }) {
  if (!m.replies) return null;
  return (
    <button
      type="button"
      onClick={onOpen}
      style={{
        appearance: 'none',
        border: 0,
        background: 'transparent',
        font: 'inherit',
        display: 'inline-flex',
        alignItems: 'center',
        gap: 8,
        marginTop: 4,
        padding: '3px 8px 3px 3px',
        borderRadius: 10,
        cursor: onOpen ? 'pointer' : 'default',
      }}
    >
      {m.replies.who.map((w) => (
        <Avatar key={w} name={w} size={22} shape="square" />
      ))}
      <span style={{ fontSize: 13, fontWeight: 700, color: 'var(--isla-accent)' }}>{m.replies.count} replies</span>
      <span style={{ fontSize: 12.5, color: 'var(--isla-inkFaint)' }}>Last reply {m.replies.last}</span>
    </button>
  );
}

// `round` Discord's circle avatars; `first` starts a run (avatar and
// name); later ones indent under it. `onThread` opens Replies.
export function FlatMessage({
  m,
  sender,
  tag,
  quote,
  first = true,
  round = false,
  hovered,
  bar,
  keys = {},
  focusable,
  time,
  onToggle,
  onThread,
  mentioned,
}) {
  const size = round ? f.round : f.avatar;
  const label = `${sender} at ${m.time}: ${m.text ?? m.media?.kind ?? ''}`;
  return (
    <div
      {...shell(m, { focusable, keys, label })}
      style={{
        position: 'relative',
        display: 'flex',
        gap: f.gap,
        padding: first ? '8px 20px 3px 18px' : '2px 20px 3px 18px',
        background: mentioned ? 'var(--isla-mention)' : hovered ? 'var(--isla-fillHover)' : 'transparent',
        boxShadow: mentioned ? 'inset 3px 0 0 var(--isla-warning)' : 'none',
        outline: 'none',
        ...arrival(m, time),
      }}
    >
      <span style={{ width: size, flex: 'none', display: 'flex', justifyContent: 'center' }}>
        {first ? (
          <Avatar name={sender} size={size} shape={round ? 'circle' : 'square'} />
        ) : hovered ? (
          <span style={{ fontSize: 11, lineHeight: '22px', color: 'var(--isla-inkFaint)' }}>{m.time}</span>
        ) : null}
      </span>
      <div style={{ flex: 1, minWidth: 0, display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)', gap: 4 }}>
        {quote ? <ReplyQuote who={quote.who} text={quote.text} compact /> : null}
        {first ? <FlatHead m={m} sender={sender} tag={tag} /> : null}
        {m.text ? (
          <div
            style={{
              fontSize: f.text,
              lineHeight: f.line,
              color: 'var(--isla-ink)',
              opacity: 0.92,
              overflowWrap: 'anywhere',
            }}
          >
            {m.text}
          </div>
        ) : null}
        {m.media ? (
          <div style={{ justifySelf: 'start' }}>
            <Media media={m.media} />
          </div>
        ) : null}
        <Reactions reactions={m.reactions} time={time} onToggle={onToggle} />
        <Replies m={m} onOpen={onThread} />
      </div>
      {hovered && bar ? <HoverBar {...bar} style={{ position: 'absolute', top: -16, right: 20, zIndex: 2 }} /> : null}
    </div>
  );
}
