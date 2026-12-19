// Fictional data for the settings screens: networks, devices, outputs, apps, monitors and the versions About reads; no real people or places.
import { g } from '../parts/glyphs-extra.js';

// Wi-Fi networks. `key` is the one password the story accepts.
export const networks = [
  { id: 'harbor', name: 'Harbor Loft', signal: 0.92, security: 'WPA2', saved: true },
  { id: 'lantern', name: 'Lantern Cafe', signal: 0.7, security: 'WPA3', saved: false, key: 'lantern-42' },
  { id: 'studio', name: 'Studio 5G', signal: 0.55, security: 'WPA2', saved: true },
  { id: 'library', name: 'Public Library', signal: 0.4, security: 'Open', saved: false },
  { id: 'north', name: 'North Wing Guest', signal: 0.22, security: 'WPA2', saved: false, key: 'guestpass' },
];

export const netDetails = {
  harbor: [
    ['Signal', 'Excellent, 92%'],
    ['Security', 'WPA2 Personal'],
    ['IP address', '192.168.1.24'],
    ['Gateway', '192.168.1.1'],
    ['DNS', '192.168.1.1'],
    ['Speed', '866 Mb/s, 5 GHz'],
  ],
};

// Paired Bluetooth devices, and the ones a scan finds (`after` seconds in).
export const devices = [
  { id: 'buds', name: 'Trail Buds', glyph: g.earbuds, connected: true, battery: 0.78 },
  { id: 'mouse', name: 'Arc Mouse', glyph: g.mouse, connected: true, battery: 0.14 },
  { id: 'pad', name: 'Pocket Controller', glyph: g.controller, connected: false },
];

export const found = [
  { id: 'speaker', name: 'Cube Speaker', glyph: g.speaker, after: 0.9 },
  { id: 'phone', name: 'Pixel Slate', glyph: g.cellphone, after: 1.8 },
];

export const outputs = [
  { id: 'speakers', name: 'Desk Speakers', glyph: g.speaker },
  { id: 'buds', name: 'Trail Buds', glyph: g.earbuds },
  { id: 'hdmi', name: 'Monitor, HDMI', glyph: g.monitor },
];

export const inputs = [{ id: 'mic', name: 'Desk Microphone', glyph: g.microphone }];

export const appStreams = [
  { id: 'music', name: 'Music', glyph: g.playlist, volume: 0.8, output: 'speakers' },
  { id: 'browser', name: 'Browser', glyph: g.web, volume: 0.55, output: 'buds' },
];

export const monitors = [
  { id: 'left', name: 'Left monitor', mode: '2560x1440, 165 Hz', level: 0.7 },
  { id: 'right', name: 'Right monitor', mode: '1920x1080, 60 Hz', level: 0.55 },
];

// Who is using the microphone, the camera or the screen right now.
export const uses = [{ kind: 'mic', app: 'Meeting Room', since: '13:52' }];

export const versions = [
  [g.nix, 'NixOS', 'Generation 412, built 18 December'],
  [g.nix, 'Nixpkgs', 'From 12 December'],
  [g.island, 'Isla', '0.9, built 19 December'],
  [g.monitor, 'Hyprland', '0.52.1'],
  [g.chip, 'Quickshell', '0.3.0'],
  [g.chip, 'GPU driver', '575.64'],
];

export const games = [{ id: 'orbit', name: 'Orbit Drift', program: 'orbitdrift', fps: 144 }];

export const exceptions = [{ id: 'tides', name: 'Tidewater Tactics', program: 'tidewater.exe', limit: '60' }];

export const layouts = [
  { id: 'us', name: 'English (US)', code: 'US' },
  { id: 'br', name: 'Portuguese (Brazil)', code: 'BR' },
];

export const features = [
  { id: 'switcher', title: 'Window switcher', detail: 'Alt+Tab shows every workspace with live previews', fresh: true },
  { id: 'clip', title: 'Clipboard pins', detail: 'Keep a copy at the top of the history', fresh: true },
  { id: 'night', title: 'Night light schedule', detail: 'Sunset to sunrise, or your own hours', fresh: false },
  { id: 'calc', title: 'Units in the launcher', detail: 'Type = then 5 km in miles', fresh: false },
];

// The wallpaper folder: tiles painted from theme tokens (no images).
export const wallpapers = [
  { id: 'dune', name: 'Dune', a: 'warning', b: 'danger' },
  { id: 'tide', name: 'Tide', a: 'accent', b: 'success' },
  { id: 'dusk', name: 'Dusk', a: 'attention', b: 'accent' },
  { id: 'moss', name: 'Moss', a: 'success', b: 'raised' },
  { id: 'ember', name: 'Ember', a: 'danger', b: 'attention' },
  { id: 'mist', name: 'Mist', a: 'inkDim', b: 'raised' },
  { id: 'reef', name: 'Reef', a: 'accent', b: 'warning' },
  { id: 'slate', name: 'Slate', a: 'fillPress', b: 'sheet' },
];
