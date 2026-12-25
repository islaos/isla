// A segmented control (shell/settings/Segmented.qml): labelled values on a fill track, the chosen one raised on the overlay, its thumb sliding on a spring.
import { useMemo, useState } from 'react';
import { Glyph } from '../../pill/content/bits.jsx';
import { textWidth } from '../../pill/content/measure.js';
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { FocusRing } from '../core/Layers.jsx';
import { motion, useSpring, useTween } from '../core/use-track.js';

// Segmented.qml: track `fill`, padding 4, radius 18, 36 high; items 28
// high, radius 14, 12 px, padding 0 12, a 16 px glyph 8 before the label;
// each sized for its bold label so choosing never moves the others.
// Proposed: the overlay thumb slides between items on the slide spring
// (today it jumps).
export const segmentedSpec = {
  height: 36,
  pad: 4,
  item: 28,
  radius: 18,
  itemRadius: 14,
  font: 12,
  padX: 12,
  glyph: 16,
  gap: 8,
};

function useWidths(options, family) {
  return useMemo(() => {
    const s = segmentedSpec;
    return options.map(
      (o) =>
        Math.ceil(textWidth(o.label, { size: s.font, weight: 700, family })) +
        2 * s.padX +
        (o.glyph ? s.glyph + s.gap : 0),
    );
  }, [options, family]);
}

function Option({ option, on, width, onPick, hot, setHot }) {
  const s = segmentedSpec;
  const hover = useTween(hot && !on);
  return (
    <button
      type="button"
      role="tab"
      aria-selected={on}
      tabIndex={on ? 0 : -1}
      onClick={() => onPick(option.value)}
      onPointerEnter={() => setHot(option.value)}
      onPointerLeave={() => setHot(null)}
      style={{
        all: 'unset',
        position: 'relative',
        boxSizing: 'border-box',
        width,
        height: s.item,
        borderRadius: s.itemRadius,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: s.gap,
        cursor: 'pointer',
      }}
    >
      {hover > 0.001 ? (
        <span
          aria-hidden="true"
          style={{
            position: 'absolute',
            inset: 0,
            borderRadius: s.itemRadius,
            background: 'var(--isla-fillHover)',
            opacity: hover,
          }}
        />
      ) : null}
      {option.glyph ? (
        <Glyph
          code={option.glyph}
          size={s.glyph}
          color={on ? 'var(--isla-accent)' : 'var(--isla-inkDim)'}
          style={{ position: 'relative' }}
        />
      ) : null}
      <span
        style={{
          position: 'relative',
          fontSize: s.font,
          fontWeight: on ? 700 : 400,
          color: on ? 'var(--isla-ink)' : 'var(--isla-inkDim)',
        }}
      >
        {option.label}
      </span>
    </button>
  );
}

// `options` [{value, label, glyph?}], `value`, `onChange(next)`, `label`,
// `disabled`, `forced` ({focus}). Left and Right move the choice.
export function SegmentedControl({ options, value, onChange, label, disabled = false, forced = {}, style }) {
  const { fonts, variant } = useIslaTheme();
  const s = segmentedSpec;
  const widths = useWidths(options, fonts.font);
  const at = Math.max(
    0,
    options.findIndex((o) => o.value === value),
  );
  const [hot, setHot] = useState(null);
  const [keyFocus, setKeyFocus] = useState(false);
  const x = useSpring(
    widths.slice(0, at).reduce((a, b) => a + b, 0),
    motion.slide,
  );
  const w = useSpring(widths[at], motion.slide);
  const focus = useTween(forced.focus ?? keyFocus, motion.focusMs);
  const move = (dir) => {
    const next = Math.max(0, Math.min(options.length - 1, at + dir));
    if (next !== at) onChange?.(options[next].value);
  };
  return (
    <div
      role="tablist"
      aria-label={label}
      aria-disabled={disabled || undefined}
      onKeyDown={(e) => {
        if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
          e.preventDefault();
          move(e.key === 'ArrowLeft' ? -1 : 1);
        }
      }}
      onFocus={(e) => setKeyFocus(e.target.matches(':focus-visible'))}
      onBlur={() => setKeyFocus(false)}
      style={{
        position: 'relative',
        display: 'inline-flex',
        padding: s.pad,
        height: s.height,
        boxSizing: 'border-box',
        borderRadius: s.radius,
        background: 'var(--isla-well)',
        boxShadow: 'inset 0 0 0 1px var(--isla-chipEdge)',
        opacity: disabled ? 0.34 : 1,
        pointerEvents: disabled ? 'none' : undefined,
        ...style,
      }}
    >
      <span
        aria-hidden="true"
        data-probe="segmented-thumb"
        style={{
          position: 'absolute',
          top: s.pad,
          left: s.pad + x,
          width: w,
          height: s.item,
          borderRadius: s.itemRadius,
          background: 'var(--isla-overlay)',
          boxShadow: variant === 'light' ? '0 1px 0 var(--isla-shadow)' : undefined,
        }}
      />
      {options.map((o, i) => (
        <Option
          key={o.value}
          option={o}
          on={i === at}
          width={widths[i]}
          onPick={onChange}
          hot={hot === o.value}
          setHot={setHot}
        />
      ))}
      <FocusRing level={focus} radius={s.radius} />
    </div>
  );
}
