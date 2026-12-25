// Kit/AppIcon stories: tile and mono faces, sizes, the running dot and a badge.
import { Cell, Group, Stage } from '../core/Specimen.jsx';
import { Badge } from './Badge.jsx';
import { AppIcon } from './AppIcon.jsx';
import { apps } from './fixtures.js';

export default {
  title: 'Kit/AppIcon',
  component: AppIcon,
  parameters: { isla: { end: 1, timeline: false } },
};

export const Faces = {
  render: () => (
    <Stage>
      <Group title="tile (launcher, app header)">
        {apps.map((app) => (
          <Cell key={app.id} label={app.name}>
            <AppIcon app={app} size={36} />
          </Cell>
        ))}
      </Group>
      <Group title="mono (the hub's app grid)">
        {apps.map((app) => (
          <Cell key={app.id} label={app.name}>
            <AppIcon app={app} size={20} variant="mono" />
          </Cell>
        ))}
      </Group>
      <Group title="sizes">
        {[20, 28, 36, 48, 64].map((size) => (
          <Cell key={size} label={`${size}`}>
            <AppIcon app={apps[1]} size={size} />
          </Cell>
        ))}
      </Group>
      <Group title="running and badge">
        <Cell label="running">
          <AppIcon app={apps[0]} size={28} running />
        </Cell>
        <Cell label="badge">
          <AppIcon app={apps[3]} size={28} badge={<Badge count={3} ring="var(--isla-desk)" />} />
        </Cell>
        <Cell label="mono, both">
          <AppIcon
            app={apps[4]}
            size={20}
            variant="mono"
            running
            badge={<Badge count={12} ring="var(--isla-desk)" />}
          />
        </Cell>
      </Group>
    </Stage>
  ),
};
