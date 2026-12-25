// The first screen after the medium boots: Try islaOS (the live desktop, the disk untouched) or Install islaOS. Left and Right choose, Enter goes.
import { useState } from 'react';
import { FocusRing, StateFills, bare, glyphs, mergeHandlers, usePressable } from '../../kit';
import { Glyph } from '../../pill/content/bits.jsx';
import { g } from '../../settings/parts/glyphs-extra.js';
import spec from '../installer.spec.json';
import { disk } from '../data/steps.js';

const w = spec.welcome;
const cards = [
  {
    id: 'try',
    glyph: g.island,
    title: 'Try islaOS',
    body: 'Run islaOS from this medium and look around. Nothing is written to your disk.',
    label: 'Try islaOS',
  },
  {
    id: 'install',
    glyph: disk,
    title: 'Install islaOS',
    body: 'Put islaOS on this computer. You choose the disk, and review every change first.',
    label: 'Install islaOS',
    primary: true,
  },
];

function Card({ c, on, onPick, onFocus }) {
  const { handlers, look } = usePressable({}, 'tile');
  return (
    <button
      type="button"
      role="radio"
      aria-checked={on}
      onClick={() => onPick(c.id)}
      {...mergeHandlers(handlers, { onFocus: () => onFocus(c.id) })}
      style={{
        ...bare,
        width: w.card,
        height: w.height,
        borderRadius: w.radius,
        padding: 28,
        boxSizing: 'border-box',
        background: 'var(--isla-sheet)',
        textAlign: 'left',
        display: 'flex',
        flexDirection: 'column',
        transform: `scale(${look.scale})`,
        boxShadow: `0 8px 28px var(--isla-shadow)${on ? ', 0 0 0 2px var(--isla-accent)' : ''}`,
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius={w.radius} />
      <span
        style={{
          width: 56,
          height: 56,
          borderRadius: 28,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          background: c.primary ? 'var(--isla-accent)' : 'var(--isla-fill)',
        }}
      >
        <Glyph code={c.glyph} size={28} color={c.primary ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)'} />
      </span>
      <span style={{ position: 'relative', marginTop: 24, fontSize: 22, fontWeight: 700 }}>{c.title}</span>
      <span
        style={{
          position: 'relative',
          marginTop: 8,
          fontSize: 14,
          lineHeight: '20px',
          color: 'var(--isla-inkDim)',
          textWrap: 'pretty',
        }}
      >
        {c.body}
      </span>
      <span
        style={{
          position: 'relative',
          marginTop: 'auto',
          height: 40,
          borderRadius: 20,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          gap: 8,
          fontSize: 13,
          fontWeight: 700,
          background: c.primary ? 'var(--isla-accent)' : 'var(--isla-chip)',
          color: c.primary ? 'var(--isla-inkOnAccent)' : 'var(--isla-ink)',
          boxShadow: c.primary ? undefined : 'inset 0 0 0 1px var(--isla-chipEdge)',
        }}
      >
        {c.label}
        <Glyph code={glyphs.chevronRight} size={16} color="currentColor" />
      </span>
      <FocusRing level={look.focus} radius={w.radius} offset={4} />
    </button>
  );
}

export function Welcome({ onChoose, initial = 'install' }) {
  const [on, setOn] = useState(initial);
  const move = (e) => {
    if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
      e.preventDefault();
      setOn(on === 'try' ? 'install' : 'try');
    }
    if (e.key === 'Enter' && e.target.tagName !== 'BUTTON') onChoose(on);
  };
  return (
    <div
      role="radiogroup"
      aria-label="Welcome to islaOS"
      tabIndex={-1}
      onKeyDown={move}
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 32,
        outline: 'none',
      }}
    >
      <header style={{ textAlign: 'center' }}>
        <h1 style={{ margin: 0, fontSize: 44, lineHeight: '48px', fontWeight: 700 }}>Welcome to islaOS</h1>
        <p style={{ margin: '8px 0 0', fontSize: 15, color: 'var(--isla-inkDim)' }}>
          Choose how to start. You can still install from the live desktop later.
        </p>
      </header>
      <div style={{ display: 'flex', gap: w.gap }}>
        {cards.map((c) => (
          <Card key={c.id} c={c} on={on === c.id} onPick={onChoose} onFocus={setOn} />
        ))}
      </div>
    </div>
  );
}
