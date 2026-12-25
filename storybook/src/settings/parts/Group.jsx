// The one group every settings and Control center page stacks: a raised card (radius 22, padding 8) with its caption, and the settings line that puts a control beside its words.
import { Glyph } from '../../pill/content/bits.jsx';

// Group.qml: radius 22, padding 8, `raised`, a 1 px ring inside the edge
// for attention ("In use"). Caption.qml: 12 bold inkDim, 12 in, 8 above
// (16 when not first), 8 below. SettingRow.qml: at least 48 tall.
export const groupSpec = {
  radius: 22,
  pad: 8,
  caption: { size: 12, x: 12, top: 8, below: 8 },
  line: { minHeight: 48, padX: 12, glyphSlot: 24, textX: 48, gap: 12, indent: 24 },
};

// `label` the caption, `trailing` beside it, `ring` a token for the 1 px
// ring, `look` the reveal style its page gives it.
export function Group({ label, trailing, ring, look, children, style, ...rest }) {
  return (
    <section
      aria-label={typeof label === 'string' ? label : undefined}
      {...rest}
      style={{
        background: 'var(--isla-raised)',
        borderRadius: groupSpec.radius,
        padding: groupSpec.pad,
        boxShadow: ring ? `inset 0 0 0 1px var(--isla-${ring})` : undefined,
        display: 'grid',
        transformOrigin: 'top center',
        ...look,
        ...style,
      }}
    >
      {label ? <Caption trailing={trailing}>{label}</Caption> : null}
      {children}
    </section>
  );
}

export function Caption({ children, trailing, first = true }) {
  const c = groupSpec.caption;
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        minHeight: 16,
        padding: `${first ? c.top : 16}px ${c.x}px ${c.below}px`,
      }}
    >
      <h3 style={{ margin: 0, flex: 1, fontSize: c.size, fontWeight: 700, color: 'var(--isla-inkDim)' }}>{children}</h3>
      {trailing}
    </div>
  );
}

function LineGlyph({ glyph, tint }) {
  if (!glyph) return null;
  return (
    <span
      aria-hidden="true"
      style={{ width: groupSpec.line.glyphSlot, display: 'flex', justifyContent: 'center', flex: 'none' }}
    >
      <Glyph code={glyph} size={20} color={tint ? `var(--isla-${tint})` : 'var(--isla-ink)'} />
    </span>
  );
}

// One settings line: `glyph` (tinted by `tint`), `title` over `detail`
// (tinted by `detailTint`), the `control` at the right, or under the
// words at full width when `stacked`. `indent` is a sub-option, `off`
// fades it (its control should be disabled too). Static: only the
// control takes the pointer.
export function SettingLine({
  glyph,
  tint,
  title,
  detail,
  detailTint,
  control,
  stacked = false,
  indent = false,
  off = false,
  id,
}) {
  const l = groupSpec.line;
  const words = (
    <span style={{ display: 'grid', gap: 2, minWidth: 0, flex: 1 }}>
      <span id={id} style={{ fontSize: glyph ? 14 : 13, fontWeight: 700, color: 'var(--isla-ink)' }}>
        {title}
      </span>
      {detail ? (
        <span
          style={{
            fontSize: 12,
            lineHeight: '16px',
            color: detailTint ? `var(--isla-${detailTint})` : 'var(--isla-inkDim)',
          }}
        >
          {detail}
        </span>
      ) : null}
    </span>
  );
  return (
    <div
      style={{
        minHeight: l.minHeight,
        padding: `6px ${l.padX}px 6px ${l.padX + (indent ? l.indent : 0)}px`,
        display: 'grid',
        gap: 8,
        alignContent: 'center',
        opacity: off ? 0.45 : 1,
        boxSizing: 'border-box',
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: l.gap }}>
        <LineGlyph glyph={glyph} tint={tint} />
        {words}
        {stacked ? null : (
          <span style={{ flex: 'none', display: 'flex', alignItems: 'center', gap: 8 }}>{control}</span>
        )}
      </div>
      {stacked && control ? <div style={{ paddingLeft: glyph ? l.textX - l.padX : 0 }}>{control}</div> : null}
    </div>
  );
}

// A 12 px dim line inside a group: a hint, a note on what a choice means.
export function GroupNote({ children, glyph, tint = 'inkDim' }) {
  return (
    <p
      style={{
        margin: 0,
        padding: '4px 12px 10px',
        fontSize: 12,
        lineHeight: '18px',
        color: `var(--isla-${tint})`,
        display: 'flex',
        gap: 8,
        alignItems: 'flex-start',
      }}
    >
      {glyph ? <Glyph code={glyph} size={14} color={`var(--isla-${tint})`} style={{ marginTop: 2 }} /> : null}
      <span>{children}</span>
    </p>
  );
}

// SegmentedControl options from [value, label] pairs or plain strings.
export const choices = (list) =>
  list.map((c) => (Array.isArray(c) ? { value: c[0], label: c[1], glyph: c[2] } : { value: c, label: c }));
