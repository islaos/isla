// The password field both screens and the installer share (shell/lock/form/PasswordField.qml): 52 px on the input fill, lock glyph, hidden text, a 40 px send button, an accent ring when focused and a danger ring after a miss.
import { useRef } from 'react';
import { Glyph } from '../../pill/content/bits.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Spinner } from '../../kit/feedback/Spinner.jsx';
import spec from '../session.spec.json';

const f = spec.field;

// `value`/`onChange` the text, `onSubmit` (Enter or the button), `onEscape`,
// `onCaps(bool)` from the key events, `busy` (PAM is checking: the
// placeholder changes and the field takes no keys), `failed`, `focused`
// (the ring), `shakeX` (px), `live` (false: a still that takes no input),
// `actionLabel`, `busyText`, `onFocusChange`.
export function PasswordField({
  value,
  onChange,
  onSubmit,
  onEscape,
  onCaps,
  busy,
  failed,
  focused,
  shakeX = 0,
  live = true,
  actionLabel = 'Unlock',
  busyText = 'Unlocking',
  onFocusChange,
}) {
  const input = useRef(null);
  const ring = failed ? 'var(--isla-danger)' : focused ? 'var(--isla-accent)' : 'transparent';
  const caps = (e) => onCaps?.(e.getModifierState('CapsLock'));
  const keys = (e) => {
    caps(e);
    if (e.key === 'Enter') onSubmit?.();
    if (e.key === 'Escape') {
      e.stopPropagation();
      onEscape?.();
    }
  };
  return (
    <div
      onClick={() => input.current?.focus()}
      style={{
        position: 'relative',
        height: f.height,
        borderRadius: f.radius,
        background: 'var(--isla-fill)',
        boxShadow: `inset 0 0 0 ${f.ring}px ${ring}`,
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        padding: `0 ${f.padRight}px 0 ${f.padLeft}px`,
        transform: `translateX(${shakeX}px)`,
      }}
    >
      <Glyph code={glyphs.lock} size={16} color="var(--isla-inkDim)" />
      <input
        ref={input}
        autoFocus={live}
        type="password"
        aria-label="Password"
        autoComplete="off"
        placeholder={busy ? busyText : 'Password'}
        value={value}
        readOnly={!live || busy}
        tabIndex={live ? 0 : -1}
        onChange={(e) => onChange?.(e.target.value)}
        onKeyDown={keys}
        onKeyUp={caps}
        onFocus={() => onFocusChange?.(true)}
        onBlur={() => onFocusChange?.(false)}
        style={{
          flex: 1,
          minWidth: 0,
          border: 0,
          outline: 'none',
          background: 'transparent',
          font: 'inherit',
          fontSize: f.text,
          fontWeight: 700,
          color: 'var(--isla-ink)',
          caretColor: 'var(--isla-accent)',
        }}
      />
      <div style={{ position: 'relative', width: f.unlock, height: f.unlock }}>
        <CircleButton
          glyph={glyphs.chevronRight}
          label={actionLabel}
          size={f.unlock}
          variant="on"
          disabled={busy}
          onPress={onSubmit}
        />
        {busy ? (
          <div style={{ position: 'absolute', inset: -2, pointerEvents: 'none' }}>
            <Spinner size={f.unlock + 4} label={busyText} />
          </div>
        ) : null}
      </div>
    </div>
  );
}
