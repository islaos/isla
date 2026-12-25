// A level row: the glyph as a mute button, the kit slider, and either the value or a dim link to the page behind it.
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { Slider } from '../../kit/controls/Slider.jsx';
import { usePressable } from '../../kit/core/use-press.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { g } from './glyphs-extra.js';

// SliderRow.qml: min height 48, padding 4 12, gap 12; the 24 px glyph
// button; the value 48 wide, 12 dim, tabular, right aligned; or a link
// 136 wide ending in a chevron. Proposed: the button gets a 32 px round
// hover fill (today only its colour moves, which reads as no target).
export const sliderRowSpec = { minHeight: 48, padX: 12, gap: 12, button: 32, value: 48, link: 136 };

function MuteButton({ glyph, label, onPress, tint }) {
  const { handlers, look } = usePressable({ disabled: !onPress }, 'circle');
  const Tag = onPress ? 'button' : 'span';
  return (
    <Tag
      type={onPress ? 'button' : undefined}
      aria-label={onPress ? label : undefined}
      aria-hidden={onPress ? undefined : true}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        width: sliderRowSpec.button,
        height: sliderRowSpec.button,
        borderRadius: 16,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        flex: 'none',
        transform: `scale(${look.scale})`,
        cursor: onPress ? 'pointer' : 'default',
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={16} />
      <Glyph
        code={glyph}
        size={18}
        color={tint ? `var(--isla-${tint})` : 'var(--isla-ink)'}
        style={{ position: 'relative' }}
      />
      <FocusRing level={look.focus} radius={16} />
    </Tag>
  );
}

function Link({ text, onPress }) {
  const { handlers, look } = usePressable({}, 'capsule');
  return (
    <button
      type="button"
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        width: sliderRowSpec.link,
        height: 32,
        borderRadius: 16,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'flex-end',
        gap: 4,
        padding: '0 6px 0 10px',
        boxSizing: 'border-box',
        flex: 'none',
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={16} />
      <span
        style={{
          position: 'relative',
          fontSize: 12,
          color: 'var(--isla-inkDim)',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
        }}
      >
        {text}
      </span>
      <Glyph
        code={g.chevronRight}
        size={14}
        color="var(--isla-inkFaint)"
        style={{ position: 'relative', flex: 'none' }}
      />
      <FocusRing level={look.focus} radius={16} />
    </button>
  );
}

// `glyph`, `label` (the slider's name), `value`, `onChange`, `onMute`
// (with `muteLabel`), `link` ({text, onPress}) instead of the value,
// `width` of the row, `disabled` (an unread level fades the slider only).
export function SliderRow({
  glyph,
  tint,
  label,
  value,
  onChange,
  onMute,
  muteLabel,
  link,
  width = 380,
  disabled = false,
}) {
  const s = sliderRowSpec;
  const tail = link ? s.link : s.value;
  const sliderWidth = width - 2 * s.padX - s.button - tail - 2 * s.gap;
  return (
    <div
      style={{
        minHeight: s.minHeight,
        display: 'flex',
        alignItems: 'center',
        gap: s.gap,
        padding: `4px ${s.padX - 4}px 4px ${s.padX - 4}px`,
        boxSizing: 'border-box',
      }}
    >
      <MuteButton glyph={glyph} tint={tint} label={muteLabel} onPress={onMute} />
      <Slider value={value} onChange={onChange} label={label} width={sliderWidth + 8} disabled={disabled} />
      {link ? (
        <Link text={link.text} onPress={link.onPress} />
      ) : (
        <span
          style={{
            width: s.value,
            textAlign: 'right',
            fontSize: 12,
            color: 'var(--isla-inkDim)',
            fontVariantNumeric: 'tabular-nums',
            flex: 'none',
          }}
        >
          {Math.round(value * 100)}%
        </span>
      )}
    </div>
  );
}
