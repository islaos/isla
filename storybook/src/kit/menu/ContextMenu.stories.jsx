// Kit/ContextMenu stories: the panel's anatomy (lit, danger, checked, header, submenu, disabled), placement at the edges, a scripted open and close, and a live right click board.
import { useState } from 'react';
import { useHistory } from '../../clock/history.js';
import { glyphs } from '../core/glyphs.js';
import { Group, Hint, Stage } from '../core/Specimen.jsx';
import { ContextMenu, useContextMenu } from './ContextMenu.jsx';
import { MenuPanel } from './MenuPanel.jsx';
import { panelHeight } from './menu-model.js';

export default {
  title: 'Kit/ContextMenu',
  component: ContextMenu,
  parameters: { isla: { end: 1 } },
};

const moveTo = [
  { text: 'Workspace 1', glyph: glyphs.monitor },
  { text: 'Workspace 2', glyph: glyphs.monitor },
  { text: 'New workspace', glyph: glyphs.plus },
];

const fileItems = [
  { text: 'Open', glyph: glyphs.openInNew, shortcut: 'Enter' },
  {
    text: 'Open with',
    glyph: glyphs.grid,
    sub: [
      { text: 'Notes', glyph: glyphs.noteText },
      { text: 'Viewer', glyph: glyphs.image },
    ],
  },
  { separator: true },
  { text: 'Copy', glyph: glyphs.copy, shortcut: 'Ctrl+C' },
  { text: 'Copy link', glyph: glyphs.link, enabled: false },
  { text: 'Move to', glyph: glyphs.folder, sub: moveTo },
  { separator: true },
  { text: 'Move to trash', glyph: glyphs.trash, shortcut: 'Del', danger: true },
];

const viewItems = [
  { header: 'Sort by' },
  { text: 'Name', checked: true },
  { text: 'Date modified', checked: false },
  { text: 'Size', checked: false },
  { separator: true },
  { text: 'Show hidden files', checked: false, shortcut: 'Ctrl+H' },
];

const panel = (items, lit, left) => (
  <MenuPanel
    items={items}
    lit={lit}
    idBase={`a${left}`}
    label="Actions"
    onLight={() => {}}
    onTrigger={() => {}}
    style={{ position: 'relative', left: 0 }}
  />
);

export const Anatomy = {
  parameters: { isla: { end: 1, timeline: false } },
  render: () => (
    <Stage width={820}>
      <Group title="lit row, disabled, submenu chevron, danger" align="flex-start">
        {panel(fileItems, 0, 0)}
        {panel(fileItems, 7, 1)}
        <div style={{ position: 'relative', width: 236 + 232, height: panelHeight(fileItems) }}>
          {panel(fileItems, 5, 2)}
          <MenuPanel
            items={moveTo}
            lit={1}
            idBase="sub"
            label="Move to"
            onLight={() => {}}
            onTrigger={() => {}}
            style={{ left: 232, top: 6 + 32 * 4 + 9 - 6 }}
          />
        </div>
      </Group>
      <Group title="header and checked items" align="flex-start">
        {panel(viewItems, 2, 3)}
      </Group>
    </Stage>
  ),
};

// The pointer presses at 0.3 s near the bottom right, so the menu flips
// up and grows from its bottom left corner; it closes at 1.5 s.
const script = [
  { at: 0, state: { open: false } },
  { at: 0.3, state: { open: true } },
  { at: 1.5, state: { open: false } },
];

function FlowStory() {
  const { state } = useHistory(script);
  return (
    <Stage width={720}>
      <Hint>
        Opens on a 0.3 s, 0.86 spring from 0.96 at the corner nearest the pointer with a 120 ms fade; closes with an 80
        ms fade and no scale.
      </Hint>
      <div style={{ position: 'relative', height: 420, borderRadius: 22, background: 'var(--isla-sheet)' }}>
        <span
          style={{
            position: 'absolute',
            left: 520,
            top: 340,
            width: 8,
            height: 8,
            margin: -4,
            borderRadius: 4,
            background: 'var(--isla-accent)',
          }}
        />
        <ContextMenu open={state.open} x={520} y={340} bounds={{ width: 672, height: 420 }} items={fileItems} />
      </div>
    </Stage>
  );
}

export const Flow = { render: () => <FlowStory />, parameters: { isla: { end: 2 } } };

const tiles = ['Budget.ods', 'Trip notes.md', 'Poster.png', 'Invoice 0412.pdf'];

function Live() {
  const { stage, menu, openAt, close, menuKeys } = useContextMenu();
  const [last, setLast] = useState('Right click a file, or focus one and press Shift+F10.');
  return (
    <Stage width={720}>
      <div
        ref={stage}
        style={{
          position: 'relative',
          height: 420,
          borderRadius: 22,
          background: 'var(--isla-sheet)',
          padding: 24,
          boxSizing: 'border-box',
          display: 'flex',
          gap: 12,
          flexWrap: 'wrap',
          alignContent: 'flex-start',
        }}
      >
        {tiles.map((name) => (
          <button
            key={name}
            type="button"
            onContextMenu={(e) => openAt(e, fileItems, { file: name })}
            onKeyDown={menuKeys(fileItems)}
            style={{
              width: 140,
              height: 96,
              borderRadius: 16,
              border: 0,
              background: 'var(--isla-raised)',
              color: 'var(--isla-ink)',
              font: 'inherit',
              fontSize: 13,
              cursor: 'default',
            }}
          >
            {name}
          </button>
        ))}
        <ContextMenu
          {...menu}
          onClose={close}
          onTrigger={(item) => setLast(`${item.text}: ${menu.file}`)}
          label={menu.file}
        />
      </div>
      <Hint>{last} Arrows, Right and Left through submenus, Enter, Escape and typeahead all work.</Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
