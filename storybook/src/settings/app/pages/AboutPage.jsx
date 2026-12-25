// The About page: every version underneath Isla, each value selectable, with Copy all for a bug report; loading and error states.
import { Button } from '../../../kit/buttons/Button.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Group } from '../../parts/Group.jsx';
import { ErrorLine, LoadingRows } from '../../parts/StateLines.jsx';
import { RowLead } from '../../parts/Marks.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { versions } from '../../data/fixtures.js';

function Versions({ load, act }) {
  if (load === 'loading') return <LoadingRows label="Reading the versions" rows={4} />;
  if (load === 'error')
    return (
      <ErrorLine
        text="nixos-version did not answer. The other versions are still here once it does."
        action={{ label: 'Retry', glyph: g.reload, onPress: () => act.retry('about') }}
      />
    );
  return versions.map(([glyph, name, value]) => (
    <Row
      key={name}
      title={name}
      leading={<RowLead glyph={glyph} tint="inkDim" />}
      trailing={
        <span
          style={{ fontSize: 13, color: 'var(--isla-inkDim)', userSelect: 'text', fontVariantNumeric: 'tabular-nums' }}
        >
          {value}
        </span>
      }
    />
  ));
}

export function AboutPage({ st, act, look }) {
  const ready = !st.load.about;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group
        label="Versions"
        trailing={
          ready ? (
            <Button variant="quiet" size="sm" glyph={g.copy} onPress={() => act.toast('Versions copied', g.copy)}>
              Copy all
            </Button>
          ) : null
        }
        look={look(0)}
      >
        <Versions load={st.load.about} act={act} />
      </Group>
    </div>
  );
}
