// Generative pictures for the fictional trip: small SVG scenes (coast, harbour, dunes, pools, boats, cliff, pier, market, waves, ferry) drawn from a recipe, so no story ships a real photo; a video's scene moves with its play time.
import { useId } from 'react';

const sky = (id, a, b) => (
  <>
    <linearGradient id={`${id}k`} x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stopColor={a} />
      <stop offset="1" stopColor={b} />
    </linearGradient>
    <rect width="160" height="120" fill={`url(#${id}k)`} />
  </>
);

const swell = (y, amp, shift, fill, opacity = 1) => <path d={`M${-40 + shift} ${y} q 20 ${-amp} 40 0 t 40 0 t 40 0 t 40 0 t 40 0 t 40 0 V 120 H -40 Z`} fill={fill} opacity={opacity} />;

// Each scene fills 160 x 120; `a` light, `b` mid, `c` deep; `t` seconds.
const scenes = {
  coast: (a, b, c, id) => (
    <>
      {sky(id, a, b)}
      <circle cx="44" cy="52" r="14" fill={a} opacity="0.9" />
      <path d="M96 120 L104 38 L114 38 L122 120 Z" fill={a} />
      {[50, 66, 82].map((y) => <rect key={y} x="98" y={y} width="22" height="7" fill={c} opacity="0.85" />)}
      <rect x="100" y="30" width="18" height="10" rx="2" fill={c} />
      {swell(92, 4, 0, c)}
    </>
  ),
  harbour: (a, b, c, id) => (
    <>
      {sky(id, a, b)}
      {[18, 46, 74, 102, 130].map((x, i) => <rect key={x} x={x} y={58 - (i % 3) * 8} width="22" height={40 + (i % 3) * 8} fill={c} opacity={0.55 + (i % 2) * 0.3} />)}
      {swell(96, 3, 0, c)}
      <path d="M40 96 h46 l-8 10 h-30 Z" fill={a} />
      <path d="M62 96 V66 L80 92 Z" fill={a} opacity="0.85" />
    </>
  ),
  dunes: (a, b, c, id) => (
    <>
      {sky(id, a, a)}
      <circle cx="120" cy="34" r="12" fill="#fff6dc" opacity="0.9" />
      <path d="M0 78 Q 50 52 96 80 T 160 70 V120 H0 Z" fill={b} />
      <path d="M0 98 Q 60 72 112 98 T 160 92 V120 H0 Z" fill={c} />
    </>
  ),
  pools: (a, b, c, id) => (
    <>
      {sky(id, a, b)}
      {[[40, 70, 26, 12], [104, 86, 34, 14], [64, 104, 30, 9]].map(([x, y, rx, ry]) => <ellipse key={x} cx={x} cy={y} rx={rx} ry={ry} fill={c} opacity="0.8" />)}
      {[[30, 66], [112, 82], [70, 100]].map(([x, y]) => <circle key={x} cx={x} cy={y} r="3" fill={a} />)}
    </>
  ),
  boats: (a, b, c, id) => (
    <>
      {sky(id, a, a)}
      {swell(84, 3, 0, c, 0.9)}
      {[24, 74, 120].map((x, i) => (
        <g key={x}>
          <path d={`M${x} ${80 + i * 6} h30 l-6 9 h-18 Z`} fill={i === 1 ? b : c} />
          <rect x={x + 13} y={50 + i * 6} width="2" height="30" fill={c} />
        </g>
      ))}
    </>
  ),
  cliff: (a, b, c, id) => (
    <>
      {sky(id, a, a)}
      <path d="M0 40 Q 60 44 96 70 T 160 84 V120 H0 Z" fill={b} />
      <path d="M0 64 Q 40 70 70 96 T 160 110 V120 H0 Z" fill={c} />
      <path d="M20 120 C 50 96 80 92 150 78" stroke={a} strokeWidth="2.5" fill="none" strokeDasharray="5 4" />
    </>
  ),
  pier: (a, b, c, id) => (
    <>
      {sky(id, b, a)}
      <circle cx="80" cy="70" r="20" fill={a} />
      {swell(78, 2, 0, c)}
      <rect x="0" y="72" width="104" height="5" fill={c} />
      {[12, 34, 56, 78, 100].map((x) => <rect key={x} x={x} y="72" width="3" height="30" fill={c} />)}
    </>
  ),
  market: (a, b, c, id) => (
    <>
      {sky(id, a, a)}
      {[0, 54, 108].map((x, i) => (
        <g key={x}>
          <path d={`M${x + 4} 46 h44 l6 14 h-56 Z`} fill={i === 1 ? c : b} />
          <rect x={x + 8} y="60" width="40" height="40" fill={c} opacity="0.5" />
          {[0, 1, 2].map((j) => <circle key={j} cx={x + 16 + j * 12} cy="74" r="5" fill={a} />)}
        </g>
      ))}
      <rect x="0" y="100" width="160" height="20" fill={c} />
    </>
  ),
  waves: (a, b, c, id, t) => (
    <>
      {sky(id, a, a)}
      {swell(64, 6, -((t * 9) % 40), b, 0.7)}
      {swell(80, 8, -((t * 14) % 40), c, 0.85)}
      {swell(98, 6, -((t * 20) % 40), c)}
    </>
  ),
  ferry: (a, b, c, id, t) => (
    <>
      {sky(id, a, b)}
      <path d="M0 70 Q 40 58 80 66 T 160 60 V80 H0 Z" fill={c} opacity="0.6" />
      {swell(84, 2, -((t * 6) % 40), c)}
      <g transform={`translate(${20 + ((t * 3) % 120)} 0)`}>
        <path d="M0 80 h40 l-6 8 h-30 Z" fill={a} />
        <rect x="8" y="70" width="22" height="10" fill={a} />
        <rect x="16" y="62" width="6" height="8" fill={b} />
      </g>
    </>
  ),
};

// `photo` {scene, ink: [a, b, c]}; `width`, `height` the box (the scene
// fills it, cropped like object-fit cover); `t` a video's time; `radius`.
export function Photo({ photo, width, height, t = 0, radius = 0, style }) {
  const id = useId().replace(/:/g, '');
  const [a, b, c] = photo?.ink ?? ['#d0d0d0', '#909090', '#404040'];
  const draw = scenes[photo?.scene] ?? scenes.coast;
  return (
    <span aria-hidden="true" style={{ position: 'relative', display: 'block', flex: 'none', width, height, borderRadius: radius, overflow: 'hidden', ...style }}>
      <svg viewBox="0 0 160 120" width="100%" height="100%" preserveAspectRatio="xMidYMid slice" style={{ display: 'block' }}>
        {draw(a, b, c, id, t)}
      </svg>
    </span>
  );
}
