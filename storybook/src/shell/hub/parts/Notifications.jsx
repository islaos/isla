// The hub's notification history (shell/panel/NotificationHistory.qml): a 40 px header with its count and buttons, then the latest rows, each dismissable.
import { useState } from 'react';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { usePressable } from '../../../kit/core/use-press.js';
import { useTween } from '../../../kit/core/use-track.js';
import { Avatar } from '../../../kit/identity/Avatar.jsx';
import { Glyph } from '../../../pill/content/bits.jsx';
import { hubSpec } from '../hub-layout.js';

const n = hubSpec.notification;
const ellipsis = { whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' };

// NotificationHistory.qml:86-89.
export function historyTitle(count, dnd) {
  if (dnd) return 'Do not disturb is on';
  return count ? `${count} new notification${count === 1 ? '' : 's'}` : 'No notifications';
}

// :103-127: expand (when more are hidden), do not disturb, clear all;
// 30 px quiet circles.
function HistoryHead({ count, hidden, dnd, onExpand, onDnd, onClear }) {
  return (
    <div style={{ height: n.header, display: 'flex', alignItems: 'center', gap: 4, padding: '0 4px 0 12px' }}>
      <span
        role="status"
        style={{
          flex: 1,
          fontSize: 13,
          fontWeight: 700,
          color: dnd ? 'var(--isla-inkDim)' : 'var(--isla-ink)',
          ...ellipsis,
        }}
      >
        {historyTitle(count, dnd)}
      </span>
      {hidden ? (
        <CircleButton
          glyph={glyphs.expand}
          label={`Show ${hidden} more`}
          size={30}
          variant="quiet"
          onPress={onExpand}
        />
      ) : null}
      <CircleButton
        glyph={dnd ? glyphs.bellOff : glyphs.bell}
        label="Do not disturb"
        size={30}
        variant={dnd ? 'toggled' : 'quiet'}
        onPress={onDnd}
      />
      <CircleButton
        glyph={glyphs.clearAll}
        label="Clear all"
        size={30}
        variant="quiet"
        disabled={!count}
        onPress={onClear}
      />
    </div>
  );
}

// One row (:155-259): 2 in from the section, radius 16, the hover fill;
// the sender's avatar 32 at x 10 (proposed, today the app icon), the
// summary 13 bold, the body 12 inkDim, the time 11 inkFaint at the right;
// the 22 px dismiss takes the time's place on hover or focus.
export function NotificationRow({ note, onOpen, onDismiss, onMenu, forced, ...rest }) {
  const { handlers, look } = usePressable({ forced }, 'row');
  const [inside, setInside] = useState(false);
  const near = useTween(inside || look.hover > 0.5 || look.focus > 0.5 || Boolean(forced?.hover), 120);
  return (
    <div
      role="listitem"
      onPointerEnter={() => setInside(true)}
      onPointerLeave={() => setInside(false)}
      onFocusCapture={() => setInside(true)}
      onBlurCapture={() => setInside(false)}
      style={{ position: 'relative', height: n.row, margin: '0 2px' }}
    >
      <button
        type="button"
        aria-label={`${note.who}: ${note.body}, ${note.when} ago, ${note.app}`}
        onClick={() => onOpen?.(note)}
        onContextMenu={(e) => onMenu?.(e, note)}
        {...handlers}
        {...rest}
        style={{
          ...bare,
          position: 'absolute',
          inset: 0,
          borderRadius: 16,
          transform: `scale(${look.scale})`,
          cursor: 'pointer',
          textAlign: 'left',
        }}
      >
        <StateFills hover={look.hover} press={look.press} radius={16} />
        <span style={{ position: 'absolute', left: 10, top: 10 }}>
          <Avatar name={note.who} size={32} ring="var(--isla-sheet)" />
        </span>
        <span
          style={{
            position: 'absolute',
            left: 52,
            right: 56,
            top: 9,
            fontSize: 13,
            fontWeight: 700,
            lineHeight: '17px',
            ...ellipsis,
          }}
        >
          {note.who}
        </span>
        <span
          style={{
            position: 'absolute',
            left: 52,
            right: 16,
            top: 27,
            fontSize: 12,
            lineHeight: '16px',
            color: 'var(--isla-inkDim)',
            ...ellipsis,
          }}
        >
          {note.body}
        </span>
        <span
          style={{
            position: 'absolute',
            right: 12,
            top: 10,
            display: 'flex',
            alignItems: 'center',
            gap: 4,
            fontSize: 11,
            color: 'var(--isla-inkFaint)',
            opacity: 1 - near,
          }}
        >
          <Glyph code={note.glyph} size={11} color="var(--isla-inkFaint)" />
          {note.when}
        </span>
        <FocusRing level={look.focus} radius={16} offset={0} />
      </button>
      <span
        style={{ position: 'absolute', right: 8, top: 6, opacity: near, pointerEvents: near > 0.5 ? 'auto' : 'none' }}
      >
        <CircleButton
          glyph={glyphs.close}
          label={`Dismiss ${note.who}`}
          size={22}
          variant="quiet"
          tabIndex={near > 0.5 ? 0 : -1}
          onPress={() => onDismiss?.(note)}
        />
      </span>
    </div>
  );
}

// The empty history keeps one row's room: a quiet line instead of a hole
// (proposed; today the section shrinks to its header).
function EmptyLine({ dnd }) {
  return (
    <div
      style={{
        height: n.row,
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '0 12px',
        color: 'var(--isla-inkFaint)',
        fontSize: 13,
      }}
    >
      <Glyph code={dnd ? glyphs.bellOff : glyphs.check} size={16} color="var(--isla-inkFaint)" />
      {dnd ? 'New notifications wait here quietly.' : 'You are all caught up.'}
    </div>
  );
}

// `notes` (all), `rows` (how many show), `dnd`, and the handlers.
export function Notifications({
  notes,
  rows,
  dnd = false,
  onOpen,
  onDismiss,
  onMenu,
  onExpand,
  onDnd,
  onClear,
  item = () => ({}),
}) {
  const shown = notes.slice(0, rows);
  return (
    <div style={{ display: 'flex', flexDirection: 'column' }}>
      <HistoryHead
        count={notes.length}
        hidden={notes.length - shown.length}
        dnd={dnd}
        onExpand={onExpand}
        onDnd={onDnd}
        onClear={onClear}
      />
      {shown.length ? (
        <div role="list" aria-label="Notifications">
          {shown.map((note, i) => (
            <NotificationRow
              key={note.id}
              note={note}
              onOpen={onOpen}
              onDismiss={onDismiss}
              onMenu={onMenu}
              {...item(i)}
            />
          ))}
        </div>
      ) : (
        <EmptyLine dnd={dnd} />
      )}
    </div>
  );
}
