// Installer/Boot stories: the choice after the medium boots, and the live desktop with its two ways back to the installer.
import { InstallerStory } from '../InstallerStory.jsx';

export default {
  title: 'Installer/Boot',
  component: InstallerStory,
  parameters: { isla: { timeline: false } },
};

export const Welcome = {
  args: {
    phase: 'welcome',
    caption:
      'Try islaOS runs the live desktop and writes nothing. Install islaOS starts the installer. Left and Right choose, Enter goes.',
  },
};

export const LiveDesktop = {
  name: 'Live desktop',
  args: { phase: 'live', caption: 'The live session. A card stays pinned in the corner until it is put away.' },
};

export const LiveLauncher = {
  name: 'Live desktop, launcher',
  args: {
    phase: 'live',
    openLauncher: true,
    caption: 'Install islaOS is the first launcher result, so it is one key away from the live desktop.',
  },
};
