// What a message can carry besides text, drawn from theme tokens only: a quoted reply, a picture (an abstract scene, never a real photo), a file, a voice note and a link preview.
import { Glyph } from '../../../pill/content/bits.jsx';
import { chatGlyphs as g } from '../glyphs.js';

// The quote over a reply: a 3 px accent bar, the sender in the accent and
// one line of the original, on a fill (proposed, one look for all four).
export function ReplyQuote({ who, text, onPress, compact = false }) {
  return (
    <div
      onClick={onPress}
      style={{
        display: 'flex',
        gap: 8,
        padding: compact ? '4px 10px 4px 8px' : '6px 10px 6px 8px',
        borderRadius: 12,
        background: 'var(--isla-chip)',
        cursor: onPress ? 'pointer' : 'default',
        minWidth: 0,
        position: 'relative',
        overflow: 'hidden',
      }}
    >
      <span aria-hidden="true" style={{ width: 3, borderRadius: 2, background: 'var(--isla-accent)', flex: 'none' }} />
      <span style={{ minWidth: 0, display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)' }}>
        <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--isla-accent)' }}>{who}</span>
        <span
          style={{
            fontSize: 12.5,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {text}
        </span>
      </span>
    </div>
  );
}

// Five token scenes, so pictures look like pictures in both themes.
const scenes = [
  ['var(--isla-accentTint2)', 'var(--isla-accent)', 'var(--isla-successTint)'],
  ['var(--isla-warningTint)', 'var(--isla-warning)', 'var(--isla-attentionTint)'],
  ['var(--isla-successTint)', 'var(--isla-success)', 'var(--isla-accentTint)'],
  ['var(--isla-attentionTint)', 'var(--isla-attention)', 'var(--isla-warningTint)'],
  ['var(--isla-dangerTint)', 'var(--isla-danger)', 'var(--isla-accentTint)'],
];

export function Picture({ tone = 0, width = 260, height = 180, label = 'Photo', radius = 14 }) {
  const [sky, sun, hill] = scenes[tone % scenes.length];
  return (
    <svg
      role="img"
      aria-label={label}
      width={width}
      height={height}
      viewBox="0 0 260 180"
      preserveAspectRatio="xMidYMid slice"
      style={{ display: 'block', borderRadius: radius, background: sky }}
    >
      <circle cx="190" cy="58" r="24" fill={sun} opacity="0.85" />
      <path d="M0 150 C 50 100, 90 112, 130 130 S 210 96, 260 120 L 260 180 L 0 180 Z" fill={hill} />
      <path d="M0 165 C 60 140, 120 150, 170 160 S 230 150, 260 156 L 260 180 L 0 180 Z" fill={sun} opacity="0.35" />
    </svg>
  );
}

export function FileTile({ name, size, kind = 'pdf', onPress }) {
  return (
    <div
      onClick={onPress}
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: 8,
        borderRadius: 14,
        background: 'var(--isla-chip)',
        minWidth: 220,
        cursor: onPress ? 'pointer' : 'default',
      }}
    >
      <span
        aria-hidden="true"
        style={{
          width: 40,
          height: 40,
          borderRadius: 10,
          background: kind === 'pdf' ? 'var(--isla-dangerTint)' : 'var(--isla-accentTint)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        <Glyph
          code={kind === 'pdf' ? g.filePdf : g.file}
          size={22}
          color={kind === 'pdf' ? 'var(--isla-danger)' : 'var(--isla-accent)'}
        />
      </span>
      <span style={{ display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)', minWidth: 0, flex: 1 }}>
        <span
          style={{
            fontSize: 13.5,
            fontWeight: 600,
            color: 'var(--isla-ink)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {name}
        </span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{size}</span>
      </span>
      <Glyph code={g.download} size={18} color="var(--isla-inkDim)" />
    </div>
  );
}

// A voice note: play, 28 bars from a fixed pattern, the duration.
export function VoiceNote({ duration = '0:24', played = 0.35 }) {
  const bars = [4, 9, 14, 8, 18, 12, 6, 16, 20, 11, 7, 15, 19, 10, 5, 13, 17, 9, 6, 12, 16, 8, 4, 10, 14, 7, 5, 9];
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 10, minWidth: 230 }}>
      <span
        aria-label="Play voice note"
        role="img"
        style={{
          width: 34,
          height: 34,
          borderRadius: 17,
          background: 'var(--isla-accent)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          flex: 'none',
        }}
      >
        <Glyph code={g.play} size={18} color="var(--isla-inkOnAccent)" />
      </span>
      <span aria-hidden="true" style={{ display: 'flex', alignItems: 'center', gap: 2, height: 24, flex: 1 }}>
        {bars.map((h, i) => (
          <span
            key={i}
            style={{
              width: 3,
              height: h,
              borderRadius: 2,
              background: i / bars.length < played ? 'var(--isla-accent)' : 'var(--isla-inkFaint)',
            }}
          />
        ))}
      </span>
      <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', fontVariantNumeric: 'tabular-nums' }}>{duration}</span>
    </div>
  );
}

export function LinkCard({ title, site, text }) {
  return (
    <div
      style={{
        display: 'grid',
        gap: 2,
        padding: '8px 10px',
        borderRadius: 12,
        background: 'var(--isla-chip)',
        borderLeft: '3px solid var(--isla-accent)',
        maxWidth: 360,
      }}
    >
      <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{site}</span>
      <span style={{ fontSize: 13.5, fontWeight: 700, color: 'var(--isla-ink)' }}>{title}</span>
      {text ? <span style={{ fontSize: 12.5, color: 'var(--isla-inkDim)', lineHeight: 1.4 }}>{text}</span> : null}
    </div>
  );
}

// The attachment of `media` ({kind: image | file | voice | link, ...}).
export function Media({ media }) {
  if (!media) return null;
  if (media.kind === 'image')
    return <Picture tone={media.tone} width={media.w ?? 260} height={media.h ?? 180} label={media.label} />;
  if (media.kind === 'file') return <FileTile name={media.name} size={media.size} kind={media.type} />;
  if (media.kind === 'voice') return <VoiceNote duration={media.duration} played={media.played} />;
  if (media.kind === 'link') return <LinkCard title={media.title} site={media.site} text={media.text} />;
  return null;
}
