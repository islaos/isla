// The island every shell screen lives in: IslaShape hanging from the top edge, sized by PillMotion's spring pairs from a history of views, with its shadows and a clipped body.
import { IslaShape, clampedRadius } from '../../pill/IslaShape.jsx';
import { stateAt } from '../../pill/motion/frame.js';
import { pairsWith, pillAt } from '../../pill/motion/pill-motion.js';
import spec from '../../pill/pill.spec.json';

const pairs = pairsWith();

// The body at `time`: PillMotion's three springs chasing `sizeOf(state,
// t)` ({activity, w, h, r}) through the history. The rest pill is the
// pager activity, so closing takes the shrinking pair and then follows it.
export function islandAt(history, time, sizeOf) {
  const body = pillAt(time, (t) => sizeOf(stateAt(history, t), t), pairs);
  const openness = Math.max(0, Math.min(1, (body.h - spec.shape.compactHeight) / spec.shape.opennessSpan));
  return { ...body, openness };
}

function Shadows({ x, w, h, r, openness }) {
  const { openShadow: o, restShadow: s } = spec.shape;
  const base = { position: 'absolute', left: x, top: 0, width: w, height: h, borderRadius: `0 0 ${r}px ${r}px` };
  return (
    <>
      <div
        aria-hidden="true"
        style={{ ...base, opacity: openness, boxShadow: `0 ${o.offsetY}px ${o.blur}px var(--isla-shadow)` }}
      />
      <div
        aria-hidden="true"
        style={{ ...base, opacity: 1 - openness, boxShadow: `0 ${s.offsetY}px ${s.blur}px var(--isla-restShadow)` }}
      />
    </>
  );
}

// `body` from islandAt; `children` the content, laid out in the body's
// box (it clips them). `label` names the region for assistive tech.
export function Island({ body, label = 'Isla', bodyProps, children }) {
  const { shoulder } = spec.shape;
  const w = Math.max(1, body.w);
  const h = Math.max(1, body.h);
  const width = w + 2 * shoulder;
  return (
    <div
      data-probe="island"
      data-width={w.toFixed(1)}
      data-height={h.toFixed(1)}
      style={{ position: 'absolute', top: 0, left: '50%', marginLeft: -width / 2, width, height: h, zIndex: 2 }}
    >
      <Shadows x={shoulder} w={w} h={h} r={clampedRadius(body.r, w, h)} openness={body.openness} />
      <div style={{ position: 'absolute', inset: 0 }}>
        <IslaShape bodyWidth={w} bodyHeight={h} radius={body.r} shoulder={shoulder} openness={body.openness} />
      </div>
      <section
        aria-label={label}
        {...bodyProps}
        style={{
          position: 'absolute',
          left: shoulder,
          top: 0,
          width: w,
          height: h,
          overflow: 'hidden',
          borderRadius: `0 0 ${clampedRadius(body.r, w, h)}px ${clampedRadius(body.r, w, h)}px`,
          ...bodyProps?.style,
        }}
      >
        {children}
      </section>
    </div>
  );
}

// A desk the island hangs over: the screen's top strip, `height` tall.
export function Desk({ height = 640, children, style }) {
  return (
    <div
      style={{
        position: 'relative',
        width: '100%',
        height,
        overflow: 'hidden',
        background: 'var(--isla-desk)',
        ...style,
      }}
    >
      {children}
    </div>
  );
}
