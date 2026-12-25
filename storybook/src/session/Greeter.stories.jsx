// Session/Greeter stories: the Isla login screen in every state, one account and several, dark and light.
import { greeter } from './data/scripts.js';
import { SessionStory } from './SessionStory.jsx';

export default {
  title: 'Session/Greeter',
  component: SessionStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const still = (script, caption, end = 2, extra = {}) => ({
  args: { script, caption },
  parameters: { isla: { end } },
  ...extra,
});

export const Idle = still(
  greeter.idle(),
  'At rest: the clock, who signs in, the empty field with its accent ring, the layout and Power.',
  1,
);
export const Typing = still(greeter.typing(), 'Typing: the password is dots; the field keeps the accent ring.', 1.4);
export const CapsLockOn = still(
  greeter.caps(),
  'Caps Lock on: the line under the field warns in the warning colour.',
  1,
);
export const WrongPassword = still(
  greeter.wrong(),
  'A wrong password: 0.9 s of "Signing in", then the field shakes, clears and the line turns danger. Typing again clears it. Freeze at 2.2 s to see the shake.',
  3.2,
);
export const Authenticating = still(
  greeter.busy(),
  'Checking: the field clears, reads "Signing in", takes no keys and the send button spins. Freeze at 1.4 s.',
  1.6,
);
export const SigningIn = still(
  greeter.success(),
  'The right password ("isla"): after the check the card eases away and the session starts.',
  3,
);
export const PowerMenu = still(
  greeter.menu(),
  'Power opens one menu: Sleep, Restart, Shut down. Arrows, Return and Esc work.',
  1,
);
export const RestartCountdown = still(
  greeter.countdown('reboot'),
  'Restart waits 10 s with a way out, as the lock does. Freeze at 3 s.',
  11,
);
export const ShutDownCountdown = still(
  greeter.countdown('poweroff'),
  'Shut down: the same countdown, the action in danger.',
  11,
);
export const MultipleUsers = still(
  greeter.idle({ users: 3 }),
  'More than one account: the name becomes a button that lists them.',
  1,
);
export const UserPicker = still(
  greeter.idle({ users: 3, picker: true }),
  "The account list takes the form's place; the card grows to fit and the current one is marked.",
  1,
);
export const TabFocus = still(
  greeter.idle({ users: 3, focusWho: true, focused: false }),
  'Keyboard focus: Tab walks the field, send, the account button, the layout and Power, each with the accent ring.',
  1,
);
export const Light = still(greeter.wrong(), 'The same wrong password in the light theme. Freeze at 2.2 s.', 3.2, {
  globals: { islaTheme: 'light' },
});
export const LightPicker = still(greeter.idle({ users: 3, picker: true }), 'The account list in the light theme.', 1, {
  globals: { islaTheme: 'light' },
});
