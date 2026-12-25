// Kit/Badge stories: counts, tones, the dot and the 99+ cap, a scripted run of new messages to scrub the bump, and a live counter.
import { useState } from 'react';
import { useHistory } from '../../clock/history.js';
import { Button } from '../buttons/Button.jsx';
import { CircleButton } from '../buttons/CircleButton.jsx';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, Stage } from '../core/Specimen.jsx';
import { Badge, badgeTones } from './Badge.jsx';

export default {
  title: 'Kit/Badge',
  component: Badge,
  parameters: { isla: { end: 1 } },
};

export const Counts = {
  render: () => (
    <Stage>
      {Object.keys(badgeTones).map((tone) => (
        <Group key={tone} title={tone}>
          {[1, 7, 24, 140].map((n) => (
            <Cell key={n} label={String(n)}>
              <Badge count={n} tone={tone} ring="var(--isla-desk)" />
            </Cell>
          ))}
          <Cell label="dot">
            <Badge dot tone={tone} ring="var(--isla-desk)" />
          </Cell>
        </Group>
      ))}
    </Stage>
  ),
};

// Messages land at 0.3, 0.9 and 1.0 s; reading them at 1.8 s clears it.
const script = [
  { at: 0, state: { count: 0 } },
  { at: 0.3, state: { count: 1 } },
  { at: 0.9, state: { count: 2 } },
  { at: 1.0, state: { count: 5 } },
  { at: 1.8, state: { count: 0 } },
];

function FlowStory() {
  const { state } = useHistory(script);
  return (
    <Stage>
      <Hint>
        Each rise bumps the badge to 1.22 and back over 320 ms, timed from the last rise; clearing just removes it.
      </Hint>
      <Group>
        <CircleButton
          glyph={glyphs.send}
          label={`Chat, ${state.count} unread`}
          variant="quiet"
          badge={<Badge count={state.count} ring="var(--isla-desk)" />}
        />
      </Group>
    </Stage>
  );
}

export const Flow = { render: () => <FlowStory />, parameters: { isla: { end: 2.2 } } };

function Live() {
  const [count, setCount] = useState(3);
  return (
    <Stage>
      <Group>
        <CircleButton
          glyph={glyphs.mail}
          label={`Mail, ${count} unread`}
          variant="quiet"
          badge={<Badge count={count} ring="var(--isla-desk)" />}
        />
        <Button size="sm" onPress={() => setCount(count + 1)}>
          New message
        </Button>
        <Button size="sm" variant="quiet" onPress={() => setCount(0)}>
          Mark all read
        </Button>
      </Group>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
