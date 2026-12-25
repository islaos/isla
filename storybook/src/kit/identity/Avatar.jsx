// A person's or a channel's face: initials on a tint picked from the name, or a glyph, with an optional presence dot ringed in the surface under it.
import { Glyph } from '../../pill/content/bits.jsx';

// Tints and their inks, all theme tokens, so both themes keep contrast.
// The name picks one by a stable hash (proposed; NotificationRow.qml shows
// a picture or a bell on `fill`).
export const avatarTones = [
  { bg: 'var(--isla-accentTint)', ink: 'var(--isla-accent)' },
  { bg: 'var(--isla-successTint)', ink: 'var(--isla-success)' },
  { bg: 'var(--isla-warningTint)', ink: 'var(--isla-warning)' },
  { bg: 'var(--isla-attentionTint)', ink: 'var(--isla-attention)' },
  { bg: 'var(--isla-dangerTint)', ink: 'var(--isla-danger)' },
];

export const presenceColors = {
  online: 'var(--isla-success)',
  away: 'var(--isla-warning)',
  busy: 'var(--isla-danger)',
  offline: 'var(--isla-inkFaint)',
};

function hash(text) {
  let h = 0;
  for (const ch of text) h = (h * 31 + ch.codePointAt(0)) >>> 0;
  return h;
}

export function initialsOf(name) {
  const words = name.trim().split(/\s+/).filter(Boolean);
  const first = words[0]?.[0] ?? '';
  const last = words.length > 1 ? words[words.length - 1][0] : '';
  return (first + last).toUpperCase();
}

// `name` (required, also the accessible name), `size` (36), `shape`
// ('circle' or 'square', radius size * 0.28 like an app tile), `glyph`
// (instead of initials), `presence` (online, away, busy, offline), `ring`
// (the surface colour behind it, for the dot's cutout).
export function Avatar({ name, size = 36, shape = 'circle', glyph, presence, ring = 'var(--isla-sheet)', style }) {
  const tone = avatarTones[hash(name) % avatarTones.length];
  const radius = shape === 'circle' ? '50%' : Math.round(size * 0.28);
  const dot = Math.max(8, Math.round(size * 0.28));
  return (
    <span
      role="img"
      aria-label={presence ? `${name}, ${presence}` : name}
      style={{ position: 'relative', display: 'inline-flex', width: size, height: size, flex: 'none', ...style }}
    >
      <span
        aria-hidden="true"
        style={{
          width: '100%',
          height: '100%',
          borderRadius: radius,
          background: tone.bg,
          color: tone.ink,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontSize: Math.round(size * 0.38),
          fontWeight: 700,
          letterSpacing: 0.2,
        }}
      >
        {glyph ? <Glyph code={glyph} size={Math.round(size * 0.5)} color={tone.ink} /> : initialsOf(name)}
      </span>
      {presence ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            right: -1,
            bottom: -1,
            width: dot,
            height: dot,
            borderRadius: '50%',
            background: presenceColors[presence],
            boxShadow: `0 0 0 2px ${ring}`,
          }}
        />
      ) : null}
    </span>
  );
}
