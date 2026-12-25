// The developer panel under the island: not part of Isla. One notification of each kind, a reset, the theme switch and the list of shortcuts.
import { useState } from 'react';
import { Button } from '../kit/buttons/Button.jsx';
import { glyphs } from '../kit/core/glyphs.js';
import { inLayers, inPill, shortcuts } from './keys.js';
import { kinds } from './state.js';

const label = {
  font: '600 11px var(--isla-font)',
  letterSpacing: 0.4,
  textTransform: 'uppercase',
  color: 'var(--isla-inkDim)',
};

function Shortcuts() {
  const row = (k, what, key) => (
    <div key={key} style={{ display: 'grid', gridTemplateColumns: '150px 1fr', gap: 12, padding: '3px 0' }}>
      <span style={{ fontFamily: 'var(--isla-mono)', fontSize: 12, color: 'var(--isla-ink)' }}>{k}</span>
      <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{what}</span>
    </div>
  );
  return (
    <div
      role="dialog"
      aria-label="Keyboard shortcuts"
      style={{
        position: 'absolute',
        bottom: 'calc(100% + 10px)',
        right: 0,
        width: 440,
        padding: 14,
        borderRadius: 18,
        background: 'var(--isla-sheet)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 12px 32px var(--isla-shadow)',
      }}
    >
      <div style={{ ...label, marginBottom: 6 }}>Shell shortcuts</div>
      {shortcuts.map((s) => row(`${s.keys}  /  ${s.alt}`, s.what, s.action))}
      <div style={{ ...label, margin: '10px 0 6px' }}>On the island</div>
      {[...inPill, ...inLayers].map((s) => row(s.keys, s.what, s.keys))}
    </div>
  );
}

// `onNotify(kindId)`, `onReset`, `onTheme`, `variant` the island's theme now.
export function DevPanel({ onNotify, onReset, onTheme, variant }) {
  const [help, setHelp] = useState(false);
  return (
    <div
      role="region"
      aria-label="Playground controls, not part of Isla"
      style={{
        position: 'absolute',
        left: '50%',
        bottom: 14,
        transform: 'translateX(-50%)',
        zIndex: 20,
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '8px 10px 8px 14px',
        borderRadius: 22,
        background: 'var(--isla-sheet)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 8px 24px var(--isla-shadow)',
      }}
    >
      <span style={label}>Notify</span>
      <div style={{ display: 'flex', gap: 6, flexWrap: 'nowrap' }}>
        {kinds.map((k) => (
          <Button key={k.id} size="sm" onPress={() => onNotify(k.id)}>
            {k.label}
          </Button>
        ))}
      </div>
      <span aria-hidden="true" style={{ width: 1, alignSelf: 'stretch', background: 'var(--isla-line)' }} />
      <Button size="sm" glyph={glyphs.settings} onPress={onTheme}>
        {variant === 'dark' ? 'Dark' : 'Light'}
      </Button>
      <Button size="sm" onPress={onReset}>
        Reset
      </Button>
      <div style={{ position: 'relative' }}>
        <Button size="sm" onPress={() => setHelp((v) => !v)}>
          Shortcuts
        </Button>
        {help ? <Shortcuts /> : null}
      </div>
    </div>
  );
}
