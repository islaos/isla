// Kit/Row stories: the three densities, each state (selected with its hint, marked, danger, disabled), and a list walked with the arrow keys.
import { useState } from 'react';
import { glyphs } from '../core/glyphs.js';
import { Group, Hint, OnSheet, Stage } from '../core/Specimen.jsx';
import { Toggle } from '../controls/Toggle.jsx';
import { AppIcon } from '../identity/AppIcon.jsx';
import { Row } from './Row.jsx';

export default {
  title: 'Kit/Row',
  component: Row,
  parameters: { isla: { end: 1 } },
};

const app = (name, glyph, tone) => ({ name, glyph, tone });
const apps = [
  app('Files', glyphs.folder, 0),
  app('Calendar', glyphs.calendarToday, 3),
  app('Notes', glyphs.noteText, 2),
  app('Terminal', glyphs.keyboard, 1),
];

export const States = {
  render: () => (
    <Stage width={560}>
      <OnSheet width={420}>
        <Group title="list, 52">
          <div style={{ width: '100%', display: 'grid' }}>
            <Row title="Files" detail="Home folder" leading={<AppIcon app={apps[0]} size={28} />} />
            <Row
              title="Calendar"
              detail="2 events today"
              leading={<AppIcon app={apps[1]} size={28} />}
              selected
              hint="Switch to"
              marked
            />
            <Row
              title="Notes"
              detail="Hover"
              leading={<AppIcon app={apps[2]} size={28} />}
              forced={{ hover: true }}
              onPress={() => {}}
            />
            <Row
              title="Terminal"
              detail="Keyboard focus"
              leading={<AppIcon app={apps[3]} size={28} />}
              forced={{ focus: true }}
              onPress={() => {}}
            />
            <Row title="Remove device" detail="Forget this keyboard" glyph={glyphs.trash} danger onPress={() => {}} />
            <Row title="Sync now" detail="Offline" glyph={glyphs.sync} disabled onPress={() => {}} />
          </div>
        </Group>
      </OnSheet>
      <OnSheet width={420}>
        <Group title="setting, 48 and compact, 40">
          <div style={{ width: '100%', display: 'grid' }}>
            <Row
              density="setting"
              title="Night light"
              detail="Warmer colours after sunset"
              trailing={<Toggle checked label="Night light" />}
            />
            <Row
              density="setting"
              title="Do not disturb"
              trailing={<Toggle checked={false} label="Do not disturb" />}
            />
            <Row
              density="compact"
              title="Downloads"
              glyph={glyphs.download}
              trailing={<span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>3</span>}
            />
            <Row density="compact" title="Pictures" glyph={glyphs.image} />
          </div>
        </Group>
      </OnSheet>
    </Stage>
  ),
};

function Live() {
  const [lit, setLit] = useState(0);
  const [opened, setOpened] = useState(null);
  const onKeyDown = (e) => {
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault();
      setLit((i) => (i + (e.key === 'ArrowDown' ? 1 : apps.length - 1)) % apps.length);
    }
    if (e.key === 'Enter') setOpened(apps[lit].name);
  };
  return (
    <Stage width={560}>
      <OnSheet width={420}>
        <div
          role="listbox"
          tabIndex={0}
          aria-label="Apps"
          aria-activedescendant={`row-${lit}`}
          onKeyDown={onKeyDown}
          style={{ display: 'grid', outline: 'none' }}
        >
          {apps.map((a, i) => (
            <Row
              key={a.name}
              id={`row-${i}`}
              role="option"
              aria-selected={i === lit}
              title={a.name}
              detail={i === 1 ? 'Open in workspace 2' : 'App'}
              leading={<AppIcon app={a} size={28} />}
              selected={i === lit}
              marked={i === 1}
              hint={i === 1 ? 'Switch to' : 'Open'}
              onPointerMove={() => setLit(i)}
              onClick={() => setOpened(a.name)}
            />
          ))}
        </div>
      </OnSheet>
      <Hint>
        {opened
          ? `Opened ${opened}.`
          : 'Click the list, then Up and Down move the lit row and Enter opens it; the pointer lights rows too.'}
      </Hint>
    </Stage>
  );
}

export const Interactive = { render: () => <Live />, parameters: { isla: { end: 2 } } };
