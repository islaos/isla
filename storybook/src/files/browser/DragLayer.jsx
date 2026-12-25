// What a drag draws over the browser body: the rubber band that selects what it crosses, and the proxy under the pointer (the first item, a card behind it for more, the count) with where a drop would go.
import { changesOf } from '../../pill/motion/deck.js';
import { revealAt } from '../../pill/motion/tween.js';
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { lastOf } from '../../calendar/compose/Overlays.jsx';
import { itemOf } from '../data/files-state.js';
import { nameOfPath } from '../data/tree.js';
import { Thumb } from '../parts/KindIcon.jsx';

// RubberBand.qml:157-170: accentTint with a 1 px accent border at 0.75,
// radius 6, 90 ms in and 220 ms out. DragProxy.qml:29-73: 34 x 34,
// radius 10, on `overlay` with a 1 px border; the count 18 high, radius
// 9, on the accent, bold 11. Proposed: the proxy grows to 48 and shows
// the first item itself with a card fanned behind it for a group, and a
// chip under it names the drop ("Move to Pictures").
export const dragSpec = { band: { radius: 6, in: 90, out: 220 }, proxy: 48, radius: 12, count: 18, fan: 6 };

function Band({ history, time }) {
  const p = revealAt(
    changesOf(history, (s) => Boolean(s.band)),
    time,
    { inDuration: dragSpec.band.in, outDuration: dragSpec.band.out },
  );
  const b = lastOf(history, time, 'band');
  if (!b || p <= 0.001) return null;
  return (
    <div
      aria-hidden="true"
      style={{
        position: 'absolute',
        left: Math.min(b.x0, b.x1),
        top: Math.min(b.y0, b.y1),
        width: Math.abs(b.x1 - b.x0),
        height: Math.abs(b.y1 - b.y0),
        borderRadius: dragSpec.band.radius,
        background: 'var(--isla-accentTint)',
        boxShadow: 'inset 0 0 0 1px color-mix(in srgb, var(--isla-accent) 75%, transparent)',
        opacity: p,
        pointerEvents: 'none',
      }}
    />
  );
}

function Proxy({ drag, st }) {
  const s = dragSpec;
  const first = itemOf(st, drag.ids[0]);
  const where = drag.overPath ? nameOfPath(drag.overPath) : drag.over ? itemOf(st, drag.over)?.name : null;
  return (
    <div
      aria-hidden="true"
      style={{
        position: 'absolute',
        left: drag.x - s.proxy / 2,
        top: drag.y - s.proxy / 2,
        pointerEvents: 'none',
        zIndex: 4,
      }}
    >
      {drag.ids.length > 1 ? (
        <span
          style={{
            position: 'absolute',
            inset: 0,
            borderRadius: s.radius,
            background: 'var(--isla-overlay)',
            border: '1px solid var(--isla-line)',
            transform: `rotate(${s.fan}deg) translate(4px, -2px)`,
          }}
        />
      ) : null}
      <span
        style={{
          position: 'relative',
          display: 'grid',
          placeItems: 'center',
          width: s.proxy,
          height: s.proxy,
          boxSizing: 'border-box',
          borderRadius: s.radius,
          background: 'var(--isla-overlay)',
          border: '1px solid var(--isla-line)',
          boxShadow: '0 10px 24px var(--isla-shadow)',
          overflow: 'hidden',
          transform: 'rotate(-3deg)',
        }}
      >
        <Thumb item={first} width={s.proxy - 8} height={s.proxy - 8} radius={8} />
      </span>
      {drag.ids.length > 1 ? (
        <span
          style={{
            position: 'absolute',
            right: -8,
            top: -8,
            minWidth: s.count,
            height: s.count,
            padding: '0 5px',
            boxSizing: 'border-box',
            borderRadius: s.count / 2,
            background: 'var(--isla-accent)',
            color: 'var(--isla-inkOnAccent)',
            fontSize: 11,
            fontWeight: 700,
            lineHeight: `${s.count}px`,
            textAlign: 'center',
          }}
        >
          {drag.ids.length}
        </span>
      ) : null}
      {where ? (
        <span
          style={{
            position: 'absolute',
            left: s.proxy / 2,
            top: s.proxy + 8,
            transform: 'translateX(-50%)',
            display: 'inline-flex',
            alignItems: 'center',
            gap: 5,
            height: 24,
            padding: '0 10px',
            borderRadius: 12,
            background: 'var(--isla-accent)',
            color: 'var(--isla-inkOnAccent)',
            fontSize: 12,
            fontWeight: 600,
            whiteSpace: 'nowrap',
          }}
        >
          <Glyph code={glyphs.folder} size={13} color="var(--isla-inkOnAccent)" />
          Move to {where}
        </span>
      ) : null}
    </div>
  );
}

// The band over the body, in the body's coordinates: `history`, `time`.
export const RubberBand = Band;

// The proxy over the whole app, in the app's coordinates: `state.drag`,
// or `live`, a drag the pointer drives (the Interactive story).
export function DragProxy({ state: st, live }) {
  const drag = live ?? st.drag;
  return drag ? <Proxy drag={drag} st={st} /> : null;
}
