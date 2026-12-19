// Every Settings page in sidebar order: its group, glyph, title, the line under the title, its body, and the Control center page it shares when it has one.
import { g } from '../parts/glyphs-extra.js';
import { BluetoothPage } from '../control/pages/BluetoothPage.jsx';
import { DisplayPage } from '../control/pages/DisplayPage.jsx';
import { NetworkPage } from '../control/pages/NetworkPage.jsx';
import { PowerPage } from '../control/pages/PowerPage.jsx';
import { SoundPage } from '../control/pages/SoundPage.jsx';
import { AboutPage } from './pages/AboutPage.jsx';
import { GamesPage } from './pages/GamesPage.jsx';
import { IslandPage } from './pages/IslandPage.jsx';
import { KeyboardPage } from './pages/KeyboardPage.jsx';
import { LocationPage } from './pages/LocationPage.jsx';
import { MailPage } from './pages/MailPage.jsx';
import { AppearancePage, FeaturesPage, FocusPage, LockIdlePage } from './pages/MinorPages.jsx';
import { PrivacyPage } from './pages/PrivacyPage.jsx';
import { WallpaperPage } from './pages/WallpaperPage.jsx';

const page = (id, title, glyph, sub, Page, control) => ({ id, title, glyph, sub, Page, control });

// SettingsApp.qml's sections. `control` names the Control center page the
// same body lives on (proposed: the app hosts it whole, so the two never
// drift, and says so in its head).
export const sections = [
  {
    label: 'System',
    pages: [
      page('network', 'Network', g.lan, 'Wired and Wi-Fi, VPN', NetworkPage, 'network'),
      page('bluetooth', 'Bluetooth', g.bluetooth, 'Pair and connect devices', BluetoothPage, 'bluetooth'),
      page('sound', 'Sound', g.volumeHigh, 'Outputs, inputs and app volumes', SoundPage, 'sound'),
      page('displays', 'Displays', g.monitor, 'Brightness and night light', DisplayPage, 'display'),
      page('power', 'Power', g.power, 'Power mode, keep awake and the session', PowerPage, 'power'),
      page('games', 'Games', g.gamepad, 'Frame rate, pacing and the overlay', GamesPage),
      page('location', 'Location', g.mapMarker, 'For the weather and night light', LocationPage),
    ],
  },
  {
    label: 'Look',
    pages: [
      page('appearance', 'Appearance', g.themeLightDark, 'Light and dark, and their themes', AppearancePage),
      page('wallpaper', 'Wallpaper', g.palette, 'Images, shaders and videos per monitor', WallpaperPage, 'wallpaper'),
    ],
  },
  {
    label: 'Session',
    pages: [
      page('lockidle', 'Lock and idle', g.lock, 'When the screen locks and the monitors sleep', LockIdlePage),
      page('focus', 'Focus', g.focus, 'Quiet hours for work', FocusPage),
      page('keyboard', 'Keyboard', g.keyboard, 'Layouts and the order they cycle in', KeyboardPage),
      page('privacy', 'Clipboard and privacy', g.clipboard, 'What is kept, and who is listening', PrivacyPage),
    ],
  },
  {
    label: 'Isla',
    pages: [
      page('island', 'Island', g.island, 'How the pill looks and behaves', IslandPage),
      page('mail', 'Mail', g.mail, 'Accounts, notifications and rules', MailPage),
      page('features', 'Features', g.star, 'What Isla can do, and what is new', FeaturesPage),
      page('about', 'About', g.information, 'Versions of everything underneath', AboutPage),
    ],
  },
];

export const pages = sections.flatMap((s) => s.pages);
export const pageOf = (id) => pages.find((p) => p.id === id) ?? pages[0];

// Ctrl+Tab and Ctrl+PgDn step forward through the sidebar, wrapping.
export function stepPage(id, by) {
  const i = pages.findIndex((p) => p.id === id);
  return pages[(i + by + pages.length) % pages.length].id;
}
