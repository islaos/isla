// Kit/CircleButton stories: the six faces in every state, sizes, the level ring and badge, and a live tool row.
import { useState } from 'react';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { Badge } from '../identity/Badge.jsx';
import { CircleButton, circleVariants } from './CircleButton.jsx';

const states = { rest: {}, hover: { hover: true }, pressed: { pressed: true }, focus: { focus: true } };

export default {
  title: 'Kit/CircleButton',
  component: CircleButton,
  parameters: { isla: { end: 1 } },
};

export const Variants = {
  render: () => (
    <Stage>
      {Object.keys(circleVariants).map((variant) => (
        <Group key={variant} title={variant}>
          {Object.entries(states).map(([name, forced]) => (
            <Cell key={name} label={name}>
              <CircleButton glyph={glyphs.bluetooth} label="Bluetooth" variant={variant} forced={forced} />
            </Cell>
          ))}
          <Cell label="disabled">
            <CircleButton glyph={glyphs.bluetooth} label="Bluetooth" variant={variant} disabled />
          </Cell>
        </Group>
      ))}
    </Stage>
  ),
};

export const SizesRingAndBadge = {
  render: () => (
    <Stage>
      <Group title="sizes">
        {[28, 32, 34, 40, 48].map((size) => (
          <Cell key={size} label={`${size}`}>
            <CircleButton glyph={glyphs.settings} label="Settings" size={size} />
          </Cell>
        ))}
      </Group>
      <Group title="level ring and badge">
        <Cell label="volume 0.35">
          <CircleButton glyph={glyphs.volumeLow} label="Volume" variant="default" level={0.35} />
        </Cell>
        <Cell label="volume 0.8">
          <CircleButton glyph={glyphs.volumeHigh} label="Volume" variant="default" level={0.8} />
        </Cell>
        <Cell label="badge">
          <CircleButton
            glyph={glyphs.tray}
            label="Notifications, 4 new"
            variant="quiet"
            badge={<Badge count={4} ring="var(--isla-desk)" />}
          />
        </Cell>
        <Cell label="dot">
          <CircleButton
            glyph={glyphs.grid}
            label="Features, new"
            variant="quiet"
            badge={<Badge dot ring="var(--isla-desk)" />}
          />
        </Cell>
      </Group>
    </Stage>
  ),
};

function Live() {
  const [wifi, setWifi] = useState(true);
  const [bt, setBt] = useState(false);
  const [vol, setVol] = useState(0.6);
  return (
    <Stage width={520}>
      <OnSheet style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
        <CircleButton
          glyph={wifi ? glyphs.wifi : glyphs.wifiOff}
          label="Wi-Fi"
          variant={wifi ? 'on' : 'default'}
          onPress={() => setWifi(!wifi)}
        />
        <CircleButton
          glyph={bt ? glyphs.bluetooth : glyphs.bluetoothOff}
          label="Bluetooth"
          variant={bt ? 'on' : 'default'}
          onPress={() => setBt(!bt)}
        />
        <CircleButton
          glyph={glyphs.volumeHigh}
          label="Volume"
          level={vol}
          onPress={() => setVol(vol >= 1 ? 0.2 : Math.min(1, vol + 0.2))}
        />
        <span style={{ flex: 1 }} />
        <CircleButton glyph={glyphs.search} label="Search apps" variant="quiet" size={32} />
        <CircleButton glyph={glyphs.settings} label="Settings" variant="quiet" size={32} />
        <CircleButton glyph={glyphs.power} label="Power" variant="quiet" size={32} />
      </OnSheet>
      <Hint>
        Wi-Fi and Bluetooth toggle; volume steps its ring by 20% on its spring. Circles sink to 0.92 on press.
      </Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
