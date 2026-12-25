// Port of shell/ui/IslaShape.qml: the island body hanging from the top edge, square on top, rounded below, with a concave shoulder on each side.

// The body's color, `rest` moved toward `sheet` by openness (IslaShape.qml:25,
// Theme.mix is a straight per-channel blend).
export function bodyColor(openness) {
  const o = Math.max(0, Math.min(1, openness));
  if (o <= 0) return 'var(--isla-rest)';
  if (o >= 1) return 'var(--isla-sheet)';
  return `color-mix(in srgb, var(--isla-rest), var(--isla-sheet) ${(o * 100).toFixed(2)}%)`;
}

// max(0, min(radius, h / 2, w / 2)), IslaShape.qml:27.
export function clampedRadius(radius, bodyWidth, bodyHeight) {
  return Math.max(0, Math.min(radius, bodyHeight / 2, bodyWidth / 2));
}

// The body: square top corners, the clamped radius on the bottom two.
function bodyPath(x, w, h, r) {
  return [
    `M${x},0`,
    `H${x + w}`,
    `V${h - r}`,
    `A${r},${r} 0 0 1 ${x + w - r},${h}`,
    `H${x + r}`,
    `A${r},${r} 0 0 1 ${x},${h - r}`,
    'Z',
  ].join(' ');
}

// One shoulder at `x`: (0,0) to (size + overlap, 0), down to size, back to
// (size, size), then a quarter circle centred on (0, size) back to the
// origin, counterclockwise (IslaShape.qml:65-101).
function shoulderPath(size, overlap) {
  return `M0,0 H${size + overlap} V${size} H${size} A${size},${size} 0 0 0 0,0 Z`;
}

export function IslaShape({
  bodyWidth = 200,
  bodyHeight = 32,
  radius = 16,
  shoulder = 9,
  leftShoulder,
  rightShoulder,
  openness = 0,
  overlap = 1,
}) {
  const left = leftShoulder ?? shoulder;
  const right = rightShoulder ?? shoulder;
  const width = bodyWidth + 2 * shoulder;
  const r = clampedRadius(radius, bodyWidth, bodyHeight);
  const fill = bodyColor(openness);
  return (
    <svg
      width={width}
      height={bodyHeight}
      viewBox={`0 0 ${width} ${bodyHeight}`}
      style={{ display: 'block', overflow: 'visible' }}
      aria-hidden="true"
      data-probe="isla-shape"
    >
      <path d={bodyPath(shoulder, bodyWidth, bodyHeight, r)} style={{ fill }} />
      <path transform={`translate(${shoulder - left} 0)`} d={shoulderPath(left, overlap)} style={{ fill }} />
      {/* The right one is the left one mirrored: x = width - shoulder + size, xScale -1. */}
      <path
        transform={`translate(${width - shoulder + right} 0) scale(-1 1)`}
        d={shoulderPath(right, overlap)}
        style={{ fill }}
      />
    </svg>
  );
}
