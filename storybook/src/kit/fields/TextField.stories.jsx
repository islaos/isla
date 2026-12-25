// Kit/TextField stories: both sizes empty, filled, focused, with an error and disabled, the search field, and live fields.
import { useState } from 'react';
import { glyphs } from '../core/glyphs.js';
import { Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { SearchField, TextField } from './TextField.jsx';

export default {
  title: 'Kit/TextField',
  component: TextField,
  parameters: { isla: { end: 1 } },
};

const col = { display: 'grid', gap: 12, width: '100%' };

export const States = {
  render: () => (
    <Stage width={560}>
      <OnSheet width={460}>
        <Group title="lg, 48 (the launcher)">
          <div style={col}>
            <SearchField size="lg" value="" placeholder="Search apps and settings" label="Search" />
            <SearchField size="lg" value="cal" label="Search" forced={{ focus: true }} />
          </div>
        </Group>
      </OnSheet>
      <OnSheet width={460}>
        <Group title="md, 36">
          <div style={col}>
            <TextField value="" placeholder="Network name" label="Network name" glyph={glyphs.wifi} />
            <TextField value="Studio 5G" label="Network name" glyph={glyphs.wifi} forced={{ focus: true }} />
            <TextField value="hunter" label="Password" glyph={glyphs.lock} error="At least 8 characters" />
            <TextField value="Managed by your organisation" label="Proxy" glyph={glyphs.web} disabled />
          </div>
        </Group>
      </OnSheet>
    </Stage>
  ),
};

function Live() {
  const [query, setQuery] = useState('');
  const [name, setName] = useState('');
  const error = name && name.trim().length < 3 ? 'Use at least 3 characters' : undefined;
  return (
    <Stage width={560}>
      <OnSheet width={460} style={{ display: 'grid', gap: 12 }}>
        <SearchField
          size="lg"
          value={query}
          onChange={setQuery}
          placeholder="Search apps and settings"
          label="Search"
        />
        <TextField
          value={name}
          onChange={setName}
          placeholder="Device name"
          label="Device name"
          glyph={glyphs.monitor}
          clearable
          error={error}
        />
      </OnSheet>
      <Hint>
        Type to see the clear button; Escape clears the search first. The device name shows an error under 3 characters.
      </Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
