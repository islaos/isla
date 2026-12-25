// Installer/Flow: the clickable installer end to end, with the scenarios that go wrong.
import { InstallerStory } from '../InstallerStory.jsx';

export default {
  title: 'Installer/Flow',
  component: InstallerStory,
  argTypes: {
    scenario: { control: 'select', options: ['normal', 'small-disk', 'install-fails'] },
    phase: { table: { disable: true } },
    initial: { table: { disable: true } },
  },
  parameters: { isla: { timeline: false } },
};

export const Interactive = {
  args: {
    phase: 'welcome',
    scenario: 'normal',
    caption:
      'Choose Install islaOS and go through every step. Enter is Next, Escape is Back, Up and Down move lists. The scenario control rehearses the failures; the Wi-Fi password is lantern-42.',
  },
};
