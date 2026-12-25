// The live desktop: islaOS running from the medium. Install islaOS is one launcher result away, and a card stays pinned in the corner until it is put away.
import { useState } from 'react';
import { Button, CircleButton, Row, SearchField, glyphs } from '../../kit';
import { Glyph } from '../../pill/content/bits.jsx';
import { catalog } from '../../shell/launcher/launcher-model.js';
import spec from '../installer.spec.json';
import { disk } from '../data/steps.js';

const entry = {
  id: 'install',
  name: 'Install islaOS',
  detail: 'Put islaOS on this computer',
  glyph: disk,
  kind: 'app',
};

function Pill({ onOpen }) {
  return (
    <button
      type="button"
      aria-label="Open the launcher"
      onClick={onOpen}
      style={{
        position: 'absolute',
        left: '50%',
        top: 14,
        marginLeft: -92,
        width: 184,
        height: 40,
        borderRadius: 20,
        border: 0,
        background: 'var(--isla-rest)',
        color: 'var(--isla-ink)',
        font: 'inherit',
        fontSize: 13,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 10,
        cursor: 'pointer',
        boxShadow: '0 4px 14px var(--isla-restShadow)',
      }}
    >
      <Glyph code={glyphs.search} size={16} color="var(--isla-inkDim)" /> Live session
    </button>
  );
}

function Launcher({ onInstall, onClose, query, setQuery }) {
  const q = query.toLowerCase();
  const list = [entry, ...catalog].filter((a) => !q || a.name.toLowerCase().includes(q));
  const [sel, setSel] = useState(0);
  const at = Math.min(sel, Math.max(0, list.length - 1));
  const keys = (e) => {
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault();
      setSel(Math.max(0, Math.min(list.length - 1, at + (e.key === 'ArrowDown' ? 1 : -1))));
    }
    if (e.key === 'Enter' && list[at]?.id === 'install') onInstall();
    if (e.key === 'Escape') onClose();
  };
  return (
    <div
      role="dialog"
      aria-label="Launcher"
      style={{
        position: 'absolute',
        left: '50%',
        top: 70,
        marginLeft: -290,
        width: 580,
        padding: 8,
        borderRadius: 28,
        boxSizing: 'border-box',
        background: 'var(--isla-sheet)',
        boxShadow: '0 8px 28px var(--isla-shadow)',
      }}
    >
      <SearchField
        size="lg"
        autoFocus
        value={query}
        onChange={(v) => {
          setQuery(v);
          setSel(0);
        }}
        placeholder="Search apps and settings"
        label="Search apps and settings"
        onKeyDown={keys}
      />
      <div style={{ marginTop: 8, display: 'flex', flexDirection: 'column', gap: 4 }}>
        {list.slice(0, 6).map((a, i) => (
          <Row
            key={a.id}
            title={a.name}
            detail={a.detail}
            glyph={a.glyph}
            selected={i === at}
            hint={i === at ? (a.id === 'install' ? 'Start the installer' : 'Open') : undefined}
            onPress={a.id === 'install' ? onInstall : onClose}
          />
        ))}
      </div>
    </div>
  );
}

export function LiveDesktop({ onInstall, openLauncher = false, pinned = true }) {
  const [open, setOpen] = useState(openLauncher);
  const [query, setQuery] = useState('');
  const [card, setCard] = useState(pinned);
  return (
    <div
      style={{ position: 'absolute', inset: 0 }}
      onKeyDown={(e) => e.key === '/' && !open && (e.preventDefault(), setOpen(true))}
      tabIndex={-1}
    >
      <Pill onOpen={() => setOpen(true)} />
      {open ? (
        <Launcher onInstall={onInstall} onClose={() => setOpen(false)} query={query} setQuery={setQuery} />
      ) : null}
      {card ? (
        <aside
          aria-label="Install islaOS"
          style={{
            position: 'absolute',
            right: 24,
            bottom: 24,
            width: 300,
            padding: 16,
            borderRadius: 24,
            boxSizing: 'border-box',
            background: 'var(--isla-sheet)',
            boxShadow: '0 8px 28px var(--isla-shadow)',
            display: 'flex',
            flexDirection: 'column',
            gap: 12,
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <span
              style={{
                width: 40,
                height: 40,
                borderRadius: 20,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                background: 'var(--isla-accent)',
              }}
            >
              <Glyph code={disk} size={20} color="var(--isla-inkOnAccent)" />
            </span>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 14, fontWeight: 700 }}>Like what you see?</div>
              <div style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>You are running from the medium.</div>
            </div>
            <CircleButton
              glyph={glyphs.close}
              label="Put the card away"
              size={28}
              variant="quiet"
              onPress={() => setCard(false)}
            />
          </div>
          <Button variant="primary" glyph={disk} onPress={onInstall}>
            Install islaOS
          </Button>
        </aside>
      ) : null}
      <span
        aria-hidden="true"
        style={{ position: 'absolute', left: 24, bottom: 24, fontSize: 12, color: 'var(--isla-inkDim)' }}
      >
        {spec.live.hint}
      </span>
    </div>
  );
}
