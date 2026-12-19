// Kit/SegmentedControl stories: text and glyph options, focus and disabled, a scripted choice to scrub the sliding thumb, and a live one.
import { useState } from 'react';
import { useHistory } from '../../clock/history.js';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, Stage } from '../core/Specimen.jsx';
import { SegmentedControl } from './SegmentedControl.jsx';

export default {
  title: 'Kit/SegmentedControl',
  component: SegmentedControl,
  parameters: { isla: { end: 1 } },
};

const themes = [
  { value: 'auto', label: 'Auto', glyph: glyphs.sync },
  { value: 'light', label: 'Light', glyph: glyphs.brightness },
  { value: 'dark', label: 'Dark', glyph: glyphs.cloudy },
];
const periods = [
  { value: 'day', label: 'Day' },
  { value: 'week', label: 'Week' },
  { value: 'month', label: 'Month' },
];

export const States = {
  render: () => (
    <Stage>
      <Group title="text">
        <Cell label="rest">
          <SegmentedControl options={periods} value="week" label="Calendar range" />
        </Cell>
        <Cell label="focus">
          <SegmentedControl options={periods} value="week" label="Calendar range" forced={{ focus: true }} />
        </Cell>
        <Cell label="disabled">
          <SegmentedControl options={periods} value="week" label="Calendar range" disabled />
        </Cell>
      </Group>
      <Group title="with glyphs">
        <Cell label="rest">
          <SegmentedControl options={themes} value="dark" label="Appearance" />
        </Cell>
      </Group>
    </Stage>
  ),
};

const script = [
  { at: 0, state: { value: 'day' } },
  { at: 0.4, state: { value: 'month' } },
  { at: 1.2, state: { value: 'week' } },
];

function FlowStory() {
  const { state } = useHistory(script);
  return (
    <Stage>
      <Hint>The chosen thumb slides and resizes on a 0.36 s, 0.8 spring (proposed; today it jumps).</Hint>
      <Group>
        <SegmentedControl options={periods} value={state.value} label="Calendar range" />
      </Group>
    </Stage>
  );
}

export const Flow = { render: () => <FlowStory />, parameters: { isla: { end: 1.8 } } };

function Live() {
  const [theme, setTheme] = useState('auto');
  const [range, setRange] = useState('week');
  return (
    <Stage>
      <Group>
        <SegmentedControl options={themes} value={theme} onChange={setTheme} label="Appearance" />
        <SegmentedControl options={periods} value={range} onChange={setRange} label="Calendar range" />
      </Group>
      <Hint>Click an option, or Tab in and use Left and Right.</Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
