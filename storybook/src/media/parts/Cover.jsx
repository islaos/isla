// Generative cover art: a small SVG drawn from a recipe ({kind, ink}) so no story ships a real album cover; tide, pines, stripes, disc, grid and road.
import { useId } from 'react';

// Each drawing fills a 100 x 100 box; `a`, `b`, `c` are the recipe's inks
// (light, mid, ground) and `id` keeps gradient ids unique on the page.
const drawings = {
  tide: (a, b, c, id) => (
    <>
      <linearGradient id={`${id}s`} x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor={a} />
        <stop offset="0.55" stopColor={b} />
        <stop offset="0.56" stopColor={c} />
      </linearGradient>
      <rect width="100" height="100" fill={`url(#${id}s)`} />
      <circle cx="50" cy="56" r="18" fill={b} opacity="0.95" />
      {[62, 70, 78, 86, 94].map((y, i) => (
        <path
          key={y}
          d={`M0 ${y} Q 25 ${y - 4 + i} 50 ${y} T 100 ${y}`}
          fill="none"
          stroke={a}
          strokeOpacity={0.55 - i * 0.08}
          strokeWidth="2"
        />
      ))}
    </>
  ),
  pines: (a, b, c, id) => (
    <>
      <linearGradient id={`${id}s`} x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor={a} />
        <stop offset="1" stopColor={b} />
      </linearGradient>
      <rect width="100" height="100" fill={`url(#${id}s)`} />
      <circle cx="72" cy="28" r="10" fill={a} opacity="0.9" />
      {[8, 26, 44, 62, 80].map((x, i) => (
        <path
          key={x}
          d={`M${x} ${100} L${x + 10} ${48 + (i % 2) * 12} L${x + 20} 100 Z`}
          fill={c}
          opacity={0.75 + (i % 2) * 0.25}
        />
      ))}
    </>
  ),
  stripes: (a, b, c) => (
    <>
      <rect width="100" height="100" fill={c} />
      {Array.from({ length: 9 }, (_, i) => (
        <rect
          key={i}
          x={-40 + i * 18}
          y="-20"
          width="8"
          height="160"
          transform="rotate(28 50 50)"
          fill={i % 2 ? a : b}
          opacity={0.35 + (i % 3) * 0.25}
        />
      ))}
      <rect x="18" y="18" width="64" height="64" rx="32" fill="none" stroke={a} strokeWidth="1.5" opacity="0.8" />
    </>
  ),
  disc: (a, b, c) => (
    <>
      <rect width="100" height="100" fill={c} />
      {[44, 34, 24, 14].map((r, i) => (
        <circle key={r} cx="58" cy="58" r={r} fill={i % 2 ? c : a} opacity={i % 2 ? 1 : 0.9} />
      ))}
      <circle cx="58" cy="58" r="6" fill={b} />
      <rect x="10" y="12" width="26" height="4" rx="2" fill={b} />
    </>
  ),
  grid: (a, b, c, id) => (
    <>
      <radialGradient id={`${id}g`} cx="0.3" cy="0.7" r="0.8">
        <stop offset="0" stopColor={a} />
        <stop offset="0.5" stopColor={b} />
        <stop offset="1" stopColor={c} />
      </radialGradient>
      <rect width="100" height="100" fill={`url(#${id}g)`} />
      {Array.from({ length: 36 }, (_, i) => (
        <circle
          key={i}
          cx={10 + (i % 6) * 16}
          cy={10 + Math.floor(i / 6) * 16}
          r={1.2 + ((i * 7) % 5) * 0.35}
          fill="#fff"
          opacity="0.35"
        />
      ))}
    </>
  ),
  road: (a, b, c, id) => (
    <>
      <linearGradient id={`${id}s`} x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stopColor={c} />
        <stop offset="0.6" stopColor={a} />
      </linearGradient>
      <rect width="100" height="100" fill={`url(#${id}s)`} />
      <path d="M50 46 L92 100 L8 100 Z" fill={c} />
      {[56, 66, 80].map((y, i) => (
        <rect key={y} x={49 - i} y={y} width={2 + i * 2} height={4 + i * 3} fill={b} />
      ))}
      <circle cx="50" cy="40" r="7" fill={b} />
    </>
  ),
};

// `cover` a recipe from data/catalog.js; `size` px; `radius` px (or '50%'
// for an artist); `shade` darkens it under an equalizer or a play glyph.
export function Cover({ cover, size, radius = 8, shade = 0, style }) {
  const id = useId().replace(/:/g, '');
  const recipe = cover ?? { kind: 'grid', ink: ['#888', '#555', '#222'] };
  const [a, b, c] = recipe.ink;
  const draw = drawings[recipe.kind] ?? drawings.grid;
  return (
    <span
      aria-hidden="true"
      style={{
        position: 'relative',
        display: 'block',
        flex: 'none',
        width: size,
        height: size,
        borderRadius: radius,
        overflow: 'hidden',
        ...style,
      }}
    >
      <svg
        viewBox="0 0 100 100"
        width={size}
        height={size}
        preserveAspectRatio="xMidYMid slice"
        style={{ display: 'block' }}
      >
        {draw(a, b, c, id)}
      </svg>
      <span
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: radius,
          boxShadow: 'inset 0 0 0 1px rgba(255,255,255,0.08)',
        }}
      />
      {shade > 0 ? (
        <span style={{ position: 'absolute', inset: 0, background: '#000', opacity: shade * 0.45 }} />
      ) : null}
    </span>
  );
}

// The cover's own light, for the aura behind the player (CoverAura.qml).
export const glowOf = (cover) => cover?.ink?.[0] ?? 'transparent';
