// The Viewer's info panel beside the well: the facts of the picture or video, its backup, and Show in Isla Files and Copy path.
import { Button } from '../../kit/buttons/Button.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { factsOf } from '../sheets/InfoSheet.jsx';

// InfoPanel.qml: 320 wide on a 0.42 / 0.9 spring; the facts and the two
// buttons. Proposed: the facts as a definition list in two columns (label
// 88 inkDim 12, value 13), the format named once beside the kind.
export const panelSpec = { width: 320, radius: 22, pad: 16, label: 88, text: 13, small: 12, row: 26 };

// `item`, `where` (the folder's name), `act` ({showInFiles, copyPath}).
export function InfoPanel({ item, where, act = {} }) {
  const s = panelSpec;
  const facts = [['Name', item.name], ...factsOf(item, where)];
  return (
    <section
      aria-label="Info"
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        flexDirection: 'column',
        boxSizing: 'border-box',
        padding: s.pad,
        borderRadius: s.radius,
        background: 'var(--isla-raised)',
      }}
    >
      <h2 style={{ margin: '0 0 10px', fontSize: 15, fontWeight: 700, color: 'var(--isla-ink)' }}>Info</h2>
      <dl
        style={{
          margin: 0,
          display: 'grid',
          gridTemplateColumns: `${s.label}px 1fr`,
          rowGap: 8,
          columnGap: 8,
          fontSize: s.text,
        }}
      >
        {facts.map(([k, v]) => (
          <div key={k} style={{ display: 'contents' }}>
            <dt style={{ color: 'var(--isla-inkDim)', fontSize: s.small, lineHeight: '18px' }}>{k}</dt>
            <dd style={{ margin: 0, color: 'var(--isla-ink)', lineHeight: '18px', overflowWrap: 'anywhere' }}>{v}</dd>
          </div>
        ))}
      </dl>
      <div style={{ flex: 1 }} />
      <div style={{ display: 'flex', gap: 8 }}>
        <Button size="sm" variant="secondary" glyph={glyphs.folder} onPress={act.showInFiles}>
          Show in Isla Files
        </Button>
        <Button size="sm" variant="quiet" glyph={glyphs.copy} onPress={act.copyPath}>
          Copy path
        </Button>
      </div>
    </section>
  );
}
