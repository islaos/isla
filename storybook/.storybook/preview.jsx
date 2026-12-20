// Wraps every story in Isla's theme and the story clock, with the theme in the toolbar and a frozen instant in the URL (`globals=islaTime:0.4`).
import { useEffect } from 'react';
import { clock } from '../src/clock/clock.js';
import { Timeline } from '../src/clock/Timeline.jsx';
import { IslaTheme } from '../src/theme/IslaTheme.jsx';
import '../src/theme/scrollbar.css';

function Frame(Story, context) {
  const frozen = context.globals.islaTime;
  const frozenAt = frozen === undefined || frozen === '' ? null : Number(frozen);
  const end = context.parameters.isla?.end ?? 2;
  useEffect(() => clock.reset(frozenAt, end), [context.id, frozenAt, end]);
  return (
    <div style={{ display: 'flex', flexDirection: 'column', minHeight: '100vh' }}>
      <IslaTheme variant={context.globals.islaTheme ?? 'dark'}>
        <Story />
      </IslaTheme>
      {context.parameters.isla?.timeline === false ? null : <Timeline end={end} />}
    </div>
  );
}

export default {
  decorators: [Frame],
  parameters: {
    layout: 'fullscreen',
    controls: { expanded: true },
  },
  globalTypes: {
    islaTheme: {
      description: 'Isla theme',
      toolbar: {
        title: 'Theme',
        icon: 'mirror',
        items: [
          { value: 'dark', title: 'Dark' },
          { value: 'light', title: 'Light' },
        ],
        dynamicTitle: true,
      },
    },
    islaTime: { description: 'Story time frozen at this many seconds' },
  },
  initialGlobals: { islaTheme: 'dark' },
};
