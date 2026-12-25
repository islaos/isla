// Settings/Control center stories: the front page, In use, each page, the Wi-Fi password form and its error, network details, a tile's right click menu and Wi-Fi off.
import { uses } from './data/fixtures.js';
import { btOf, netOf, scriptOf, still } from './data/settings-state.js';
import { SettingsStory, menuAt } from './flows/SettingsStory.jsx';

export default {
  title: 'Settings/Control center',
  component: SettingsStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const at = (cpage, caption, patch = {}) => still({ view: 'control', cpage, ...patch }, caption);

export const Front = at(
  'front',
  'Super+C: nine quick toggles, volume on the device that plays, brightness on every monitor.',
);
export const InUse = at('front', 'An app is using the microphone: In use leads the card, with Mute right on the row.', {
  uses,
});
export const TileMenu = at('front', 'Right click on a tile: turn it on or off, open its page, or its Settings page.', {
  menu: menuAt('tile', 'wifi', 420, 150),
});
export const TileFocus = at(
  'front',
  'Arrow keys move through the tiles as a grid; Space toggles, Right on the chevron opens the page.',
  { focus: 'tile:bluetooth' },
);
export const Network = at('network', 'Network: wired, Wi-Fi by signal with the saved ones marked, and VPN.');
export const Password = at(
  'network',
  'A secured network asks for its password inline, Connect waits for 8 characters.',
  netOf({ open: 'lantern', pass: 'lantern-' }),
);
export const PasswordRefused = at(
  'network',
  'A refused password: the field clears and says what to check, on the row it belongs to.',
  netOf({ open: 'lantern', error: 'lantern' }),
);
export const Details = at(
  'network',
  'The connected network opened for its details, every value selectable.',
  netOf({ open: 'harbor', details: true }),
);
export const WifiOff = still(
  {
    view: 'control',
    cpage: 'network',
    tiles: { ...scriptOf()[0].state.tiles, wifi: false },
    ...netOf({ wifi: false }),
  },
  'Wi-Fi off: the list goes, and a note says how to bring it back.',
);
export const Bluetooth = at('bluetooth', 'Bluetooth: paired devices with battery, and Scan for new ones.');
export const BluetoothScan = {
  ...at('bluetooth', 'Scanning: devices arrive as they are found, each with Pair.', btOf({ scan: 0 })),
  parameters: { isla: { end: 2.6 } },
};
export const Sound = at('sound', 'Sound: the output, the microphone level, and each app.');
export const SoundPick = at('sound', 'The output list open to switch where sound plays.', {
  sound: { ...scriptOf()[0].state.sound, pick: 'output' },
});
export const Display = at('display', 'Display: brightness per monitor and night light.');
export const Power = at('power', 'Power: the mode, keep awake and the session.');
export const Wallpaper = at('wallpaper', 'Wallpaper from the Display page: the card widens to 640 for the grid.');
