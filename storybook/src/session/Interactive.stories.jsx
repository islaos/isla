// Session/Interactive stories: both screens live. Type "isla" and press Return to sign in or unlock; anything else fails.
import { scriptOf } from './data/session-state.js';
import { SessionStory } from './SessionStory.jsx';

export default {
  title: 'Session/Interactive',
  component: SessionStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const keys = 'Type a password and press Return ("isla" works), Esc clears it or steps back, Tab walks the controls.';

export const Greeter = {
  args: {
    script: scriptOf({ mode: 'greeter' }),
    interactive: true,
    caption: `${keys} Power opens the menu; Restart and Shut down count down 10 s.`,
  },
  parameters: { isla: { end: 1 } },
};

export const GreeterManyUsers = {
  args: {
    script: scriptOf({ mode: 'greeter', users: 3 }),
    interactive: true,
    caption: `${keys} Click the name to pick another account.`,
  },
  parameters: { isla: { end: 1 } },
};

export const Lock = {
  args: {
    script: scriptOf({ mode: 'lock', weather: true, hidden: 3, media: true }),
    interactive: true,
    caption: `${keys} Restart and Shut down count down 10 s; Esc cancels.`,
  },
  parameters: { isla: { end: 1 } },
};
