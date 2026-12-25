// Kit/Press stories: the one press effect every control shares, its scale per footprint, a scripted press and release to scrub, and a live board.
import { useHistory } from '../../clock/history.js';
import { Button } from '../buttons/Button.jsx';
import { CircleButton } from '../buttons/CircleButton.jsx';
import { Row } from '../rows/Row.jsx';
import { glyphs } from './glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from './Specimen.jsx';
import { pressScale } from './use-press.js';

export default {
  title: 'Kit/Press',
  parameters: { isla: { end: 2 } },
};

function Board({ forced }) {
  return (
    <OnSheet width={420} style={{ display: 'grid', gap: 16 }}>
      <Group title="circle 0.92, capsule 0.96">
        <Cell label="circle">
          <CircleButton glyph={glyphs.play} label="Play" variant="solid" forced={forced} />
        </Cell>
        <Cell label="quiet circle">
          <CircleButton glyph={glyphs.settings} label="Settings" variant="quiet" size={32} forced={forced} />
        </Cell>
        <Cell label="capsule">
          <Button variant="primary" forced={forced}>
            Connect
          </Button>
        </Cell>
      </Group>
      <Group title="row 0.985">
        <div style={{ width: '100%' }}>
          <Row
            title="Night light"
            detail="On until 07:00"
            glyph={glyphs.brightness}
            forced={forced}
            onPress={() => {}}
          />
        </div>
      </Group>
    </OnSheet>
  );
}

export const Scales = {
  render: () => (
    <Stage width={560}>
      <Hint>
        Press scale by footprint (proposed):{' '}
        {Object.entries(pressScale)
          .map(([k, v]) => `${k} ${v}`)
          .join(', ')}
        . Shown here pressed and held.
      </Hint>
      <Board forced={{ pressed: true }} />
    </Stage>
  ),
};

// Pressed at 0.4 s, released at 0.75 s: scrub the timeline to see the
// spring sink, then overshoot past 1 on release and settle.
const script = [
  { at: 0, state: { pressed: false, hover: true } },
  { at: 0.4, state: { pressed: true } },
  { at: 0.75, state: { pressed: false } },
  { at: 1.4, state: { hover: false } },
];

function FlowStory() {
  const { state } = useHistory(script);
  return (
    <Stage width={560}>
      <Hint>
        Hover fades in over 140 ms, the press layer lands instantly and the scale rides a 0.2 s, 0.62 spring, so a quick
        tap still reads and the release bounces back.
      </Hint>
      <Board forced={{ pressed: state.pressed, hover: state.hover }} />
    </Stage>
  );
}

export const Flow = { render: () => <FlowStory /> };

export const Interactive = {
  render: () => (
    <Stage width={560}>
      <Hint>Hover, press and hold, drag off to cancel, or Tab to a control and hold Space.</Hint>
      <Board forced={{}} />
    </Stage>
  ),
};
