// Kit/Tabs stories: the vertical sidebar and the horizontal capsules with counts and a focused item, and a live sidebar with a page beside it.
import { useState } from 'react';
import { glyphs } from '../core/glyphs.js';
import { Cell, Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { Tabs } from './Tabs.jsx';

export default {
  title: 'Kit/Tabs',
  component: Tabs,
  parameters: { isla: { end: 1 } },
};

const sections = [
  { id: 'network', label: 'Network', glyph: glyphs.wifi },
  { id: 'bluetooth', label: 'Bluetooth', glyph: glyphs.bluetooth },
  { id: 'sound', label: 'Sound', glyph: glyphs.volumeHigh },
  { id: 'display', label: 'Display', glyph: glyphs.monitor },
  { id: 'notifications', label: 'Notifications', glyph: glyphs.tray, count: 3 },
];
const views = [
  { id: 'all', label: 'All', count: 12 },
  { id: 'unread', label: 'Unread', count: 4 },
  { id: 'mentions', label: 'Mentions' },
];

export const States = {
  render: () => (
    <Stage>
      <Group title="vertical (sidebar)" align="flex-start">
        <Cell label="Sound current">
          <OnSheet width={220} padding={8}>
            <Tabs items={sections} value="sound" label="Settings sections" />
          </OnSheet>
        </Cell>
        <Cell label="focus on Display">
          <OnSheet width={220} padding={8}>
            <Tabs items={sections} value="sound" label="Settings sections" forced={{ focus: 'display' }} />
          </OnSheet>
        </Cell>
      </Group>
      <Group title="horizontal">
        <Cell label="Unread current">
          <Tabs items={views} value="unread" orientation="horizontal" label="Inbox views" />
        </Cell>
      </Group>
    </Stage>
  ),
};

function Live() {
  const [section, setSection] = useState('network');
  const [view, setView] = useState('all');
  const current = sections.find((s) => s.id === section);
  return (
    <Stage>
      <OnSheet width={640} padding={8} style={{ display: 'flex', gap: 12 }}>
        <div style={{ width: 200 }}>
          <Tabs items={sections} value={section} onChange={setSection} label="Settings sections" />
        </div>
        <div
          role="tabpanel"
          aria-label={current.label}
          style={{ flex: 1, padding: '8px 8px 16px', display: 'grid', gap: 12, alignContent: 'start' }}
        >
          <div style={{ fontSize: 17, fontWeight: 700 }}>{current.label}</div>
          <Tabs items={views} value={view} onChange={setView} orientation="horizontal" label="Views" />
        </div>
      </OnSheet>
      <Hint>Tab into the sidebar; Up and Down (or Left and Right in the row) move, Home and End jump.</Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
