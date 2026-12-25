// Island settings (shell/settings/body/): how the pill reacts to the pointer, what the expanded pill shows, glances, the small behaviours, and its size.
import { Button } from '../../../kit/buttons/Button.jsx';
import { SegmentedControl } from '../../../kit/controls/SegmentedControl.jsx';
import { Toggle } from '../../../kit/controls/Toggle.jsx';
import { Group, GroupNote, SettingLine, choices } from '../../parts/Group.jsx';
import { Chip } from '../../parts/Marks.jsx';
import { g } from '../../parts/glyphs-extra.js';

const chipList = [
  ['date', 'Date'],
  ['clock', 'Clock'],
  ['media', 'Media'],
  ['event', 'Next event'],
  ['weather', 'Weather'],
  ['workspaces', 'Workspaces'],
  ['status', 'Network and sound'],
];
const sizes = [
  [0.9, '90%'],
  [1, '100%'],
  [1.15, '115%'],
  [1.3, '130%'],
  [1.5, '150%'],
];

const toggle = (p, act, key, label) => <Toggle checked={p[key]} onChange={(v) => act.pref(key, v)} label={label} />;

// The expanded pill's chips: on ones carry their place in the row, a
// press adds one at the end or takes it out.
function PillChips({ p, act }) {
  const flip = (id) => act.pref('chips', p.chips.includes(id) ? p.chips.filter((c) => c !== id) : [...p.chips, id]);
  return (
    <div role="group" aria-label="Expanded pill shows" style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
      {chipList.map(([id, label]) => {
        const at = p.chips.indexOf(id);
        return (
          <Chip key={id} label={label} on={at >= 0} place={at >= 0 ? at + 1 : undefined} onPress={() => flip(id)} />
        );
      })}
    </div>
  );
}

function Behaviour({ p, act, look }) {
  return (
    <Group label="The pill" look={look(0)}>
      <SettingLine
        title="On hover"
        detail="What the minimal pill does under the pointer"
        control={
          <SegmentedControl
            label="On hover"
            value={p.hover}
            onChange={(v) => act.pref('hover', v)}
            options={choices([
              ['nothing', 'Nothing'],
              ['expand', 'Expand'],
            ])}
          />
        }
      />
      <SettingLine
        title="Pin expanded pill"
        detail="It stays open until you close it"
        control={toggle(p, act, 'pin', 'Pin expanded pill')}
      />
      <SettingLine
        title="Expanded pill shows"
        detail="In this order. Press a chip to add or remove it."
        stacked
        control={<PillChips p={p} act={act} />}
      />
      <SettingLine
        title="Show workspaces on the island"
        control={toggle(p, act, 'workspaces', 'Show workspaces on the island')}
      />
      <SettingLine
        title="Only the number on the minimal pill"
        indent
        off={!p.workspaces}
        control={
          <Toggle
            checked={p.numberOnly}
            disabled={!p.workspaces}
            onChange={(v) => act.pref('numberOnly', v)}
            label="Only the number on the minimal pill"
          />
        }
      />
      <SettingLine
        title="Return to rest after"
        stacked
        control={
          <SegmentedControl
            label="Return to rest after"
            value={p.rest}
            onChange={(v) => act.pref('rest', v)}
            options={choices(['5 s', '8 s', '15 s', '30 s', 'Never'])}
          />
        }
      />
    </Group>
  );
}

function Glances({ p, act, look }) {
  return (
    <Group label="Glances" look={look(1)}>
      <SettingLine
        title="Glances on monitors"
        control={
          <SegmentedControl
            label="Glances on monitors"
            value={p.glanceSync}
            onChange={(v) => act.pref('glanceSync', v)}
            options={choices([
              ['each', 'Each its own'],
              ['synced', 'Synced'],
            ])}
          />
        }
      />
      <SettingLine
        title="Which glances show"
        detail="Order, and which ones show in the pill; holding the pill also edits"
        control={
          <Button size="sm" glyph={g.pencil} onPress={() => act.toast('Hold the pill to edit glances', g.pencil)}>
            Edit
          </Button>
        }
      />
      <SettingLine
        title="Peek at the track on song change"
        control={toggle(p, act, 'peek', 'Peek at the track on song change')}
      />
      <SettingLine
        glyph={g.spotify}
        title="Spotify"
        detail="Show what plays, with its controls"
        control={toggle(p, act, 'spotify', 'Spotify')}
      />
      <SettingLine
        glyph={g.slack}
        title="Slack in Isla's look"
        detail="Messages arrive as Isla notifications"
        control={toggle(p, act, 'slack', "Slack in Isla's look")}
      />
    </Group>
  );
}

export function IslandPage({ st, act, look }) {
  const p = st.prefs;
  return (
    <div style={{ display: 'grid', gap: 12 }}>
      <Behaviour p={p} act={act} look={look} />
      <Glances p={p} act={act} look={look} />
      <Group label="Size and motion" look={look(2)}>
        <SettingLine
          title="Interface size"
          stacked
          control={
            <SegmentedControl
              label="Interface size"
              value={p.ui}
              onChange={(v) => act.pref('ui', v)}
              options={choices(sizes)}
            />
          }
        />
        <SettingLine
          title="Text size"
          stacked
          control={
            <SegmentedControl
              label="Text size"
              value={p.text}
              onChange={(v) => act.pref('text', v)}
              options={choices(sizes)}
            />
          }
        />
        <SettingLine
          title="Notifications"
          control={
            <SegmentedControl
              label="Notification size"
              value={p.notes}
              onChange={(v) => act.pref('notes', v)}
              options={choices([
                ['normal', 'Normal'],
                ['large', 'Large'],
                ['larger', 'Larger'],
              ])}
            />
          }
        />
        <SettingLine
          title="Reduced motion"
          detail="Fades instead of springs, everywhere"
          control={toggle(p, act, 'reduced', 'Reduced motion')}
        />
        <SettingLine
          title="Demo mode"
          detail="Hides names and messages for screenshots"
          control={toggle(p, act, 'demo', 'Demo mode')}
        />
        <SettingLine
          title="Hide music too"
          indent
          off={!p.demo}
          control={
            <Toggle
              checked={p.demoMusic}
              disabled={!p.demo}
              onChange={(v) => act.pref('demoMusic', v)}
              label="Hide music too"
            />
          }
        />
      </Group>
      <GroupNote glyph={g.information}>Appearance, light and dark themes moved to their own page under Look.</GroupNote>
    </div>
  );
}
