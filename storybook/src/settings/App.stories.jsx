// Settings/App stories: the Settings app on every page of its sidebar, the right click menu on a sidebar tab, and keyboard focus.
import { g } from './parts/glyphs-extra.js';
import { btOf, netOf, prefsOf, still } from './data/settings-state.js';
import { SettingsStory, menuAt } from './flows/SettingsStory.jsx';

export default {
  title: 'Settings/App',
  component: SettingsStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const at = (page, caption, patch = {}) => still({ view: 'settings', page, ...patch }, caption);

export const Island = at(
  'island',
  'Island: how the pill behaves at rest and on hover, its glances, and its size and motion. Super+Shift+comma opens Settings here.',
);
export const Network = at(
  'network',
  'Network, the same page as the Control center one, with room for the VPN and More settings left out.',
);
export const NetworkPassword = at(
  'network',
  'A secured network opened for its password, inside the app.',
  netOf({ open: 'lantern', pass: 'lantern' }),
);
export const Bluetooth = at('bluetooth', 'Bluetooth: paired devices with their battery, and a scan for others.');
export const Sound = at('sound', 'Sound: where it plays, the microphone with a live level, and every app that plays.');
export const Displays = at(
  'displays',
  'Displays: each monitor its own brightness, night light with its warmth and schedule.',
);
export const Power = at('power', 'Power: the three modes as one choice, keep awake for a while, and the session.');
export const Games = at('games', 'Games: one frame rate limit for every Steam game, the exceptions, and the overlay.');
export const Location = at('location', 'Location, found from the network; Manual asks for a city.');
export const LocationManual = at(
  'location',
  'Location set by hand: type a city, then Enter.',
  prefsOf({ locate: 'manual', city: 'Harbor City' }),
);
export const Appearance = at('appearance', 'Appearance: automatic, light or dark, and the theme each one uses.');
export const Wallpaper = at(
  'wallpaper',
  'Wallpaper: images, shaders or videos, on both monitors or one, with search and Random.',
);
export const LockAndIdle = at(
  'lockidle',
  'Lock and idle: two timers, lock before sleep, and a preview of the lock screen that locks nothing.',
);
export const Focus = at('focus', 'Focus on a computer without the module: what to turn on, in its own words.');
export const Keyboard = at('keyboard', 'Keyboard: the layouts in the order Super+Space cycles them.');
export const Privacy = at('privacy', 'Clipboard and privacy: what the history keeps and the in-use dots on the pill.');
export const PrivacyOff = at(
  'privacy',
  'With the history off, its three settings dim and stop answering.',
  prefsOf({ clip: false }),
);
export const Mail = at('mail', 'Mail: the account, when new mail shows a banner, and the rules that decide it.');
export const MailNoRules = at(
  'mail',
  'Matching rules with no rule: the empty state says nothing will show a banner.',
  prefsOf({ rules: [] }),
);
export const Features = at('features', 'Features, the new ones first, searchable.');
export const FeaturesNoMatch = at('features', 'A search with no match.', prefsOf({ featureQuery: 'teleport' }));
export const About = at('about', 'About: every version underneath, each value selectable, Copy all for a bug report.');

export const SidebarMenu = at(
  'games',
  'Right click on a sidebar tab: open it, open its Control center page when it has one, or put its settings back.',
  { menu: menuAt('side', 'games', 196, 282) },
);
export const KeyboardFocus = at(
  'bluetooth',
  'Keyboard: Up and Down move between pages with a roving tab stop; Ctrl+Tab steps pages from anywhere.',
  { focus: 'side:bluetooth', ...btOf({}) },
);

export const WithToast = still(
  { view: 'settings', page: 'privacy', toast: { text: 'Clipboard history cleared', glyph: g.deleteOutline, at: 0.3 } },
  'A finished action answers with a toast under the island.',
  1.6,
);
