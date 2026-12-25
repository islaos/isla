// Shell/Buttons stories: every button layout the shell uses (status, media, history, app header, launcher chips, tools) at its real size and spacing, and the click effect on each, scripted and live.
import { useHistory } from '../../clock/history.js';
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../../kit/core/Specimen.jsx';
import { pressScale } from '../../kit/core/use-press.js';
import { shellBase } from '../data/shell-state.js';
import { sectionWidth } from './hub-layout.js';
import { AppGrid } from './parts/AppGrid.jsx';
import { Tools } from './parts/Tools.jsx';

// [label, sizes and gap, buttons [key, glyph, label, size, variant, extra]]
const layouts = [
  [
    'Status: 40 circles 8 apart (StatusButtons.qml:27)',
    8,
    [
      ['wifi', glyphs.wifi, 'Network', 40, 'on'],
      ['vol', glyphs.volumeMedium, 'Volume', 40, 'default', { level: 0.62 }],
      ['bt', glyphs.bluetooth, 'Bluetooth', 40, 'on'],
    ],
  ],
  [
    'Media: 34 quiet, 40 solid, 34 quiet, 2 apart (MediaCard)',
    2,
    [
      ['prev', glyphs.previous, 'Previous', 34, 'quiet'],
      ['play', glyphs.pause, 'Pause', 40, 'solid'],
      ['next', glyphs.next, 'Next', 34, 'quiet'],
    ],
  ],
  [
    'History head: 30 quiet, 4 apart (proposed)',
    4,
    [
      ['more', glyphs.expand, 'Show more', 30, 'quiet'],
      ['dnd', glyphs.bellOff, 'Do not disturb', 30, 'toggled'],
      ['clear', glyphs.clearAll, 'Clear all', 30, 'quiet'],
    ],
  ],
  [
    'App header: 34 quiet, 4 apart (proposed)',
    4,
    [
      ['new', glyphs.plus, 'New', 34, 'quiet'],
      ['close', glyphs.close, 'Back to the hub', 34, 'quiet'],
    ],
  ],
  [
    'Launcher modes: 32, the active one toggled (ModeChip.qml)',
    4,
    [
      ['calc', glyphs.calculator, 'Calculator', 32, 'toggled'],
      ['emoji', glyphs.emoticon, 'Emoji', 32, 'quiet'],
      ['clip', glyphs.clipboard, 'Clipboard', 32, 'quiet'],
    ],
  ],
];

function LayoutRows({ pressed, onPress }) {
  return layouts.map(([title, gap, buttons]) => (
    <Group key={title} title={title} gap={gap}>
      {buttons.map(([key, glyph, label, size, variant, extra]) => (
        <CircleButton
          key={key}
          glyph={glyph}
          label={label}
          size={size}
          variant={variant}
          {...extra}
          forced={pressed === key ? { press: true, hover: true } : undefined}
          onPress={() => onPress?.(key)}
        />
      ))}
    </Group>
  ));
}

function ButtonsStory({ script, live = false, caption }) {
  const { state, send } = useHistory(script);
  const press = live ? (key) => send({ last: key }) : undefined;
  return (
    <Stage width={520} gap={20}>
      <OnSheet width={sectionWidth + 32} style={{ display: 'grid', gap: 20 }}>
        <LayoutRows pressed={state.pressed} onPress={press} />
        <Group title="Apps: 32 circles 8 apart on a raised pill (AppGrid.qml)">
          <AppGrid apps={shellBase.apps} width={sectionWidth} onOpen={(app) => press?.(app.id)} />
        </Group>
        <Group title="Tray pill and tools: 30 in the pill, 32 tools 4 apart (TrayRow, PanelTools)">
          <Tools tray={shellBase.tray} width={sectionWidth} onTray={(t) => press?.(t.id)} onTool={press} />
        </Group>
      </OnSheet>
      <Group title="Click effect: the press scale per footprint">
        {Object.entries(pressScale)
          .filter(([k]) => k !== 'none')
          .map(([k, v]) => (
            <Cell key={k} label={`${k} ${v}`}>
              <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>
                {Math.round((1 - v) * 1000) / 10}% smaller
              </span>
            </Cell>
          ))}
      </Group>
      {caption ? (
        <Hint>
          {caption}
          {state.last ? ` Last pressed: ${state.last}.` : ''}
        </Hint>
      ) : null}
    </Stage>
  );
}

export default {
  title: 'Shell/Buttons',
  component: ButtonsStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, live: { table: { disable: true } } },
};

export const Layouts = {
  args: { script: [{ at: 0, state: {} }], caption: 'Each layout at its real size and spacing, on the sheet.' },
};

const presses = ['wifi', 'vol', 'play', 'dnd', 'close', 'calc'];

// Each button pressed for 160 ms in turn: the scale dips on the press
// spring and the hover fill shows under it.
export const ClickEffect = {
  args: {
    script: [
      { at: 0, state: { pressed: null } },
      ...presses.flatMap((key, i) => [
        { at: 0.4 + i * 0.6, state: { pressed: key } },
        { at: 0.56 + i * 0.6, state: { pressed: null } },
      ]),
    ],
    caption: 'Each button pressed and released in turn. Scrub to see the dip and the settle.',
  },
  parameters: { isla: { end: 4.2 } },
};

export const Interactive = {
  args: {
    script: [{ at: 0, state: {} }],
    live: true,
    caption: 'Press, hold and release any button; Tab and Space work too.',
  },
};
