// The Power page: the three power modes, keep awake with how long, and the session's lock, suspend, log out, restart and shut down.
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { BigButton } from '../../parts/BigButton.jsx';
import { Group, GroupNote, SettingLine } from '../../parts/Group.jsx';
import { g } from '../../parts/glyphs-extra.js';

const modes = [
  { id: 'saver', title: 'Power saver', glyph: g.powerSaver, hint: 'Slower, quieter, cooler. The fans rarely spin.' },
  { id: 'balanced', title: 'Balanced', glyph: g.balanced, hint: 'Fast when you work, quiet when you do not.' },
  {
    id: 'performance',
    title: 'Performance',
    glyph: g.performance,
    hint: 'Full clocks all the time. Louder and warmer.',
  },
];

const session = [
  { id: 'lock', title: 'Lock', glyph: g.lock, key: 'Super+L' },
  { id: 'sleep', title: 'Suspend', glyph: g.powerSleep },
  { id: 'logout', title: 'Log out', glyph: g.logout },
  { id: 'restart', title: 'Restart', glyph: g.restart },
  { id: 'off', title: 'Shut down', glyph: g.power, tint: 'danger' },
];

// ModeGroup.qml: a radio group of three 80 px buttons, 8 apart; the
// chosen mode's hint under them (12 inkDim).
function Modes({ st, act }) {
  const mode = modes.find((m) => m.id === st.power.mode);
  return (
    <>
      <div role="radiogroup" aria-label="Power mode" style={{ display: 'flex', gap: 8, padding: '0 4px' }}>
        {modes.map((m) => (
          <BigButton
            key={m.id}
            role="radio"
            aria-checked={m.id === st.power.mode}
            glyph={m.glyph}
            title={m.title}
            selected={m.id === st.power.mode}
            onPress={() => act.mode(m.id)}
          />
        ))}
      </div>
      <GroupNote>{mode.hint}</GroupNote>
    </>
  );
}

export function PowerPage({ st, act, look }) {
  const awake = st.tiles.awake;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Power mode" look={look(0)}>
        <Modes st={st} act={act} />
      </Group>
      <Group look={look(1)}>
        <SettingLine
          glyph={g.coffee}
          tint={awake ? 'accent' : undefined}
          title="Keep awake"
          detail={
            awake ? `No lock and no monitors off, for ${st.power.awakeFor}` : 'Off: the screen locks after 10 min idle'
          }
          control={<Toggle checked={awake} onChange={act.awake} label="Keep awake" />}
        />
        <SettingLine
          title="For"
          indent
          off={!awake}
          control={
            <SegmentedControl
              label="Keep awake for"
              disabled={!awake}
              value={st.power.awakeFor}
              onChange={act.awakeFor}
              options={['30 min', '1 h', '2 h', 'Always'].map((v) => ({ value: v, label: v }))}
            />
          }
        />
      </Group>
      <Group label="Session" look={look(2)}>
        <div style={{ display: 'flex', gap: 4, padding: '0 4px 4px' }}>
          {session.map((s) => (
            <BigButton
              key={s.id}
              compact
              glyph={s.glyph}
              title={s.title}
              keyHint={s.key}
              tint={s.tint}
              onPress={() => act.toast(`${s.title} needs the real session`, s.glyph)}
            />
          ))}
        </div>
      </Group>
    </div>
  );
}
