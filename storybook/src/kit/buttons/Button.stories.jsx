// Kit/Button stories: every variant and size in rest, hover, pressed, focus and disabled, and a live row to press.
import { useState } from 'react';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { Button, buttonVariants } from './Button.jsx';

const states = {
  rest: {},
  hover: { hover: true },
  pressed: { pressed: true },
  focus: { focus: true },
};

const labels = { primary: 'Install update', secondary: 'Not now', quiet: 'Details', destructive: 'Remove' };

export default {
  title: 'Kit/Button',
  component: Button,
  parameters: { isla: { end: 1 } },
};

export const Variants = {
  render: () => (
    <Stage>
      {Object.keys(buttonVariants).map((variant) => (
        <Group key={variant} title={variant}>
          {Object.entries(states).map(([name, forced]) => (
            <Cell key={name} label={name}>
              <Button variant={variant} forced={forced}>
                {labels[variant]}
              </Button>
            </Cell>
          ))}
          <Cell label="disabled">
            <Button variant={variant} disabled>
              {labels[variant]}
            </Button>
          </Cell>
        </Group>
      ))}
    </Stage>
  ),
};

export const SizesAndGlyphs = {
  render: () => (
    <Stage>
      <Group title="md 36 and sm 32">
        <Cell label="md">
          <Button variant="primary">Save</Button>
        </Cell>
        <Cell label="sm">
          <Button variant="primary" size="sm">
            Save
          </Button>
        </Cell>
        <Cell label="md, glyph">
          <Button variant="secondary" glyph={glyphs.download}>
            Download
          </Button>
        </Cell>
        <Cell label="sm, glyph">
          <Button variant="secondary" size="sm" glyph={glyphs.copy}>
            Copy link
          </Button>
        </Cell>
        <Cell label="trailing glyph">
          <Button variant="quiet" trailing={glyphs.chevronRight}>
            All settings
          </Button>
        </Cell>
      </Group>
    </Stage>
  ),
};

// A dialog footer on the sheet: the press spring, the hover fade and the
// ring on Tab.
function Live() {
  const [count, setCount] = useState(0);
  return (
    <Stage width={520}>
      <OnSheet>
        <div style={{ fontSize: 15, fontWeight: 700 }}>Restart to finish the update?</div>
        <div style={{ fontSize: 13, color: 'var(--isla-inkDim)', marginTop: 4 }}>
          Open windows come back where they were.
        </div>
        <div style={{ display: 'flex', gap: 8, justifyContent: 'flex-end', marginTop: 20 }}>
          <Button variant="quiet" onPress={() => setCount((n) => n + 1)}>
            Later
          </Button>
          <Button variant="primary" glyph={glyphs.reload} onPress={() => setCount((n) => n + 1)}>
            Restart
          </Button>
        </div>
      </OnSheet>
      <Hint>
        Pressed {count} times. Press and hold to feel the spring, release to see it settle; Tab shows the accent ring,
        Enter and Space press.
      </Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
