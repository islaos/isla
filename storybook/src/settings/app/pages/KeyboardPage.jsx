// The Keyboard page: the layouts in the order Next layout cycles them, the active one marked, Move up, and the shortcut that steps them.
import { Button } from '../../../kit/buttons/Button.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Group, GroupNote, SettingLine } from '../../parts/Group.jsx';
import { Keycap } from '../../parts/Marks.jsx';
import { LoadingRows } from '../../parts/StateLines.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { layouts } from '../../data/fixtures.js';

function CodeMark({ code, on }) {
  return (
    <span
      aria-hidden="true"
      style={{
        width: 28,
        height: 28,
        borderRadius: 8,
        background: on ? 'var(--isla-accentTint)' : 'var(--isla-chip)',
        color: on ? 'var(--isla-accent)' : 'var(--isla-inkDim)',
        fontSize: 11,
        fontWeight: 700,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      {code}
    </span>
  );
}

function Layouts({ p, act }) {
  const order = p.layouts.map((id) => layouts.find((l) => l.id === id));
  const up = (i) =>
    act.pref(
      'layouts',
      order.map((l) => l.id).map((id, j, all) => (j === i - 1 ? all[i] : j === i ? all[i - 1] : id)),
    );
  return order.map((l, i) => (
    <Row
      key={l.id}
      title={l.name}
      detail={i === 0 ? 'Active' : `${i + 1} in the cycle`}
      leading={<CodeMark code={l.code} on={i === 0} />}
      trailing={
        i > 0 ? (
          <Button variant="quiet" size="sm" glyph={g.chevronUp} onPress={() => up(i)}>
            Move up
          </Button>
        ) : null
      }
    />
  ));
}

export function KeyboardPage({ st, act, look }) {
  const p = st.prefs;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Layouts, in order" look={look(0)}>
        {st.load.keyboard === 'loading' ? (
          <LoadingRows label="Reading the layouts" rows={2} />
        ) : (
          <Layouts p={p} act={act} />
        )}
        <GroupNote>
          The first layout is the one a new keyboard starts with. Your order holds until the Nix config lists other
          layouts.
        </GroupNote>
      </Group>
      <Group look={look(1)}>
        <SettingLine
          glyph={g.translate}
          title="Next layout"
          detail="Shows the layout on the island"
          control={<Keycap keys={['Super', 'Space']} />}
        />
      </Group>
    </div>
  );
}
