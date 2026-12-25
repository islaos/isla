// Settings/States stories: the loading, error and empty states of the pages that wait on something (the Wi-Fi scan, ddcutil, nixos-version, the layouts, the city).
import { btOf, still } from './data/settings-state.js';
import { SettingsStory } from './flows/SettingsStory.jsx';

export default {
  title: 'Settings/States',
  component: SettingsStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const app = (page, load, caption, patch = {}) =>
  still({ view: 'settings', page, load: { [page]: load }, ...patch }, caption);
const card = (cpage, load, caption, patch = {}) =>
  still({ view: 'control', cpage, load: { [cpage]: load }, ...patch }, caption);

export const WifiLoading = card(
  'network',
  'loading',
  'The Wi-Fi list while the first scan runs: a bar over row shapes, never a blank.',
);
export const WifiError = card('network', 'error', 'NetworkManager did not answer: the line says so, with Retry.');
export const WifiEmpty = card('network', 'empty', 'No network in range.');
export const BrightnessError = card(
  'display',
  'error',
  'ddcutil did not answer: the monitors keep their own brightness, with Retry.',
);
export const BrightnessLoading = card('display', 'loading', 'Reading the monitors.');
export const BluetoothNothingFound = card(
  'bluetooth',
  'empty',
  'A scan that found nothing after 4 s.',
  btOf({ scan: -5 }),
);
export const BluetoothOff = card('bluetooth', undefined, 'Bluetooth off: one switch, and what it hides.', {
  ...btOf({ on: false }),
});
export const SoundNoApps = card('sound', 'empty', 'No app is playing.');
export const AboutLoading = app('about', 'loading', 'About while facts.sh runs.');
export const AboutError = app('about', 'error', 'nixos-version did not answer.');
export const KeyboardLoading = app('keyboard', 'loading', 'Reading the layouts.');
export const LocationLoading = app('location', 'loading', 'Looking up the city.');
export const LocationError = app('location', 'error', 'A city it could not find.');
