// A row of the history: one notification on the raised fill (its face, summary, body, app and time, a dismiss button on hover), or a conversation stacked under its newest message that opens into its older lines.
import { useState } from 'react';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { usePressable } from '../../kit/core/use-press.js';
import { useTween } from '../../kit/core/use-track.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { NoteFace } from '../banner/NoteFace.jsx';
import { agoText, noteApps, notes, spoken } from '../data/notes.js';
import { notifSpec } from '../data/notif-model.js';

const h = notifSpec.history;
const clip = { whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' };

// NoticeRow.qml:7, 74, 109-179: 52 tall, radius 18, the 36 picture, the
// summary 14 bold and body 12 dim, the app and time 11 faint on the right.
function Top({ id, count, open, onPress, onDismiss, onMenu }) {
  const n = notes[id];
  const [hover, setHover] = useState(false);
  const { handlers, look } = usePressable({}, 'row');
  const swap = useTween(hover || look.focus > 0.5);
  const label =
    count > 1
      ? `${n.from}, ${count} notifications. ${open ? 'Show less' : 'Show all'}`
      : `${n.from}: ${spoken(n.body)}. Open`;
  return (
    <div
      onPointerEnter={() => setHover(true)}
      onPointerLeave={() => setHover(false)}
      style={{ position: 'relative', height: h.row }}
    >
      <button
        type="button"
        aria-label={label}
        aria-expanded={count > 1 ? open : undefined}
        onClick={onPress}
        onContextMenu={onMenu}
        {...handlers}
        style={{
          ...bare,
          position: 'absolute',
          inset: 0,
          display: 'flex',
          alignItems: 'center',
          gap: 12,
          padding: '0 12px 0 8px',
          borderRadius: 18,
          cursor: 'pointer',
          textAlign: 'left',
          transform: `scale(${look.scale})`,
        }}
      >
        <StateFills hover={look.hover} press={look.press} radius={18} />
        <NoteFace id={id} size={36} ring="var(--isla-raised)" />
        <span style={{ position: 'relative', flex: 1, minWidth: 0, display: 'grid', gap: 1 }}>
          <span style={{ display: 'flex', alignItems: 'center', gap: 6, minWidth: 0 }}>
            <span style={{ ...clip, fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)' }}>{n.from}</span>
            {count > 1 ? (
              <span
                style={{
                  flex: 'none',
                  height: 18,
                  minWidth: 18,
                  padding: '0 5px',
                  boxSizing: 'border-box',
                  borderRadius: 9,
                  background: 'var(--isla-fill)',
                  fontSize: 11,
                  fontWeight: 700,
                  color: 'var(--isla-inkDim)',
                  display: 'grid',
                  placeItems: 'center',
                }}
              >
                {count}
              </span>
            ) : null}
          </span>
          <span style={{ ...clip, fontSize: 12.5, color: 'var(--isla-inkDim)' }}>
            {open && count > 1 ? `${count} messages, newest first` : n.body}
          </span>
        </span>
        <span
          style={{
            position: 'relative',
            flex: 'none',
            display: 'grid',
            justifyItems: 'end',
            gap: 2,
            fontSize: 11,
            color: 'var(--isla-inkFaint)',
            opacity: 1 - swap,
            minWidth: 28,
          }}
        >
          <span>{noteApps[n.app].name}</span>
          <span style={{ display: 'flex', alignItems: 'center', gap: 2 }}>
            {count > 1 ? (
              <Glyph
                code={glyphs.chevronDown}
                size={12}
                color="var(--isla-inkFaint)"
                style={{ transform: `rotate(${open ? 180 : 0}deg)` }}
              />
            ) : null}
            {agoText(n.ago)}
          </span>
        </span>
        <FocusRing level={look.focus} radius={18} offset={-2} />
      </button>
      <span
        style={{ position: 'absolute', right: 10, top: 12, opacity: swap, pointerEvents: swap > 0.5 ? 'auto' : 'none' }}
      >
        <CircleButton
          glyph={glyphs.close}
          label={count > 1 ? `Dismiss ${n.from}, all ${count}` : `Dismiss ${n.from}`}
          size={28}
          variant="default"
          onPress={onDismiss}
        />
      </span>
    </div>
  );
}

// An older message of an open conversation: 40 tall, its text at the
// summary's x (every message of an open conversation), pressable to open it in the banner.
function Sub({ id, onPress, onMenu }) {
  const n = notes[id];
  const { handlers, look } = usePressable({}, 'row');
  return (
    <button
      type="button"
      aria-label={`${n.from}: ${spoken(n.body)}. Open`}
      onClick={onPress}
      onContextMenu={onMenu}
      {...handlers}
      style={{
        ...bare,
        position: 'relative',
        height: h.sub,
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '0 12px 0 56px',
        borderRadius: 14,
        cursor: 'pointer',
        textAlign: 'left',
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={14} />
      <span
        style={{ ...clip, position: 'relative', flex: 1, minWidth: 0, fontSize: 12.5, color: 'var(--isla-inkDim)' }}
      >
        {n.body}
      </span>
      <span style={{ position: 'relative', flex: 'none', fontSize: 11, color: 'var(--isla-inkFaint)' }}>
        {agoText(n.ago)}
      </span>
      <FocusRing level={look.focus} radius={14} offset={-2} />
    </button>
  );
}

// `group` ({key, ids}), `open` (its key is in the open list), `on`
// ({note(id), toggle(key), dismiss(ids), menu(e, ids)}).
export function NoteGroup({ group, open, on }) {
  const [first] = group.ids;
  const many = group.ids.length > 1;
  const press = many ? () => on.toggle(group.key) : () => on.note(first);
  return (
    <div
      role="listitem"
      style={{
        position: 'relative',
        height: notifSpec.history.row + (many ? (open ? group.ids.length * h.sub + 6 : h.peek) : 0),
      }}
    >
      {many && !open ? (
        <div
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: 10,
            right: 10,
            bottom: 0,
            height: 20,
            borderRadius: '0 0 14px 14px',
            background: 'var(--isla-raised)',
            opacity: 0.55,
          }}
        />
      ) : null}
      <div
        style={{
          position: 'relative',
          borderRadius: 18,
          background: 'var(--isla-raised)',
          display: 'grid',
          gridTemplateColumns: 'minmax(0, 1fr)',
          paddingBottom: open && many ? 6 : 0,
        }}
      >
        <Top
          id={first}
          count={group.ids.length}
          open={open}
          onPress={press}
          onDismiss={() => on.dismiss(group.ids)}
          onMenu={(e) => on.menu(e, group.ids)}
        />
        {open && many
          ? group.ids.map((id) => <Sub key={id} id={id} onPress={() => on.note(id)} onMenu={(e) => on.menu(e, [id])} />)
          : null}
      </div>
    </div>
  );
}
