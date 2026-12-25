// Settings/Pairing stories: the Bluetooth pairing request in each of its kinds, armed after 600 ms, with its countdown.
import { found } from './data/fixtures.js';
import { still } from './data/settings-state.js';
import { SettingsStory } from './flows/SettingsStory.jsx';

export default {
  title: 'Settings/Pairing',
  component: SettingsStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const kind = (k, caption, extra = {}) =>
  still(
    {
      view: 'pairing',
      pairing: { device: found[0], kind: k, code: '482913', at: 0, from: 'control', cpage: 'bluetooth', ...extra },
    },
    caption,
    1.2,
  );

export const Confirm = kind(
  'confirm',
  'Compare the code: both screens show 482 913. Decline and Pair wake up after 600 ms.',
);
export const Authorize = kind('authorize', 'A device that pairs without a code.');
export const Service = kind('service', 'A paired device asking to use a service.');
export const PinCode = kind('pinCode', 'Type the PIN the device shows.', { entry: '0000' });
export const Passkey = kind('passkey', 'Type the 6 digit code; Accept waits for all six.', { entry: '4829' });
export const DisplayPasskey = kind('displayPasskey', 'Type this code on the keyboard being paired; only Cancel here.');
export const Arming = {
  ...kind('confirm', 'The first 600 ms: the buttons do not answer yet, so a key held from before cannot pair.'),
  parameters: { isla: { end: 0.3 } },
};
