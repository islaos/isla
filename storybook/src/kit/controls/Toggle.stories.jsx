// Kit/Toggle stories: off and on in every state, a scripted flip to scrub the knob and the fade, and live switches in setting rows.
import { useState } from 'react';
import { useHistory } from '../../clock/history.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { Row } from '../rows/Row.jsx';
import { Toggle } from './Toggle.jsx';

export default {
  title: 'Kit/Toggle',
  component: Toggle,
  parameters: { isla: { end: 1 } },
};

const states = { rest: {}, hover: { hover: true }, pressed: { pressed: true }, focus: { focus: true } };

export const States = {
  render: () => (
    <Stage>
      {[false, true].map((on) => (
        <Group key={String(on)} title={on ? 'on' : 'off'}>
          {Object.entries(states).map(([name, forced]) => (
            <Cell key={name} label={name}>
              <Toggle checked={on} label={`Example ${name}`} forced={forced} />
            </Cell>
          ))}
          <Cell label="disabled">
            <Toggle checked={on} label="Example disabled" disabled />
          </Cell>
        </Group>
      ))}
    </Stage>
  ),
};

// Flips on at 0.3 s and off at 1.1 s, with a press held 0.2 s before each.
const script = [
  { at: 0, state: { on: false, pressed: false } },
  { at: 0.1, state: { pressed: true } },
  { at: 0.3, state: { on: true, pressed: false } },
  { at: 0.9, state: { pressed: true } },
  { at: 1.1, state: { on: false, pressed: false } },
];

function FlowStory() {
  const { state } = useHistory(script);
  return (
    <Stage>
      <Hint>
        The knob widens by 4 px while held (proposed), then slides 14 px over 200 ms OutCubic as the accent fades in
        under it.
      </Hint>
      <Group>
        <div style={{ transform: 'scale(2.5)', transformOrigin: 'left center', padding: '20px 0' }}>
          <Toggle checked={state.on} label="Night light" forced={{ pressed: state.pressed }} />
        </div>
      </Group>
    </Stage>
  );
}

export const Flow = { render: () => <FlowStory />, parameters: { isla: { end: 1.6 } } };

function Live() {
  const [prefs, setPrefs] = useState({ night: true, dnd: false, sounds: true });
  const set = (key) => (value) => setPrefs({ ...prefs, [key]: value });
  return (
    <Stage width={520}>
      <OnSheet width={420}>
        <Row
          density="setting"
          title="Night light"
          detail="Warmer colours after sunset"
          trailing={<Toggle checked={prefs.night} onChange={set('night')} label="Night light" />}
        />
        <Row
          density="setting"
          title="Do not disturb"
          detail="Banners wait in the history"
          trailing={<Toggle checked={prefs.dnd} onChange={set('dnd')} label="Do not disturb" />}
        />
        <Row
          density="setting"
          title="Sounds"
          trailing={<Toggle checked={prefs.sounds} onChange={set('sounds')} label="Sounds" />}
        />
      </OnSheet>
      <Hint>Click or Tab to a switch and press Space.</Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
