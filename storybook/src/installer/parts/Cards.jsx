// A banner for a note, a warning or a danger.
import { glyphs } from '../../kit';
import { Glyph } from '../../pill/content/bits.jsx';

const tones = {
  note: { edge: 'var(--isla-accent)', tint: 'var(--isla-accentTint)', glyph: glyphs.information },
  warning: { edge: 'var(--isla-warning)', tint: 'var(--isla-warningTint)', glyph: glyphs.alert },
  danger: { edge: 'var(--isla-danger)', tint: 'var(--isla-dangerTint)', glyph: glyphs.alert },
};

// `tone` note, warning or danger; `title` is the bold first line, `children` the rest.
export function Banner({ tone = 'note', title, children, action, style }) {
  const t = tones[tone];
  return (
    <div
      role={tone === 'note' ? 'note' : 'alert'}
      style={{
        display: 'flex',
        gap: 12,
        alignItems: 'flex-start',
        padding: '12px 16px',
        borderRadius: 16,
        background: t.tint,
        ...style,
      }}
    >
      <Glyph code={t.glyph} size={18} color={t.edge} style={{ marginTop: 1 }} />
      <div style={{ flex: 1, minWidth: 0, fontSize: 13, lineHeight: '18px', textWrap: 'pretty' }}>
        {title ? <strong style={{ display: 'block', fontSize: 13 }}>{title}</strong> : null}
        <span style={{ color: 'var(--isla-inkDim)' }}>{children}</span>
      </div>
      {action}
    </div>
  );
}
