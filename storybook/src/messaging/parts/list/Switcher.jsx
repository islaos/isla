// The Ctrl+K switcher every chat app shares (WhatsApp's switcher.css, slack-final's switcher scene): a sheet over a scrim with a search field, the matching chats and the keys it takes; it also picks where a forward goes.
import { prefersReducedMotion } from '../../../kit/core/use-track.js';
import { SearchField } from '../../../kit/fields/TextField.jsx';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Badge } from '../../../kit/identity/Badge.jsx';
import { changesOf } from '../../../pill/motion/deck.js';
import { revealAt, revealStyle } from '../../../pill/motion/tween.js';
import { switcherMatches } from '../chat-model.js';

// switcher.css: 560 wide, min(470, height - 60) high, 26 from the top, on
// `overlay` radius 22; rows 48 (proposed), the active one `selected`.
export const switcherSpec = { width: 560, maxHeight: 470, top: 26, radius: 22, row: 48 };

function Match({ chat, active, onPick, onHover }) {
  return (
    <div
      role="option"
      aria-selected={active}
      onClick={onPick}
      onPointerEnter={onHover}
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        height: switcherSpec.row,
        padding: '0 12px',
        borderRadius: 14,
        background: active ? 'var(--isla-selected)' : 'transparent',
        cursor: onPick ? 'pointer' : 'default',
      }}
    >
      <Avatar
        name={chat.name}
        size={32}
        glyph={chat.glyph}
        shape={chat.shape ?? 'circle'}
        ring={active ? 'var(--isla-selected)' : 'var(--isla-overlay)'}
      />
      <span style={{ flex: 1, minWidth: 0, display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)' }}>
        <span
          style={{
            fontSize: 14,
            fontWeight: 700,
            color: 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {chat.name}
        </span>
        <span
          style={{
            fontSize: 12,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {chat.preview}
        </span>
      </span>
      {chat.unread ? (
        <Badge count={chat.unread} size="sm" ring="transparent" tone={chat.muted ? 'neutral' : 'accent'} />
      ) : null}
      {active ? <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>Enter</span> : null}
    </div>
  );
}

function fieldKeys(act, matches, sel) {
  return (e) => {
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp')
      return (e.preventDefault(), act.move(e.key === 'ArrowDown' ? 1 : -1));
    if (e.key === 'Enter') return (e.preventDefault(), act.run(matches[sel]));
  };
}

// `history`, `time`, `state` ({switcher: {query, sel, forward}}), `act`
// (chatAct's switcher), `width` and `height` of the page it covers.
export function Switcher({ history, time, state: st, act = {}, width, height }) {
  const p = revealAt(
    changesOf(history, (s) => Boolean(s.switcher)),
    time,
    { inDuration: 180, outDuration: 120 },
  );
  if (!st.switcher || p <= 0) return null;
  const matches = switcherMatches(st);
  const sel = Math.min(st.switcher.sel, Math.max(0, matches.length - 1));
  const h = Math.min(switcherSpec.maxHeight, height - 60);
  const look = revealStyle(p, prefersReducedMotion() ? 1 : 0.96, 12);
  const title = st.switcher.forward ? 'Forward to' : 'Go to chat';
  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 4 }}>
      <div
        aria-hidden="true"
        onClick={act.close}
        style={{ position: 'absolute', inset: 0, borderRadius: 28, background: 'var(--isla-scrim)', opacity: p }}
      />
      <div
        role="dialog"
        aria-label={title}
        style={{
          position: 'absolute',
          top: switcherSpec.top,
          left: (width - switcherSpec.width) / 2,
          width: switcherSpec.width,
          height: h,
          display: 'flex',
          flexDirection: 'column',
          borderRadius: switcherSpec.radius,
          background: 'var(--isla-overlay)',
          boxShadow: '0 18px 48px var(--isla-shadow)',
          transformOrigin: 'top',
          ...look,
        }}
      >
        <div style={{ padding: '12px 12px 8px' }}>
          <div style={{ fontSize: 12, fontWeight: 700, color: 'var(--isla-inkDim)', padding: '0 4px 8px' }}>
            {title}
          </div>
          <SearchField
            size="lg"
            value={st.switcher.query}
            onChange={act.query ?? (() => {})}
            placeholder="Type a name"
            label={title}
            autoFocus={Boolean(act.query)}
            onKeyDown={fieldKeys(act, matches, sel)}
          />
        </div>
        <div
          role="listbox"
          aria-label="Chats"
          style={{
            flex: 1,
            minHeight: 0,
            overflow: 'hidden',
            padding: '0 8px',
            display: 'grid',
            gridTemplateColumns: 'minmax(0, 1fr)',
            alignContent: 'start',
            gap: 2,
          }}
        >
          {matches.map((c, i) => (
            <Match
              key={c.id}
              chat={c}
              active={i === sel}
              onPick={act.run ? () => act.run(c) : undefined}
              onHover={act.select ? () => i !== sel && act.select(i) : undefined}
            />
          ))}
          {!matches.length ? (
            <div style={{ padding: 24, textAlign: 'center', fontSize: 13, color: 'var(--isla-inkDim)' }}>
              No chat called “{st.switcher.query}”
            </div>
          ) : null}
        </div>
        <div style={{ padding: '10px 16px 12px', fontSize: 12, color: 'var(--isla-inkDim)', wordSpacing: 2 }}>
          ↑ ↓ move · Enter open · Esc close
        </div>
      </div>
    </div>
  );
}
