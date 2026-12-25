// Loading rows shaped like the rows they stand for (art, title, sub), with one light sweep across them in story time (spotify/kit/Bone.qml).
import { prefersReducedMotion } from '../../kit/core/use-track.js';

const sweepPeriod = 1.4;

function Bone({ width, height, radius, sweep }) {
  return (
    <span
      style={{
        position: 'relative',
        display: 'block',
        width,
        height,
        borderRadius: radius,
        background: 'var(--isla-fill)',
        overflow: 'hidden',
        flex: 'none',
      }}
    >
      <span
        style={{
          position: 'absolute',
          inset: 0,
          background: 'linear-gradient(90deg, transparent, var(--isla-fillHover), transparent)',
          transform: `translateX(${(sweep * 2.4 - 1.2) * 100}%)`,
        }}
      />
    </span>
  );
}

// `time`; `rows`; `art` the art size (0 for none); `round` art for artists;
// `rowHeight`. Widths vary row to row so it never reads as a table.
export function Skeleton({ time, rows = 5, art = 32, round = false, rowHeight = 48, label = 'Loading' }) {
  const widths = [
    [62, 38],
    [48, 30],
    [70, 44],
    [54, 26],
    [40, 34],
    [66, 40],
  ];
  return (
    <div role="status" aria-label={label} style={{ display: 'grid' }}>
      {Array.from({ length: rows }, (_, i) => {
        const sweep = prefersReducedMotion()
          ? -1
          : ((((time - i * 0.08) % sweepPeriod) + sweepPeriod) % sweepPeriod) / sweepPeriod;
        const [w1, w2] = widths[i % widths.length];
        return (
          <div key={i} style={{ height: rowHeight, display: 'flex', alignItems: 'center', gap: 12, padding: '0 8px' }}>
            {art ? <Bone width={art} height={art} radius={round ? art / 2 : 8} sweep={sweep} /> : null}
            <div style={{ display: 'grid', gap: 6, flex: 1 }}>
              <Bone width={`${w1}%`} height={10} radius={5} sweep={sweep} />
              <Bone width={`${w2}%`} height={8} radius={4} sweep={sweep} />
            </div>
          </div>
        );
      })}
    </div>
  );
}
