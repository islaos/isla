// The settings stories' starting state over shellBase: which surface is open, every page's values, the timestamped attempts their outcomes derive from, and the script helpers.
import { shellBase } from '../../shell/data/shell-state.js';
import { appStreams, devices, monitors, networks } from './fixtures.js';

// `view`: 'rest', 'settings' (the app), 'control' (Super+C) or 'pairing'
// (the Bluetooth request over either). `page` is the Settings sidebar's,
// `cpage` the Control center's ('front' or a page). `menu` an open right
// click menu ({kind, id, x, y, bounds}), `toast` ({text, glyph, tone, at}).
// `load` overrides a page's state: 'loading', 'error' or 'empty'.
// `focus` forces a focus ring on one key, for the keyboard stories.
export const settingsBase = {
  ...shellBase,
  view: 'rest',
  page: 'island',
  cpage: 'front',
  tiles: { wifi: true, bluetooth: true, dnd: false, night: false, awake: false, vpn: false, dark: true, game: false },
  volume: 0.62,
  muted: false,
  brightness: 0.7,
  uses: [],
  micMuted: false,
  net: {
    wifi: true,
    wired: true,
    connected: 'harbor',
    saved: ['harbor', 'studio'],
    open: null,
    pass: '',
    reveal: false,
    attempt: null,
    details: false,
  },
  bt: { on: true, paired: devices, open: null, scan: null },
  pairing: null,
  power: { mode: 'balanced', awakeFor: '1 h' },
  sound: { output: 'speakers', input: 'mic', pick: null, apps: appStreams, micLevel: 0.4 },
  display: { levels: monitors.map((m) => m.level), warmth: 0.45, schedule: 'sunset', from: '20:00', to: '07:00' },
  prefs: {
    hover: 'nothing',
    pin: false,
    workspaces: true,
    numberOnly: false,
    rest: '8 s',
    glanceSync: 'each',
    peek: true,
    spotify: true,
    slack: true,
    reduced: false,
    demo: false,
    demoMusic: false,
    scheme: 'auto',
    ui: 1,
    text: 1,
    notes: 'normal',
    chips: ['clock', 'media', 'event', 'weather'],
    fps: '144',
    pacing: 'smooth',
    overlay: true,
    overlayMode: 'compact',
    corner: 'tl',
    locate: 'auto',
    city: '',
    layouts: ['us', 'br'],
    nextLayout: true,
    clip: true,
    keepClips: false,
    skipPasswords: true,
    dots: true,
    mailMode: 'rules',
    rules: [
      { id: 'r1', category: 'Primary', from: 'ana@tidewater.example', search: '' },
      { id: 'r2', category: 'Updates', from: '', search: 'subject:invoice' },
    ],
    lockAfter: '5 min',
    offAfter: '10 min',
    lockSleep: true,
    inhibit: true,
    wpSource: 'images',
    wpTarget: 'both',
    wallpaper: 'tide',
    wpQuery: '',
    featureQuery: '',
    lightTheme: 'paper',
    darkTheme: 'harbor',
  },
  load: {},
  menu: null,
  toast: null,
  focus: null,
};

export const scriptOf = (patch = {}, steps = []) => [{ at: 0, state: { ...settingsBase, ...patch } }, ...steps];

// A still of `patch` with its caption; `end` sets the timeline bar.
export const still = (patch, caption, end = 1.2) => ({
  args: { script: scriptOf(patch), caption },
  parameters: { isla: { end } },
});

export const netOf = (patch) => ({ net: { ...settingsBase.net, ...patch } });
export const btOf = (patch) => ({ bt: { ...settingsBase.bt, ...patch } });
export const prefsOf = (patch) => ({ prefs: { ...settingsBase.prefs, ...patch } });

// An attempt to join reads "connecting" for this long (story seconds),
// then lands.
export const joinTime = 1.6;

// Where a Wi-Fi attempt stands at `time`: 'connecting', 'joined' or
// 'refused'. A saved network needs no key.
export function attemptAt(net, time) {
  const a = net.attempt;
  if (!a) return null;
  if (time - a.at < joinTime) return 'connecting';
  const n = networks.find((x) => x.id === a.id);
  const ok = net.saved.includes(a.id) || !n?.key || n.key === a.key;
  return ok ? 'joined' : 'refused';
}

// The network state as it reads at `time`, with the attempt's outcome
// folded in (so a flow need not script it).
export function netAt(net, time) {
  const outcome = attemptAt(net, time);
  if (outcome === 'joined') {
    const id = net.attempt.id;
    return {
      ...net,
      connected: id,
      saved: net.saved.includes(id) ? net.saved : [...net.saved, id],
      open: null,
      pass: '',
      attempt: null,
      outcome,
    };
  }
  if (outcome === 'refused') return { ...net, pass: '', outcome, error: net.attempt.id };
  return { ...net, outcome };
}

// Devices a scan has found by `time` (each `after` seconds in).
export function foundAt(bt, found, time) {
  if (bt.scan == null) return [];
  return found.filter((d) => time - bt.scan >= d.after && !bt.paired.some((p) => p.id === d.id));
}

export const scanning = (bt, time) => bt.scan != null && time - bt.scan < 4;
