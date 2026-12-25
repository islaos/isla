// Kit/Surface stories: each surface level on the desk and stacked on the sheet as an open island lays them out, and the Scrim over a sheet.
import { useState } from 'react';
import { useHistory } from '../../clock/history.js';
import { Button } from '../buttons/Button.jsx';
import { Cell, Group, Hint, Stage } from '../core/Specimen.jsx';
import { Scrim } from './Scrim.jsx';
import { SectionHead, Sheet, Surface, surfaceLevels } from './Surface.jsx';

export default {
  title: 'Kit/Surface',
  component: Surface,
  parameters: { isla: { end: 1 } },
};

export const Levels = {
  render: () => (
    <Stage>
      <Group title="levels">
        {Object.entries(surfaceLevels).map(([level, l]) => (
          <Cell key={level} label={`${level}, r${l.radius}`}>
            <Surface level={level} style={{ width: 120, height: 72 }} />
          </Cell>
        ))}
      </Group>
      <Group title="stacked: sheet, raised, tile, overlay">
        <Sheet width={380}>
          <SectionHead
            title="Now playing"
            trailing={<span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>Desk speakers</span>}
          />
          <Surface level="raised" style={{ height: 96 }} />
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
            {[0, 1, 2].map((i) => (
              <Surface key={i} level="tile" style={{ height: 48 }} />
            ))}
          </div>
          <Surface level="overlay" style={{ width: 200, height: 80, marginLeft: 'auto', marginTop: -40 }} />
        </Sheet>
      </Group>
    </Stage>
  ),
};

function ScrimStage({ shown, onPress, onOpen }) {
  return (
    <div style={{ position: 'relative', width: 420, height: 260, borderRadius: 34, overflow: 'hidden' }}>
      <Sheet width={420} style={{ height: '100%' }}>
        <SectionHead title="Bluetooth" />
        <Surface level="raised" style={{ height: 120 }} />
        {onOpen ? (
          <Button size="sm" onPress={onOpen}>
            Forget device
          </Button>
        ) : null}
      </Sheet>
      <Scrim shown={shown} onPress={onPress}>
        <Surface level="raisedHigh" padding={16} style={{ position: 'absolute', left: 40, right: 40, top: 70 }}>
          <div style={{ fontSize: 14, fontWeight: 700 }}>Forget this keyboard?</div>
        </Surface>
      </Scrim>
    </div>
  );
}

const script = [
  { at: 0, state: { shown: false } },
  { at: 0.3, state: { shown: true } },
  { at: 1.2, state: { shown: false } },
];

function FlowStory() {
  const { state } = useHistory(script);
  return (
    <Stage width={520}>
      <Hint>The scrim fades in over 200 ms OutCubic and out over 140 ms InQuad (proposed).</Hint>
      <ScrimStage shown={state.shown} />
    </Stage>
  );
}

export const ScrimFlow = { render: () => <FlowStory />, parameters: { isla: { end: 1.6 } } };

function Live() {
  const [shown, setShown] = useState(false);
  return (
    <Stage width={520}>
      <ScrimStage shown={shown} onOpen={() => setShown(true)} onPress={() => setShown(false)} />
      <Hint>Open the dialog, then click the scrim or press Escape to close it.</Hint>
    </Stage>
  );
}

export const ScrimInteractive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
