// The connected network's details: a two column grid of label over value, then Forget network and Disconnect.
import { Button } from '../../../kit/buttons/Button.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { netDetails } from '../../data/fixtures.js';

// DetailsGrid.qml: 2 columns, 12 between columns and 16 between rows,
// padding 4 12 8 48; label 11 inkFaint over value 13 ink. The values are
// selectable (proposed), since an IP address is read to be copied.
export function DetailsGrid({ id, act }) {
  const rows = netDetails[id] ?? netDetails.harbor;
  return (
    <div style={{ padding: '4px 12px 12px 48px', display: 'grid', gap: 16 }}>
      <dl style={{ margin: 0, display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px 12px' }}>
        {rows.map(([label, value]) => (
          <div key={label} style={{ display: 'grid', gap: 2 }}>
            <dt style={{ fontSize: 11, color: 'var(--isla-inkFaint)' }}>{label}</dt>
            <dd
              style={{
                margin: 0,
                fontSize: 13,
                color: 'var(--isla-ink)',
                userSelect: 'text',
                fontVariantNumeric: 'tabular-nums',
              }}
            >
              {value}
            </dd>
          </div>
        ))}
      </dl>
      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
        <Button variant="quiet" size="sm" glyph={g.deleteOutline} onPress={() => act.forget(id)}>
          Forget network
        </Button>
        <Button variant="secondary" size="sm" onPress={act.disconnect}>
          Disconnect
        </Button>
      </div>
    </div>
  );
}
