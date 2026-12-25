// The password field of the lock (PasswordField.qml): 40 high capsule on the input colour, key glyph, the text, a show or hide button, the accent ring on focus and the danger one on error.
import { useState } from 'react';
import { CircleButton, FocusRing } from '../../kit';
import { Glyph } from '../../pill/content/bits.jsx';
import { g } from '../../settings/parts/glyphs-extra.js';

const css =
  '.isla-pass::placeholder{color:var(--isla-inkFaint);opacity:1}.isla-pass::selection{background:var(--isla-accentTint2)}';

export function PasswordField({ value, onChange, label, placeholder = 'Password', error, onSubmit, autoFocus, style }) {
  const [shown, setShown] = useState(false);
  const [focus, setFocus] = useState(false);
  return (
    <div
      style={{
        position: 'relative',
        display: 'flex',
        alignItems: 'center',
        height: 40,
        borderRadius: 20,
        background: 'var(--isla-input)',
        paddingLeft: 16,
        gap: 8,
        ...style,
      }}
    >
      <style>{css}</style>
      <Glyph code={g.key} size={16} color="var(--isla-inkDim)" />
      <input
        className="isla-pass"
        aria-label={label}
        aria-invalid={error ? true : undefined}
        type={shown ? 'text' : 'password'}
        autoComplete="new-password"
        maxLength={64}
        value={value}
        placeholder={placeholder}
        autoFocus={autoFocus}
        onChange={(e) => onChange(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Enter' && onSubmit) {
            e.stopPropagation();
            onSubmit();
          }
        }}
        onFocus={() => setFocus(true)}
        onBlur={() => setFocus(false)}
        style={{
          flex: 1,
          minWidth: 0,
          height: 30,
          border: 0,
          padding: 0,
          background: 'transparent',
          outline: 'none',
          font: 'inherit',
          fontSize: 14,
          color: error ? 'var(--isla-danger)' : 'var(--isla-ink)',
          caretColor: 'var(--isla-accent)',
        }}
      />
      <CircleButton
        glyph={shown ? g.eyeOff : g.eye}
        label={shown ? 'Hide password' : 'Show password'}
        size={32}
        variant="quiet"
        onPress={() => setShown(!shown)}
        style={{ marginRight: 4 }}
      />
      <FocusRing
        level={focus || error ? 1 : 0}
        radius={20}
        offset={2}
        color={error ? 'var(--isla-danger)' : undefined}
      />
    </div>
  );
}

// The strength hint under the new password: four segments and a word.
export function Strength({ score, word }) {
  const tone = [
    'var(--isla-fill)',
    'var(--isla-danger)',
    'var(--isla-warning)',
    'var(--isla-success)',
    'var(--isla-success)',
  ][score];
  return (
    <div aria-live="polite" style={{ display: 'flex', alignItems: 'center', gap: 4, height: 16, paddingLeft: 16 }}>
      {[1, 2, 3, 4].map((i) => (
        <span
          key={i}
          style={{ width: 28, height: 4, borderRadius: 2, background: i <= score ? tone : 'var(--isla-fill)' }}
        />
      ))}
      <span style={{ marginLeft: 8, fontSize: 12, color: 'var(--isla-inkDim)' }}>
        {word || 'Use 8 or more characters'}
      </span>
    </div>
  );
}
