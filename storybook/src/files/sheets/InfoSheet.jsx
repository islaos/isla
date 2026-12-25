// Properties of one item: its thumbnail, name and kind, then the facts (size or contents, where, modified, dimensions or length) and whether its folder is backed up to Drive.
import { Button } from '../../kit/buttons/Button.jsx';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';
import { clockOf, countOf, longDateOf, sizeOf } from '../data/format.js';
import { kindOf, Thumb } from '../parts/KindIcon.jsx';

// Proposed (today a plain properties dialog): an overlay card 420 wide,
// radius 24, padding 16; the head a 64 thumbnail, the name 15 bold, the
// kind 13 inkDim; facts as label and value rows 13 px, 8 apart; the Drive
// backup line under them on the fill.
export const infoSpec = { width: 420, radius: 24, pad: 16, thumb: 64, label: 96 };

export function factsOf(item, where) {
  const facts = [
    ['Kind', kindOf(item).word],
    item.kind === 'folder'
      ? ['Contents', countOf(item.items ?? 0)]
      : ['Size', `${sizeOf(item.size)} (${item.size?.toLocaleString('en')} bytes)`],
    ['Where', where],
    ['Modified', longDateOf(item.modified)],
  ];
  if (item.px) facts.push(['Dimensions', `${item.px[0]} x ${item.px[1]}`]);
  if (item.duration) facts.push(['Length', clockOf(item.duration)]);
  return facts;
}

function Backup({ state: st }) {
  const running = st.backup === 'running';
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        padding: '10px 12px',
        borderRadius: 14,
        background: 'var(--isla-fill)',
        fontSize: 13,
      }}
    >
      <Glyph
        code={running ? 0xf0167 : 0xf0160}
        size={18}
        color={running ? 'var(--isla-accent)' : 'var(--isla-success)'}
      />
      <span style={{ flex: 1, display: 'grid', gap: 2 }}>
        <span>{running ? 'Backing up to Studio Drive' : 'Backed up to Studio Drive'}</span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>Backup of Pictures, new files every night</span>
      </span>
    </div>
  );
}

// `item`, `where` (the folder's name), `state`, `act` ({closeSheet, reveal}).
export function InfoSheet({ item, where, state: st, act = {} }) {
  const s = infoSpec;
  return (
    <div
      role="dialog"
      aria-label={`${item.name} properties`}
      style={{
        width: s.width,
        boxSizing: 'border-box',
        padding: s.pad,
        borderRadius: s.radius,
        background: 'var(--isla-overlay)',
        border: '1px solid var(--isla-line)',
        boxShadow: '0 12px 32px var(--isla-shadow)',
        display: 'grid',
        gap: 14,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
        <Thumb item={item} width={s.thumb} height={s.thumb} radius={14} />
        <span style={{ flex: 1, minWidth: 0, display: 'grid', gap: 3 }}>
          <h2 style={{ margin: 0, fontSize: 15, fontWeight: 700, overflowWrap: 'anywhere' }}>{item.name}</h2>
          <span style={{ fontSize: 13, color: 'var(--isla-inkDim)' }}>{kindOf(item).word}</span>
        </span>
        <CircleButton
          glyph={glyphs.close}
          label="Close"
          size={32}
          variant="quiet"
          onPress={act.closeSheet}
          style={{ alignSelf: 'flex-start' }}
        />
      </div>
      <dl
        style={{
          margin: 0,
          display: 'grid',
          gridTemplateColumns: `${s.label}px 1fr`,
          rowGap: 8,
          columnGap: 12,
          fontSize: 13,
          padding: '0 4px',
        }}
      >
        {factsOf(item, where).map(([k, v]) => (
          <div key={k} style={{ display: 'contents' }}>
            <dt style={{ color: 'var(--isla-inkDim)' }}>{k}</dt>
            <dd style={{ margin: 0, fontVariantNumeric: 'tabular-nums', overflowWrap: 'anywhere' }}>{v}</dd>
          </div>
        ))}
      </dl>
      {item.photo ? <Backup state={st} /> : null}
      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
        <Button size="sm" variant="secondary" glyph={glyphs.copy} onPress={act.copyPath}>
          Copy path
        </Button>
        <Button size="sm" variant="primary" onPress={act.closeSheet}>
          Done
        </Button>
      </div>
    </div>
  );
}
