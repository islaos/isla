// Kit/Tooltip stories: the bubble with and without a key hint, and a live tool row where the tip waits 300 ms then slides between neighbours.
import { CircleButton } from '../buttons/CircleButton.jsx';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { HoverTip, Tooltip, useHoverTip } from './Tooltip.jsx';

export default {
  title: 'Kit/Tooltip',
  component: Tooltip,
  parameters: { isla: { end: 1 } },
};

export const Bubble = {
  parameters: { isla: { end: 1, timeline: false } },
  render: () => (
    <Stage>
      <Group>
        <Cell label="title">
          <Tooltip title="Power" />
        </Cell>
        <Cell label="title and keys">
          <Tooltip title="Settings" hint="Super+Shift+," />
        </Cell>
        <Cell label="long keys">
          <Tooltip title="Search apps" hint="Super, Super twice: panel" />
        </Cell>
      </Group>
    </Stage>
  ),
};

// PanelTools.qml's row and its key bindings.
const tools = [
  { id: 'capture', glyph: glyphs.capture, title: 'Capture', hint: 'Print' },
  { id: 'search', glyph: glyphs.search, title: 'Search apps', hint: 'Super' },
  { id: 'features', glyph: glyphs.grid, title: 'Features', hint: 'Super+/' },
  { id: 'settings', glyph: glyphs.settings, title: 'Settings', hint: 'Super+Shift+,' },
  { id: 'power', glyph: glyphs.power, title: 'Power' },
];

function Live() {
  const tip = useHoverTip();
  return (
    <Stage width={520}>
      <OnSheet width={420} style={{ paddingTop: 56 }}>
        <div ref={tip.group} style={{ position: 'relative', display: 'flex', gap: 4, justifyContent: 'flex-end' }}>
          {tools.map((t) => (
            <CircleButton
              key={t.id}
              glyph={t.glyph}
              label={t.title}
              variant="quiet"
              size={32}
              {...tip.bind(t.id, { title: t.title, hint: t.hint })}
              onPress={tip.hide}
            />
          ))}
          <HoverTip tip={tip.tip} shown={tip.shown} />
        </div>
      </OnSheet>
      <Hint>
        Hover a tool: the first tip waits 300 ms, then moving to a neighbour slides it over at once (160 ms). Tab to a
        tool to show it from the keyboard.
      </Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
