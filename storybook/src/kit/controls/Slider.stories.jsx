// Kit/Slider stories: values, grabbed, focused and disabled, and live volume and brightness sliders driven by drag and keys.
import { useState } from 'react';
import { Glyph } from '../../pill/content/bits.jsx';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { Slider } from './Slider.jsx';

export default {
  title: 'Kit/Slider',
  component: Slider,
  parameters: { isla: { end: 1 } },
};

export const States = {
  render: () => (
    <Stage>
      <Group title="values">
        {[0, 0.35, 1].map((v) => (
          <Cell key={v} label={`${Math.round(v * 100)}%`}>
            <Slider value={v} label="Volume" width={180} />
          </Cell>
        ))}
      </Group>
      <Group title="states">
        <Cell label="grabbed">
          <Slider value={0.6} label="Volume" width={180} forced={{ pressed: true }} />
        </Cell>
        <Cell label="focus">
          <Slider value={0.6} label="Volume" width={180} forced={{ focus: true }} />
        </Cell>
        <Cell label="disabled">
          <Slider value={0.6} label="Volume" width={180} disabled />
        </Cell>
      </Group>
    </Stage>
  ),
};

function Line({ glyph, label, value, onChange }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
      <Glyph code={glyph} size={18} color="var(--isla-inkDim)" />
      <Slider value={value} onChange={onChange} label={label} width={300} />
      <span
        style={{
          width: 36,
          textAlign: 'right',
          fontSize: 12,
          fontVariantNumeric: 'tabular-nums',
          color: 'var(--isla-inkDim)',
        }}
      >
        {Math.round(value * 100)}%
      </span>
    </div>
  );
}

function Live() {
  const [volume, setVolume] = useState(0.55);
  const [light, setLight] = useState(0.8);
  return (
    <Stage width={520}>
      <OnSheet width={420} style={{ display: 'grid', gap: 12 }}>
        <Line
          glyph={volume === 0 ? glyphs.volumeOff : glyphs.volumeHigh}
          label="Volume"
          value={volume}
          onChange={setVolume}
        />
        <Line glyph={glyphs.brightness} label="Brightness" value={light} onChange={setLight} />
      </OnSheet>
      <Hint>
        Drag anywhere on the track (the thumb grows to 1.25 while held), or Tab in and use the arrows (5%), Page Up and
        Down (10%), Home and End.
      </Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
