// The text field and its search twin: a fill capsule with a leading glyph, the text, a faint placeholder, an optional clear button and trailing chips.
import { useId, useRef, useState } from 'react';
import { Glyph } from '../../pill/content/bits.jsx';
import { CircleButton } from '../buttons/CircleButton.jsx';
import { FocusRing } from '../core/Layers.jsx';
import { glyphs } from '../core/glyphs.js';
import { motion, useTween } from '../core/use-track.js';

// lg: LauncherField.qml (48 high, radius 20, padding 0 8 0 16, gap 12,
// glyph 18 inkDim, text 15, placeholder 13 inkFaint); md: a settings or
// app field (36 high, radius 18, padding 0 6 0 14, gap 10, glyph 16,
// text 13), proposed from PillButton's capsule. The caret is the accent
// (LauncherField.qml:62), the selection `accentTint2`.
export const fieldSizes = {
  lg: { height: 48, radius: 20, padL: 16, padR: 8, gap: 12, glyph: 18, text: 15, placeholder: 13 },
  md: { height: 36, radius: 18, padL: 14, padR: 6, gap: 10, glyph: 16, text: 13, placeholder: 13 },
};

const css =
  '.isla-field::placeholder{color:var(--isla-inkFaint);opacity:1}.isla-field::selection{background:var(--isla-accentTint2);color:var(--isla-ink)}';

// `value`, `onChange(text)`, `placeholder`, `label` (accessible name),
// `glyph`, `size`, `clearable`, `trailing` (chips), `error` (a message
// under it, the ring in danger), `disabled`, `forced` ({focus}),
// `onKeyDown`, `autoFocus`. The ring shows on focus from any input, as a
// field takes typing either way.
export function TextField({
  value,
  onChange,
  placeholder,
  label,
  glyph,
  size = 'md',
  clearable = false,
  trailing,
  error,
  disabled = false,
  forced = {},
  onKeyDown,
  autoFocus,
  style,
}) {
  const s = fieldSizes[size];
  const id = useId();
  const input = useRef(null);
  const [focus, setFocus] = useState(false);
  const ring = useTween(forced.focus ?? focus, motion.focusMs);
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 6, opacity: disabled ? 0.34 : 1, ...style }}>
      <style>{css}</style>
      <div
        onPointerDown={(e) => e.target === e.currentTarget && (e.preventDefault(), input.current?.focus())}
        style={{
          position: 'relative',
          display: 'flex',
          alignItems: 'center',
          gap: s.gap,
          height: s.height,
          padding: `0 ${s.padR}px 0 ${s.padL}px`,
          borderRadius: s.radius,
          background: 'var(--isla-chip)',
          boxShadow: 'inset 0 0 0 1px var(--isla-chipEdge)',
          cursor: 'text',
        }}
      >
        {glyph ? <Glyph code={glyph} size={s.glyph} color="var(--isla-inkDim)" /> : null}
        <input
          ref={input}
          id={id}
          className="isla-field"
          aria-label={label}
          aria-invalid={error ? true : undefined}
          aria-describedby={error ? `${id}-error` : undefined}
          value={value}
          placeholder={placeholder}
          disabled={disabled}
          autoFocus={autoFocus}
          spellCheck={false}
          onChange={(e) => onChange?.(e.target.value)}
          onKeyDown={onKeyDown}
          onFocus={() => setFocus(true)}
          onBlur={() => setFocus(false)}
          style={{
            flex: 1,
            minWidth: 0,
            height: '100%',
            border: 0,
            padding: 0,
            background: 'transparent',
            outline: 'none',
            font: 'inherit',
            fontSize: value ? s.text : s.placeholder,
            color: 'var(--isla-ink)',
            caretColor: 'var(--isla-accent)',
          }}
        />
        {clearable && value ? (
          <CircleButton
            glyph={glyphs.close}
            label="Clear"
            size={28}
            variant="quiet"
            onPress={() => (onChange?.(''), input.current?.focus())}
          />
        ) : null}
        {trailing ? <span style={{ display: 'flex', gap: 4 }}>{trailing}</span> : null}
        <FocusRing level={error ? 1 : ring} radius={s.radius} color={error ? 'var(--isla-danger)' : undefined} />
      </div>
      {error ? (
        <span
          id={`${id}-error`}
          role="alert"
          style={{ fontSize: 12, color: 'var(--isla-danger)', paddingLeft: s.padL }}
        >
          {error}
        </span>
      ) : null}
    </div>
  );
}

// The search field: the search glyph, clearable, Escape clears it first.
export function SearchField({ onKeyDown, ...props }) {
  return (
    <TextField
      glyph={glyphs.search}
      clearable
      label={props.label ?? 'Search'}
      {...props}
      onKeyDown={(e) => {
        if (e.key === 'Escape' && props.value) {
          e.preventDefault();
          e.stopPropagation();
          props.onChange?.('');
        } else onKeyDown?.(e);
      }}
    />
  );
}
