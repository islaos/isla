// Settings/Flows stories: open Settings and move through its pages, toggle from the Control center, join a Wi-Fi with a password (one wrong try first), and pair a Bluetooth device.
import { devices, found } from './data/fixtures.js';
import { g } from './parts/glyphs-extra.js';
import { btOf, netOf, prefsOf, scriptOf, settingsBase } from './data/settings-state.js';
import { SettingsStory } from './flows/SettingsStory.jsx';

export default {
  title: 'Settings/Flows',
  component: SettingsStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

// Super+Shift+comma from rest, Island, then Network and Bluetooth from
// the sidebar, Esc back to rest.
export const OpenAndNavigate = {
  args: {
    script: scriptOf({}, [
      { at: 0.5, state: { view: 'settings', page: 'island' } },
      { at: 1.9, state: { page: 'network' } },
      { at: 3.0, state: { page: 'bluetooth' } },
      { at: 4.1, state: { page: 'about' } },
      { at: 5.3, state: { view: 'rest' } },
    ]),
    caption:
      'Open Settings, Island first; the selection slides to Network, Bluetooth and About, each page crossfading in; Esc closes.',
  },
  parameters: { isla: { end: 6.4 } },
};

const tiles = settingsBase.tiles;

// Super+C, Do not disturb and Night light on, Power mode stepped, then a
// setting changed in the app.
export const Toggle = {
  args: {
    script: scriptOf({ view: 'control' }, [
      { at: 0.8, state: { tiles: { ...tiles, dnd: true } } },
      { at: 1.5, state: { tiles: { ...tiles, dnd: true, night: true } } },
      { at: 2.2, state: { power: { ...settingsBase.power, mode: 'performance' } } },
      { at: 3.2, state: { view: 'settings', page: 'privacy' } },
      { at: 4.3, state: prefsOf({ keepClips: true }) },
    ]),
    caption: 'Tiles toggle in place (Do not disturb, Night light, Power mode); in the app, a switch slides on.',
  },
  parameters: { isla: { end: 5.4 } },
};

// The Network page, Lantern Cafe opened, a wrong password refused, the
// right one joined, "Connected to Lantern Cafe".
export const WifiWithPassword = {
  args: {
    script: scriptOf({ view: 'control' }, [
      { at: 0.6, state: { cpage: 'network' } },
      { at: 1.4, state: netOf({ open: 'lantern' }) },
      { at: 1.9, state: netOf({ open: 'lantern', pass: 'lantern' }) },
      { at: 2.3, state: netOf({ open: 'lantern', pass: 'lantern-24' }) },
      {
        at: 2.8,
        state: netOf({ open: 'lantern', pass: 'lantern-24', attempt: { id: 'lantern', at: 2.8, key: 'lantern-24' } }),
      },
      { at: 5.4, state: netOf({ open: 'lantern', pass: 'lantern-42' }) },
      {
        at: 6.0,
        state: netOf({ open: 'lantern', pass: 'lantern-42', attempt: { id: 'lantern', at: 6.0, key: 'lantern-42' } }),
      },
    ]),
    caption:
      'A wrong password reads "Connecting", then the field clears and says so on the row; the right one joins and the toast confirms.',
  },
  parameters: { isla: { end: 9.4 } },
};

const pairing = { device: found[0], kind: 'confirm', code: '482913', at: 2.9, from: 'control', cpage: 'bluetooth' };

// Bluetooth, Scan, Cube Speaker found, Pair, the code compared, paired.
export const PairBluetooth = {
  args: {
    script: scriptOf({ view: 'control' }, [
      { at: 0.5, state: { cpage: 'bluetooth' } },
      { at: 1.2, state: btOf({ scan: 1.2 }) },
      { at: 2.9, state: { view: 'pairing', pairing } },
      {
        at: 4.6,
        state: {
          view: 'control',
          pairing: null,
          ...btOf({ scan: 1.2, paired: [...devices, { ...found[0], connected: true }] }),
          toast: { text: `Paired with ${found[0].name}`, glyph: g.bluetoothConnected, at: 4.6 },
        },
      },
    ]),
    caption:
      'Scan finds Cube Speaker; Pair asks to compare 482 913 (the buttons wake after 600 ms); Pair, and it joins the paired list.',
  },
  parameters: { isla: { end: 7.4 } },
};
