// Settings/Interactive stories: the settings screens live, from rest, from the Control center, and from inside the app.
import { scriptOf } from './data/settings-state.js';
import { SettingsStory } from './flows/SettingsStory.jsx';

export default {
  title: 'Settings/Interactive',
  component: SettingsStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const FromRest = {
  args: {
    script: scriptOf({}),
    interactive: true,
    caption:
      'Click the island (or focus it: Enter opens Settings, C the Control center). Right click a sidebar tab or a tile; Esc steps back. Lantern Cafe takes lantern-42.',
  },
  parameters: { isla: { end: 1 } },
};

export const ControlCenter = {
  args: {
    script: scriptOf({ view: 'control' }),
    interactive: true,
    caption:
      'Toggle tiles, drag the sliders, open a page from a chevron. Network: Lantern Cafe takes lantern-42. Bluetooth: Scan, then Pair.',
  },
  parameters: { isla: { end: 1 } },
};

export const SettingsApp = {
  args: {
    script: scriptOf({ view: 'settings', page: 'island' }),
    interactive: true,
    caption: 'Every page live. Up and Down in the sidebar, Ctrl+Tab from anywhere, right click a tab for its menu.',
  },
  parameters: { isla: { end: 1 } },
};
