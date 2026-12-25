// A new notification on the pill: the sender, the summary and app, one line of body, a count when others wait under it, and the 5 s ring that pauses under the pointer; plus the stack's peek below the island.
import { FocusRing, bare } from '../../kit/core/Layers.jsx';
import { usePressable } from '../../kit/core/use-press.js';
import { LifeRing } from '../../pill/content/bits.jsx';
import { noteApps, notes, spoken } from '../data/notes.js';
import { notifSpec, remainingAt } from '../data/notif-model.js';
import { NoteFace } from './NoteFace.jsx';

const clip = { whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' };

function Count({ n }) {
  return (
    <span
      aria-label={`${n} more`}
      style={{
        flex: 'none',
        minWidth: notifSpec.glance.count,
        height: 20,
        padding: '0 6px',
        boxSizing: 'border-box',
        borderRadius: 10,
        background: 'var(--isla-fill)',
        color: 'var(--isla-ink)',
        fontSize: 11.5,
        fontWeight: 700,
        display: 'grid',
        placeItems: 'center',
        fontVariantNumeric: 'tabular-nums',
      }}
    >
      +{n}
    </span>
  );
}

// `state`, `time`; `on` ({open, hold, release, menu}). The row is one
// button: a press opens the banner, right click its quick actions.
export function NoteGlance({ state: st, time, on = {} }) {
  const g = notifSpec.glance;
  const n = notes[st.note];
  const { handlers, look } = usePressable({}, 'row');
  const label = `${n.from}, ${noteApps[n.app].name}: ${spoken(n.body)}${st.stack.length ? `. ${st.stack.length} more` : ''}. Open`;
  return (
    <button
      type="button"
      aria-label={label}
      onClick={on.open}
      onPointerEnter={on.hold}
      onPointerLeave={on.release}
      onFocus={on.hold}
      onBlur={on.release}
      onContextMenu={on.menu}
      {...handlers}
      style={{
        ...bare,
        position: 'absolute',
        inset: 0,
        display: 'flex',
        alignItems: 'center',
        gap: g.gap,
        padding: `0 ${g.padR}px 0 ${g.padL}px`,
        cursor: 'pointer',
        borderRadius: g.r,
        transform: `scale(${look.scale})`,
        textAlign: 'left',
      }}
    >
      <FocusRing level={look.focus} radius={g.r - 2} offset={-2} />
      <NoteFace id={st.note} size={g.face} />
      <span style={{ display: 'grid', gap: 1, flex: 1, minWidth: 0 }}>
        <span style={{ display: 'flex', alignItems: 'baseline', gap: 6, minWidth: 0 }}>
          <span style={{ ...clip, fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)' }}>{n.from}</span>
          <span style={{ flex: 'none', fontSize: 11, color: 'var(--isla-inkFaint)' }}>{noteApps[n.app].name}</span>
        </span>
        <span style={{ ...clip, fontSize: 12, color: 'var(--isla-inkDim)' }}>{n.body}</span>
      </span>
      {st.stack.length ? <Count n={st.stack.length} /> : null}
      <span style={{ flex: 'none', paddingLeft: 4, fontSize: 12, color: 'var(--isla-inkFaint)' }}>now</span>
      <span title={st.hold ? 'Paused while you read' : undefined} style={{ flex: 'none', display: 'block' }}>
        <LifeRing
          size={18}
          stroke={2.5}
          value={remainingAt(st, time)}
          color={st.hold ? 'var(--isla-inkDim)' : 'var(--isla-accent)'}
        />
      </span>
    </button>
  );
}

// The waiting notifications as thin edges under the island (proposed): up
// to two, each 14 px narrower and 5 px lower, fading with `shown`.
export function StackPeek({ count, body, shown }) {
  const s = notifSpec.stack;
  const layers = Math.min(s.layers, count);
  if (!layers || shown <= 0.001) return null;
  return Array.from({ length: layers }, (_, i) => {
    const w = body.w - 2 * s.inset * (i + 1);
    return (
      <div
        key={i}
        aria-hidden="true"
        style={{
          position: 'absolute',
          top: body.h - 12,
          left: '50%',
          width: w,
          marginLeft: -w / 2,
          height: 12 + s.peek * (i + 1),
          borderRadius: `0 0 ${16 - i * 2}px ${16 - i * 2}px`,
          background: 'var(--isla-raised)',
          opacity: shown * (0.9 - i * 0.3),
          zIndex: 1 - i,
          transform: `translateY(${(1 - shown) * -6}px)`,
          boxShadow: 'inset 0 -1px 0 var(--isla-line), 0 4px 12px var(--isla-shadow)',
        }}
      />
    );
  });
}
