// Session/Lock stories: the lock screen in every state, with its own extras (weather, media, notifications held back, the three power buttons).
import { lock } from './data/scripts.js';
import { SessionStory } from './SessionStory.jsx';

export default {
  title: 'Session/Lock',
  component: SessionStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const still = (script, caption, end = 2, extra = {}) => ({
  args: { script, caption },
  parameters: { isla: { end } },
  ...extra,
});

export const Idle = still(
  lock.idle(),
  'The lock at rest: clock, date, weather, who is locked in, the field and the footer with the notifications held back.',
  1,
);
export const WithMedia = still(lock.idle({ media: true }), 'A track playing adds the media group under the field.', 1);
export const Quiet = still(
  lock.idle({ weather: false, hidden: 0 }),
  'No weather and nothing held back: the card is as small as it gets.',
  1,
);
export const Typing = still(lock.typing(), 'Typing: dots, accent ring.', 1.4);
export const CapsLockOn = still(lock.caps(), 'Caps Lock on warns under the field.', 1);
export const WrongPassword = still(
  lock.wrong(),
  'A wrong password: the field shakes and clears, the line turns danger. Freeze at 2.2 s.',
  3.2,
);
export const Authenticating = still(
  lock.busy(),
  'Checking: "Unlocking", no keys, the send button spins. Freeze at 1.4 s.',
  1.6,
);
export const Unlocking = still(
  lock.busy(),
  'The right password ("isla"): the card goes and the desktop comes back.',
  3,
);
export const RestartCountdown = still(
  lock.countdown('reboot'),
  'Restart: 10 s with Cancel and "Restart now". Esc cancels. Freeze at 3 s.',
  11,
);
export const ShutDownCountdown = still(lock.countdown('poweroff'), 'Shut down: the same countdown.', 11);
export const FooterFocus = still(
  lock.idle({ focusFooter: 'reboot', focused: false }),
  'Keyboard focus on a footer button.',
  1,
);
export const Light = still(
  lock.wrong({ media: true }),
  'The lock in the light theme, with media and a wrong password. Freeze at 2.2 s.',
  3.2,
  { globals: { islaTheme: 'light' } },
);
