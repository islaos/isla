// The small shell/ui pieces the pill's rows use: Glyph, Artwork, Waveform and the notification's LifeRing, in story time.
import { useIslaTheme } from '../../theme/IslaTheme.jsx';

// Glyphs.qml:23-28, 93, 150, 269 and NowPlayingCard.qml:46, 90.
export const glyphs = {
  play: 0xf040a,
  pause: 0xf03e4,
  next: 0xf04ad,
  previous: 0xf04ae,
  music: 0xf0387,
  bell: 0xf009a,
  chevronUp: 0xf0143,
  nowPlaying: 0xf075a,
  shuffle: 0xf049d,
  repeat: 0xf0456,
  heart: 0xf02d5,
};

// A Nerd Font glyph, centred in a box of its size (ui/Glyph).
export function Glyph({ code, size = 16, color = 'var(--isla-ink)', style }) {
  const { fonts } = useIslaTheme();
  return (
    <span
      aria-hidden="true"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        width: size,
        height: size,
        fontFamily: `"${fonts.iconFont}", "${fonts.mono}", monospace`,
        fontSize: size,
        lineHeight: 1,
        color,
        flex: 'none',
        ...style,
      }}
    >
      {String.fromCodePoint(code)}
    </span>
  );
}

// ui/Artwork.qml with no image loaded: a rounded square on `fill`
// (radius round(size * 0.24) unless given) and its fallback glyph at
// round(size * 0.46) in inkDim.
export function Artwork({ size, radius, fallback = glyphs.music, style }) {
  return (
    <div
      style={{
        width: size,
        height: size,
        borderRadius: radius ?? Math.round(size * 0.24),
        background: 'var(--isla-fill)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        flex: 'none',
        ...style,
      }}
    >
      <Glyph code={fallback} size={Math.round(size * 0.46)} color="var(--isla-inkDim)" />
    </div>
  );
}

// ui/Waveform.qml:12-49: 4 bars 3 px wide, 2 apart, 14 tall, each bar's
// height two sines of story time; vertically centred, in the accent.
export function Waveform({ time, bars = 4, barWidth = 3, gap = 2, height = 14 }) {
  const heightAt = (i) =>
    height *
    (0.3 +
      0.35 * (1 + Math.sin(time * (5.1 + i * 1.3) + i * 1.7)) * (0.55 + 0.45 * Math.sin(time * (2.3 + i * 0.7) + i)));
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap, height, flex: 'none' }} data-probe="waveform">
      {Array.from({ length: bars }, (_, i) => (
        <div
          key={i}
          style={{ width: barWidth, height: heightAt(i), borderRadius: barWidth / 2, background: 'var(--isla-accent)' }}
        />
      ))}
    </div>
  );
}

// glances/notification/LifeRing.qml: a faint full track (fillHover) under
// an arc from 12 o'clock, clockwise, `value` of the way round, round caps.
export function LifeRing({ size = 18, stroke = 2.5, value = 1, color = 'var(--isla-accent)' }) {
  const r = (size - stroke) / 2;
  const c = size / 2;
  const v = Math.max(0, Math.min(1, value));
  const a = -Math.PI / 2 + v * 2 * Math.PI;
  const end = { x: c + r * Math.cos(a), y: c + r * Math.sin(a) };
  const arc = v >= 0.999 ? null : `M${c},${c - r} A${r},${r} 0 ${v > 0.5 ? 1 : 0} 1 ${end.x},${end.y}`;
  return (
    <svg width={size} height={size} aria-hidden="true" style={{ flex: 'none', display: 'block' }}>
      <circle cx={c} cy={c} r={r} fill="none" style={{ stroke: 'var(--isla-fillHover)' }} strokeWidth={stroke} />
      {v > 0.005 &&
        (arc ? (
          <path d={arc} fill="none" style={{ stroke: color }} strokeWidth={stroke} strokeLinecap="round" />
        ) : (
          <circle cx={c} cy={c} r={r} fill="none" style={{ stroke: color }} strokeWidth={stroke} />
        ))}
    </svg>
  );
}
