// What the viewer can do in the Interactive story: every handler patches the history through `send`, spreading the nested object it changes.
import { clock } from '../../clock/clock.js';
import { g } from '../parts/glyphs-extra.js';
import { pointIn } from '../parts/FitDesk.jsx';
import { found, networks } from './fixtures.js';
import { netAt, settingsBase } from './settings-state.js';

const now = () => clock.get().time;
const toastOf = (text, glyph, tone) => ({ text, glyph, tone, at: now() });

// The network with any landed attempt folded in, ready to change again.
function settledNet(st) {
  const { outcome, ...net } = netAt(st.net, now());
  return outcome === 'joined' || outcome === 'refused' ? { ...net, attempt: null } : net;
}

function navAct(st, send) {
  return {
    live: true,
    open: (view) => send({ view, menu: null }),
    openSettings: (page) => send({ view: 'settings', page: page ?? st.page, menu: null }),
    openControl: (cpage = 'front') => send({ view: 'control', cpage, menu: null }),
    page: (page) => send({ page, menu: null }),
    cpage: (cpage) => send({ cpage, menu: null, sound: { ...st.sound, pick: null } }),
    retry: (page) => send({ load: { ...st.load, [page]: undefined } }),
    toast: (text, glyph, tone) => send({ toast: toastOf(text, glyph, tone) }),
    reset: (keys, text) =>
      send({
        prefs: { ...st.prefs, ...Object.fromEntries(keys.map((k) => [k, settingsBase.prefs[k]])) },
        menu: null,
        toast: toastOf(text, g.undo),
      }),
  };
}

function tileAct(st, send) {
  const modes = ['balanced', 'saver', 'performance'];
  return {
    tile: (key) => {
      const t = st.tiles;
      if (key === 'power') return send({ power: { ...st.power, mode: modes[(modes.indexOf(st.power.mode) + 1) % 3] } });
      const tiles = { ...t, [key]: !t[key] };
      if (key === 'wifi') return send({ tiles, net: { ...settledNet(st), wifi: tiles.wifi } });
      if (key === 'bluetooth') return send({ tiles, bt: { ...st.bt, on: tiles.bluetooth } });
      return send({ tiles });
    },
    volume: (volume) => send({ volume, muted: false }),
    mute: () => send({ muted: !st.muted }),
    brightness: (brightness) =>
      send({ brightness, display: { ...st.display, levels: st.display.levels.map(() => brightness) } }),
    level: (i, v) => send({ display: { ...st.display, levels: st.display.levels.map((x, j) => (i === j ? v : x)) } }),
    display: (patch) => send({ display: { ...st.display, ...patch } }),
    micMute: () => send({ micMuted: !st.micMuted }),
    mode: (mode) => send({ power: { ...st.power, mode } }),
    awake: (on) => send({ tiles: { ...st.tiles, awake: on } }),
    awakeFor: (awakeFor) => send({ power: { ...st.power, awakeFor }, tiles: { ...st.tiles, awake: true } }),
    pick: (pick) => send({ sound: { ...st.sound, pick: st.sound.pick === pick ? null : pick } }),
    output: (id, name) =>
      send({ sound: { ...st.sound, output: id, pick: null }, toast: toastOf(`Sound plays on ${name}`, g.speaker) }),
    appVolume: (id, volume) =>
      send({ sound: { ...st.sound, apps: st.sound.apps.map((a) => (a.id === id ? { ...a, volume } : a)) } }),
    pref: (key, value) => send({ prefs: { ...st.prefs, [key]: value } }),
  };
}

function netAct(st, send) {
  const net = () => settledNet(st);
  const name = (id) => networks.find((n) => n.id === id)?.name ?? id;
  return {
    wifi: (on) => send({ net: { ...net(), wifi: on }, tiles: { ...st.tiles, wifi: on } }),
    row: (id) => {
      const n = net();
      send({
        net: { ...n, open: n.open === id ? null : id, pass: '', reveal: false, error: undefined, details: false },
      });
    },
    pass: (pass) => send({ net: { ...net(), pass, error: undefined } }),
    reveal: () => send({ net: { ...net(), reveal: !st.net.reveal } }),
    join: (id) => send({ net: { ...net(), attempt: { id, at: now(), key: st.net.pass }, error: undefined } }),
    details: (on) => send({ net: { ...net(), details: on } }),
    disconnect: () =>
      send({
        net: { ...net(), connected: null, open: null },
        toast: toastOf(`Disconnected from ${name(st.net.connected)}`, g.wifiOff),
      }),
    forget: (id) => {
      const n = net();
      send({
        net: {
          ...n,
          saved: n.saved.filter((x) => x !== id),
          connected: n.connected === id ? null : n.connected,
          open: null,
          details: false,
        },
        toast: toastOf(`Forgot ${name(id)}`, g.deleteOutline),
      });
    },
  };
}

function btAct(st, send) {
  const bt = st.bt;
  const setDevice = (id, patch) => bt.paired.map((d) => (d.id === id ? { ...d, ...patch } : d));
  return {
    btOn: (on) => send({ bt: { ...bt, on }, tiles: { ...st.tiles, bluetooth: on } }),
    device: (id) => send({ bt: { ...bt, open: bt.open === id ? null : id } }),
    connect: (id, on) => send({ bt: { ...bt, paired: setDevice(id, { connected: on }), open: null } }),
    forgetDevice: (id) => send({ bt: { ...bt, paired: bt.paired.filter((d) => d.id !== id), open: null } }),
    scan: () => send({ bt: { ...bt, scan: now() } }),
    pair: (id) => {
      const device = found.find((d) => d.id === id);
      send({
        view: 'pairing',
        pairing: { device, kind: 'confirm', code: '482913', at: now(), from: st.view, cpage: st.cpage },
      });
    },
    accept: () => {
      const p = st.pairing;
      const paired = [...bt.paired, { ...p.device, connected: true }];
      send({
        view: p.from,
        bt: { ...bt, paired },
        pairing: null,
        toast: toastOf(`Paired with ${p.device.name}`, g.bluetoothConnected),
      });
    },
    pairEntry: (entry) => send({ pairing: { ...st.pairing, entry } }),
    decline: () => send({ view: st.pairing?.from ?? 'control', pairing: null }),
  };
}

// The right click menus: `kind` 'side' or 'tile', opened at the press
// (or under the focused item for Shift+F10 and the Menu key).
function menuAct(send, stage) {
  return {
    menu: (kind, id) => (event) => {
      event.preventDefault();
      const el = stage.current;
      if (!el) return;
      const { x, y } = pointIn(el, event);
      send({ menu: { kind, id, x, y, bounds: { width: el.offsetWidth, height: el.offsetHeight } } });
    },
    closeMenu: () => send({ menu: null }),
    trigger: (item) => item.action?.(),
  };
}

// `state` and `send` from useHistory; `stage` the desk's ref.
export function settingsAct(state, send, stage) {
  return {
    ...navAct(state, send),
    ...tileAct(state, send),
    ...netAct(state, send),
    ...btAct(state, send),
    ...menuAct(send, stage),
  };
}

// The still stories' act: every handler exists and does nothing.
export const inert = new Proxy(
  {},
  { get: (_, key) => (key === 'live' ? false : key === 'menu' ? () => undefined : () => {}) },
);
