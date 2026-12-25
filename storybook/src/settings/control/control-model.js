// The Control center's model: its nine tiles read from state, its pages' titles, and the island size each page asks for.
import { g } from '../parts/glyphs-extra.js';
import { networks } from '../data/fixtures.js';

const modeName = { saver: 'Power saver', balanced: 'Balanced', performance: 'Performance' };
const modeGlyph = { saver: g.powerSaver, balanced: g.balanced, performance: g.performance };

// Tiles.qml's order. `page` is where the chevron goes (none: no chevron).
export function tilesOf(st) {
  const t = st.tiles;
  const net = networks.find((n) => n.id === st.net.connected);
  const paired = st.bt.paired.filter((d) => d.connected);
  const on = (v, yes, no = 'Off') => (v ? yes : no);
  return [
    {
      key: 'wifi',
      title: 'Wi-Fi',
      glyph: t.wifi ? g.wifi : g.wifiOff,
      on: t.wifi,
      state: on(t.wifi, net?.name ?? 'Not connected'),
      page: 'network',
    },
    {
      key: 'bluetooth',
      title: 'Bluetooth',
      glyph: t.bluetooth ? g.bluetooth : g.bluetoothOff,
      on: t.bluetooth,
      state: on(t.bluetooth, paired.length ? `${paired.length} connected` : 'On'),
      page: 'bluetooth',
    },
    {
      key: 'dnd',
      title: 'Do not disturb',
      glyph: t.dnd ? g.bellOff : g.bellOutline,
      on: t.dnd,
      state: on(t.dnd, 'Until 18:00'),
    },
    {
      key: 'night',
      title: 'Night light',
      glyph: g.night,
      on: t.night,
      state: on(t.night, 'Until 07:00', 'From sunset'),
      page: 'display',
    },
    {
      key: 'power',
      title: 'Power mode',
      glyph: modeGlyph[st.power.mode],
      on: st.power.mode !== 'balanced',
      state: modeName[st.power.mode],
      page: 'power',
    },
    {
      key: 'awake',
      title: 'Keep awake',
      glyph: g.coffee,
      on: t.awake,
      state: on(t.awake, `For ${st.power.awakeFor}`),
      page: 'power',
    },
    { key: 'vpn', title: 'VPN', glyph: t.vpn ? g.vpnOn : g.vpnOff, on: t.vpn, state: on(t.vpn, 'Office tunnel') },
    { key: 'dark', title: 'Dark mode', glyph: g.themeLightDark, on: t.dark, state: on(t.dark, 'On', 'Light') },
    { key: 'game', title: 'Game mode', glyph: g.gamepad, on: t.game, state: on(t.game, '144 fps cap') },
  ].map((tile) => ({ ...tile, detailLabel: tile.page ? `${tile.title} settings` : undefined }));
}

// Each page's head: title, the line under it and its glyph.
export function headOf(st, page) {
  const n = networks.find((x) => x.id === st.net.connected);
  const heads = {
    network: ['Network', st.net.wired ? 'Wired, 1 Gb/s' : n ? `Wi-Fi, ${n.name}` : 'Offline', g.lan],
    bluetooth: [
      'Bluetooth',
      st.bt.on ? `${st.bt.paired.filter((d) => d.connected).length} connected` : 'Off',
      g.bluetooth,
    ],
    sound: ['Sound', 'Desk Speakers', g.volumeHigh],
    display: ['Display', '2 monitors', g.monitor],
    power: ['Power', modeName[st.power.mode], g.power],
    wallpaper: ['Wallpaper and theme', '~/Pictures/wallpapers, 8 images', g.palette],
  };
  const [title, sub, glyph] = heads[page] ?? ['Control center', 'Super+C', g.tune];
  return { title, sub, glyph };
}

// ControlView.qml: 420 wide (640 for the wallpaper page), radius 34.
// The front page is as tall as its content; the deeper pages take a
// fixed height and scroll inside (proposed: the card holds still while
// a list grows, instead of chasing every row).
export const cardSpec = {
  width: 420,
  wide: 640,
  radius: 34,
  pad: 16,
  padX: 12,
  head: 40,
  gap: 12,
  tiles: 280,
  sliders: 112,
  useRow: 52,
};

const pageHeights = { network: 620, bluetooth: 600, sound: 600, display: 600, power: 540, wallpaper: 640 };

export function frontHeight(st) {
  const s = cardSpec;
  const uses = st.uses.length ? 8 + 32 + s.useRow * st.uses.length + 8 + s.gap : 0;
  return s.pad + s.head + s.gap + uses + s.tiles + s.gap + s.sliders + s.gap + 4;
}

export function cardSize(st) {
  const page = st.cpage ?? 'front';
  const w = page === 'wallpaper' ? cardSpec.wide : cardSpec.width;
  const h = page === 'front' ? frontHeight(st) : pageHeights[page];
  return { activity: 'app', w, h, r: cardSpec.radius };
}

// Tiles in the grid, for arrow keys: 3 columns.
export function tileStep(index, key, count = 9) {
  const moves = { ArrowRight: 1, ArrowLeft: -1, ArrowDown: 3, ArrowUp: -3 };
  if (key === 'Home') return 0;
  if (key === 'End') return count - 1;
  const next = index + (moves[key] ?? 0);
  return next >= 0 && next < count ? next : index;
}
