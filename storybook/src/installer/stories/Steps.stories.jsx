// Installer/Steps stories: one per step, in the order of the rail.
import { InstallerStory, typed } from '../InstallerStory.jsx';

export default {
  title: 'Installer/Steps',
  component: InstallerStory,
  parameters: { isla: { timeline: false } },
};

const at = (step, initial = {}, caption) => ({ args: { phase: 'install', initial: { step, ...initial }, caption } });

export const Language = at('language', {}, 'Search in either name; Up and Down move the choice, Enter goes on.');
export const Keyboard = at(
  'keyboard',
  { layout: 'br', test: 'ação' },
  'Pick a layout, then type in the field to try it.',
);
export const TimeZone = at(
  'timezone',
  { region: 'Europe', zone: 'Europe/Lisbon' },
  'Regions on the left, cities on the right, or search across all of them.',
);
export const Network = at(
  'network',
  { wifi: 'Home 5G' },
  'Optional: the install itself works offline, the network only fetches updates.',
);
export const NetworkPassword = {
  name: 'Network, password',
  ...at(
    'network',
    { wifiAsk: 'Lantern Cafe', wifiPass: 'lantern', wifiError: true },
    'A locked network asks for its password in the same field as the lock screen.',
  ),
};
export const Disk = at('disk', {}, 'The disk the system is on and the install medium cannot be chosen, and say why.');
export const Partitions = at('partitions', {}, 'Erase disk and install is the default and shows the warning first.');
export const Account = at(
  'account',
  { fullName: 'Ada Lovelace', user: 'ada', pass: 'Isla-2026', pass2: 'Isla-2026' },
  'The user name follows the full name until it is edited.',
);
export const Summary = at(
  'summary',
  { ...typed, user: 'ada' },
  'Every choice, the changes to the disk, and the confirmation Install waits for.',
);
