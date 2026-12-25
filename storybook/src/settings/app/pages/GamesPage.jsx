// The Games page: the frame rate limit for every Steam game, frame pacing, per game exceptions, what runs now, and the in game overlay.
import { Button } from '../../../kit/buttons/Button.jsx';
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { Row } from '../../../kit/rows/Row.jsx';
import { Group, GroupNote, SettingLine, choices } from '../../parts/Group.jsx';
import { Keycap } from '../../parts/Marks.jsx';
import { g } from '../../parts/glyphs-extra.js';
import { exceptions, games } from '../../data/fixtures.js';

const corners = choices([
  ['tl', 'Top left'],
  ['tr', 'Top right'],
  ['bl', 'Bottom left'],
  ['br', 'Bottom right'],
]);

function Overlay({ p, act, look }) {
  return (
    <Group label="Overlay" look={look(2)}>
      <SettingLine
        title="Show overlay"
        detail="Frame rate and frame time over the game"
        control={<Toggle checked={p.overlay} onChange={(v) => act.pref('overlay', v)} label="Show overlay" />}
      />
      <SettingLine
        title="Shows"
        indent
        off={!p.overlay}
        control={
          <SegmentedControl
            label="Overlay shows"
            disabled={!p.overlay}
            value={p.overlayMode}
            onChange={(v) => act.pref('overlayMode', v)}
            options={choices([
              ['fps', 'FPS'],
              ['compact', 'Compact'],
              ['detailed', 'Detailed'],
            ])}
          />
        }
      />
      <SettingLine
        title="Position"
        indent
        off={!p.overlay}
        control={
          <SegmentedControl
            label="Overlay position"
            disabled={!p.overlay}
            value={p.corner}
            onChange={(v) => act.pref('corner', v)}
            options={corners}
          />
        }
      />
      <div style={{ display: 'grid', gap: 8, padding: '6px 12px 10px' }}>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', display: 'flex', alignItems: 'center', gap: 8 }}>
          <Keycap keys={['Right Shift', 'F12']} /> hides and shows the overlay in game
        </span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)', display: 'flex', alignItems: 'center', gap: 8 }}>
          <Keycap keys={['Left Shift', 'F1']} /> turns the frame rate limit off and on
        </span>
      </div>
    </Group>
  );
}

export function GamesPage({ st, act, look }) {
  const p = st.prefs;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Group label="Frame rate limit" look={look(0)}>
        <GroupNote>Every game launched from Steam, unless it has an exception.</GroupNote>
        <div style={{ padding: '0 12px 8px' }}>
          <SegmentedControl
            label="Frame rate limit"
            value={p.fps}
            onChange={(v) => act.pref('fps', v)}
            options={choices([['off', 'No limit'], '30', '60', '90', '120', '144'])}
          />
        </div>
        <SettingLine
          title="Frame pacing"
          detail={
            p.pacing === 'smooth' ? 'Even frame times, a frame more of delay' : 'Frames as soon as they are ready'
          }
          control={
            <SegmentedControl
              label="Frame pacing"
              value={p.pacing}
              onChange={(v) => act.pref('pacing', v)}
              options={choices([
                ['smooth', 'Smooth'],
                ['latency', 'Low latency'],
              ])}
            />
          }
        />
      </Group>
      <Group
        label="Exceptions"
        look={look(1)}
        trailing={
          <Button
            variant="quiet"
            size="sm"
            glyph={g.plus}
            onPress={() => act.toast('Start a game, then add it from Running now', g.gamepad)}
          >
            Add
          </Button>
        }
      >
        {exceptions.map((x) => (
          <Row
            key={x.id}
            title={x.name}
            detail={`${x.program}, limited to ${x.limit} fps`}
            glyph={g.steam}
            trailing={
              <Button variant="quiet" size="sm" onPress={() => act.toast(`${x.name} follows the limit again`, g.undo)}>
                Remove
              </Button>
            }
          />
        ))}
        <div style={{ height: 8 }} />
        <SettingLine
          title="Running now"
          detail={games.map((x) => `${x.name}, ${x.fps} fps`).join('; ')}
          control={
            <Button size="sm" onPress={() => act.toast(`${games[0].name} now has its own limit`, g.gamepad)}>
              Make an exception
            </Button>
          }
        />
      </Group>
      <Overlay p={p} act={act} look={look} />
    </div>
  );
}
