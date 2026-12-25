// One list row (launcher result, settings line, notification, menu item): a leading glyph or picture, a title over its detail, a trailing slot, selection and press.
import { Glyph } from '../../pill/content/bits.jsx';
import { FocusRing, StateFills, bare } from '../core/Layers.jsx';
import { mergeHandlers, usePressable } from '../core/use-press.js';
import { useTween } from '../core/use-track.js';

// Densities. list: AppRow.qml (52 high, 28 px leading at x 10, text at
// 48, title 14 bold over 12 dim, 4 apart); setting: SettingRow.qml (at
// least 48, title 13 bold over 12 dim in 16 px lines); compact: a 40 px
// row for dense lists (proposed); radius 14 (the launcher list's
// selected fill, proposed as a token-sized round number).
export const rowDensities = {
  list: { minHeight: 52, lead: 28, leadX: 10, textX: 48, title: 14, detail: 12, radius: 14, padRight: 12 },
  setting: { minHeight: 48, lead: 0, leadX: 10, textX: 10, title: 13, detail: 12, radius: 14, padRight: 6 },
  compact: { minHeight: 40, lead: 20, leadX: 10, textX: 40, title: 13, detail: 12, radius: 12, padRight: 10 },
};

function Lead({ glyph, leading, d, danger }) {
  if (leading)
    return (
      <span style={{ position: 'absolute', left: d.leadX, top: '50%', transform: 'translateY(-50%)', display: 'flex' }}>
        {leading}
      </span>
    );
  if (!glyph || !d.lead) return null;
  return (
    <span
      style={{
        position: 'absolute',
        left: d.leadX,
        top: '50%',
        width: d.lead,
        height: d.lead,
        marginTop: -d.lead / 2,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <Glyph
        code={glyph}
        size={Math.round(d.lead * 0.64)}
        color={danger ? 'var(--isla-danger)' : 'var(--isla-inkDim)'}
      />
    </span>
  );
}

function Texts({ title, detail, d, danger }) {
  return (
    <span
      style={{
        display: 'flex',
        flexDirection: 'column',
        gap: d === rowDensities.setting ? 2 : 4,
        minWidth: 0,
        flex: 1,
        position: 'relative',
      }}
    >
      <span
        style={{
          fontSize: d.title,
          fontWeight: 700,
          color: danger ? 'var(--isla-danger)' : 'var(--isla-ink)',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
          whiteSpace: 'nowrap',
        }}
      >
        {title}
      </span>
      {detail ? (
        <span
          style={{
            fontSize: d.detail,
            lineHeight: '16px',
            color: 'var(--isla-inkDim)',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
            whiteSpace: d === rowDensities.setting ? 'normal' : 'nowrap',
          }}
        >
          {detail}
        </span>
      ) : null}
    </span>
  );
}

// `title`, `detail`, a leading `glyph` or `leading` node, a `trailing`
// node, `hint` (what Enter does, shown only on the selected row as
// AppRow.qml:96 fades it in 140 ms), `selected` (the `selected` fill),
// `marked` (the 4 px accent dot of an app with a window), `danger`,
// `disabled`, `density`, `onPress`. Without `onPress` it is static.
export function Row({
  title,
  detail,
  glyph,
  leading,
  trailing,
  hint,
  selected = false,
  marked = false,
  danger = false,
  disabled = false,
  density = 'list',
  forced,
  onPress,
  style,
  ...rest
}) {
  const d = rowDensities[density];
  const { handlers, look } = usePressable({ disabled: disabled || !onPress, forced }, 'row');
  const sel = useTween(selected);
  const Tag = onPress ? 'button' : 'div';
  return (
    <Tag
      type={onPress ? 'button' : undefined}
      disabled={onPress ? disabled : undefined}
      aria-current={selected || undefined}
      onClick={onPress}
      {...mergeHandlers(handlers, rest)}
      style={{
        ...bare,
        cursor: onPress && !disabled ? 'pointer' : 'default',
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        width: '100%',
        minHeight: d.minHeight,
        padding: `6px ${d.padRight}px 6px ${d.textX}px`,
        boxSizing: 'border-box',
        borderRadius: d.radius,
        textAlign: 'left',
        opacity: disabled ? 0.45 : 1,
        transform: `scale(${look.scale})`,
        ...style,
      }}
    >
      {sel > 0.001 ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            inset: 0,
            borderRadius: d.radius,
            background: 'var(--isla-selected)',
            opacity: sel,
          }}
        />
      ) : null}
      <StateFills hover={selected ? 0 : look.hover} press={look.press} radius={d.radius} />
      {marked ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: 2,
            top: '50%',
            width: 4,
            height: 4,
            marginTop: -2,
            borderRadius: 2,
            background: 'var(--isla-accent)',
          }}
        />
      ) : null}
      <Lead glyph={glyph} leading={leading} d={d} danger={danger} />
      <Texts title={title} detail={detail} d={d} danger={danger} />
      {hint ? (
        <span
          style={{
            position: 'relative',
            display: 'flex',
            alignItems: 'center',
            gap: 8,
            opacity: sel,
            fontSize: 12,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
          }}
        >
          {hint}
          <Glyph code={0xf0311} size={16} color="var(--isla-inkDim)" />
        </span>
      ) : null}
      {trailing ? (
        <span style={{ position: 'relative', display: 'flex', alignItems: 'center', gap: 8, flex: 'none' }}>
          {trailing}
        </span>
      ) : null}
      <FocusRing level={look.focus} radius={d.radius} offset={0} />
    </Tag>
  );
}
