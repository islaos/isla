// Shell/Launch stories: an app opening from its hub tile into the island, the icon flying ahead of the island's morph, each app's open page, and the way back.
import { ShellStory, scriptOf, still } from '../flows/ShellStory.jsx';
import { launch } from '../flows/shell-actions.js';

export default {
  title: 'Shell/Launch',
  component: ShellStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const Notes = still(
  launch('notes'),
  'Notes open in the island: its icon settled in the header, the list under it.',
  480,
);
export const Mail = still(launch('mail'), 'Mail: the same frame, its own page.', 480);
export const Chat = still(launch('chat'), 'Chat: unread conversations first.', 480);
export const Calendar = still(launch('calendar'), 'Calendar: today at a glance.', 480);

// The hub, then Notes launches: the tile empties, the icon flies to the
// header while the island grows, the header and list follow; back to the
// hub, the icon flies home; the hub closes.
export const Flow = {
  args: {
    script: scriptOf({ view: 'hub' }, [
      { at: 0.8, state: launch('notes') },
      { at: 2.6, state: { view: 'hub', launchFrom: null } },
      { at: 4.0, state: launch('mail') },
      { at: 5.6, state: { view: 'rest' } },
    ]),
    caption: 'Hub, launch Notes, back, launch Mail, close from inside the app. Scrub to see the icon lead the morph.',
  },
  parameters: { isla: { end: 6.6 } },
};

// One launch on a short timeline, to scrub through every frame.
export const Scrub = {
  args: {
    script: scriptOf({ view: 'hub' }, [{ at: 0.3, state: launch('notes') }]),
    caption: 'One launch: scrub between 0.3 and 1.3 s to watch the icon land just after the island settles.',
  },
  parameters: { isla: { end: 1.4 } },
};

export const Interactive = {
  args: {
    script: scriptOf({ view: 'hub' }),
    interactive: true,
    caption: 'Click any app to launch it; the close button or Esc brings it home.',
  },
  parameters: { isla: { end: 1 } },
};
