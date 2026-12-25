// The desktop wallpaper behind both screens, drawn from the theme's own tokens (the real one is the user's picture, dimmed by the lock's Backdrop.qml).

const blob = (x, y, size, tone) =>
  `radial-gradient(circle at ${x}% ${y}%, color-mix(in srgb, ${tone} 46%, transparent), transparent ${size}%)`;

// A fine grain over the blobs: large soft gradients band in 8 bits without it.
const grain = `url("data:image/svg+xml,${encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="160" height="160"><filter id="n"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" stitchTiles="stitch"/></filter><rect width="100%" height="100%" filter="url(#n)"/></svg>')}")`;

// `dim` (0..1): how far the scrim is down; the lock fades it out as the
// desktop returns.
export function Wallpaper({ dim = 1 }) {
  return (
    <div
      aria-hidden="true"
      style={{
        position: 'absolute',
        inset: 0,
        background: [
          blob(18, 24, 38, 'var(--isla-accent)'),
          blob(84, 76, 42, 'var(--isla-attention)'),
          blob(70, 14, 30, 'var(--isla-success)'),
          'linear-gradient(160deg, var(--isla-raisedHigh), var(--isla-sheet))',
        ].join(', '),
      }}
    >
      <div
        style={{ position: 'absolute', inset: 0, backgroundImage: grain, opacity: 0.1, mixBlendMode: 'soft-light' }}
      />
      <div style={{ position: 'absolute', inset: 0, background: 'var(--isla-shadow)', opacity: 0.4 * dim }} />
    </div>
  );
}
