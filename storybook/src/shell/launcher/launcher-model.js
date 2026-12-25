// The launcher as plain functions: its modes, what a query finds, the body's height and where each key moves the selection (shell/launcher/LauncherView.qml and its bodies).
import { glyphs } from '../../kit/core/glyphs.js';
import { clipboard, emoji, hubApps } from '../data/fixtures.js';

// LauncherView.qml:28-40, 122-156; LauncherField.qml; ModeChip.qml.
export const launcherSpec = {
  width: 580,
  radius: 28,
  top: 64,
  bottom: 8,
  field: {
    x: 8,
    y: 8,
    height: 48,
    radius: 20,
    glyph: 18,
    text: 15,
    placeholder: 13,
    chip: 32,
    chipGap: 4,
    chipMargin: 8,
  },
  rows: { height: 52, pitch: 56, max: 7, x: 8 },
  calc: { height: 60 },
  emoji: { cols: 8, pitch: 68, cell: 60, rows: 4, footer: 24 },
  clip: { height: 56, pitch: 60, max: 6, footer: 32 },
  note: 44,
  highlight: { response: 0.3, dampingFraction: 0.82 },
  delays: { field: 40, body: 90 },
};

// modes.js:5-9: the prefix that enters each mode.
export const modes = [
  { id: 'calc', prefix: '=', title: 'Calculator', glyph: glyphs.calculator },
  { id: 'emoji', prefix: ':', title: 'Emoji', glyph: glyphs.emoticon },
  { id: 'clip', prefix: '>', title: 'Clipboard', glyph: glyphs.clipboard },
];

export const placeholder = 'Search apps and settings, = to calculate, : emoji, > clipboard';

const emojiNames = [
  'grinning',
  'laughing',
  'smiling tear',
  'heart eyes',
  'thinking',
  'sleeping',
  'thumbs up',
  'clapping',
  'thank you',
  'fire',
  'sparkles',
  'party',
  'coffee',
  'rain cloud',
  'wave',
  'paperclip',
];
export const emojiList = emoji.map((char, i) => ({ char, name: emojiNames[i] }));

// What the launcher searches: the pinned apps and a few settings pages.
// `island` apps open inside the island; running ones switch to a window.
const islandApps = new Set(['notes', 'mail', 'chat', 'calendar', 'music']);
export const catalog = [
  ...hubApps.map((a) => ({
    ...a,
    kind: 'app',
    detail: islandApps.has(a.id) ? 'App, opens in the island' : 'App',
    island: islandApps.has(a.id),
  })),
  { id: 'sound', name: 'Sound', detail: 'Settings', glyph: glyphs.volumeHigh, tone: 0, kind: 'setting' },
  { id: 'display', name: 'Display', detail: 'Settings', glyph: glyphs.monitor, tone: 0, kind: 'setting' },
  { id: 'notifications', name: 'Notifications', detail: 'Settings', glyph: glyphs.bell, tone: 0, kind: 'setting' },
  { id: 'keyboard', name: 'Keyboard', detail: 'Settings', glyph: glyphs.keyboard, tone: 0, kind: 'setting' },
];

// AppRow.qml:114-124: the selected row's action words.
export const actionOf = (item) => (item.island ? 'Open in the island' : item.running ? 'Switch to window' : 'Open');

export function modeOf(query) {
  return modes.find((m) => query.startsWith(m.prefix)) ?? { id: 'apps' };
}

const rest = (query, mode) => (mode.prefix ? query.slice(1) : query).trim().toLowerCase();

// A small calculator: + - * / % and brackets, by recursive descent.
function parse(tokens) {
  let i = 0;
  const peek = () => tokens[i];
  const atom = () => {
    const t = tokens[i++];
    if (t === '(') {
      const v = sum();
      i += 1;
      return v;
    }
    if (t === '-') return -atom();
    return Number(t);
  };
  const product = () => {
    let v = atom();
    while (['*', '/', '%'].includes(peek())) {
      const op = tokens[i++];
      const r = atom();
      v = op === '*' ? v * r : op === '/' ? v / r : v % r;
    }
    return v;
  };
  const sum = () => {
    let v = product();
    while (['+', '-'].includes(peek())) v = tokens[i++] === '+' ? v + product() : v - product();
    return v;
  };
  const value = sum();
  return i === tokens.length ? value : NaN;
}

export function calculate(text) {
  const tokens = text
    .replace(/×/g, '*')
    .replace(/÷/g, '/')
    .match(/\d*\.?\d+|[-+*/%()]|\S/g);
  if (!tokens || tokens.some((t) => !/^(\d*\.?\d+|[-+*/%()])$/.test(t))) return null;
  const value = parse(tokens);
  return Number.isFinite(value) ? value.toLocaleString('en-US', { maximumFractionDigits: 6 }) : null;
}

// The results for `query`: {mode, items, value}; `clips` the clipboard
// history still kept, `list` the apps and settings searched (the
// shell's own catalog by default).
export function resultsOf(query, clips = clipboard, list = catalog) {
  const mode = modeOf(query);
  const q = rest(query, mode);
  if (mode.id === 'calc') return { mode, items: [], value: calculate(q) };
  if (mode.id === 'emoji') return { mode, items: emojiList.filter((e) => e.name.includes(q)).slice(0, 32) };
  if (mode.id === 'clip') return { mode, items: clips.filter((c) => c.text.toLowerCase().includes(q)) };
  const hits = list.filter((c) => c.name.toLowerCase().includes(q));
  hits.sort((a, b) => Number(b.name.toLowerCase().startsWith(q)) - Number(a.name.toLowerCase().startsWith(q)));
  return { mode, items: (q ? hits : list.filter((c) => c.running || c.badge)).slice(0, launcherSpec.rows.max) };
}

// The body's height under the field for these results.
export function bodyHeight({ mode, items, value }) {
  const s = launcherSpec;
  if (mode.id === 'calc') return value == null ? s.note : s.calc.height + s.note;
  if (mode.id === 'emoji')
    return items.length
      ? Math.min(s.emoji.rows, Math.ceil(items.length / s.emoji.cols)) * s.emoji.pitch + s.emoji.footer
      : s.note;
  if (mode.id === 'clip')
    return items.length ? Math.min(s.clip.max, items.length) * s.clip.pitch + s.clip.footer : s.note * 2;
  return items.length ? items.length * s.rows.pitch - 4 : s.note;
}

export function launcherSize(st) {
  const h = launcherSpec.top + bodyHeight(resultsOf(st.query, st.clips, st.catalog)) + launcherSpec.bottom;
  return { activity: 'launcher', w: launcherSpec.width, h, r: launcherSpec.radius };
}

// Where a result row's icon sits from the body's top centre, for a
// launch that starts in the launcher (AppRow: icon 28 at x 10).
export const rowIconSpot = (sel) => ({
  x: launcherSpec.rows.x + 10 - launcherSpec.width / 2,
  y: launcherSpec.top + sel * launcherSpec.rows.pitch + 12,
  size: 28,
});

// Keys: Up, Down, Tab and Ctrl+N/J/P/K move, the arrows also sideways in
// the emoji grid; Enter runs the selection, Esc closes (LauncherKeys).
export function stepOf(e, mode) {
  const ctrl = e.ctrlKey && { n: 1, j: 1, p: -1, k: -1 }[e.key.toLowerCase()];
  if (ctrl) return ctrl;
  const cols = mode.id === 'emoji' ? launcherSpec.emoji.cols : 1;
  const map = { ArrowDown: cols, ArrowUp: -cols, Tab: e.shiftKey ? -1 : 1 };
  if (mode.id === 'emoji') Object.assign(map, { ArrowRight: 1, ArrowLeft: -1 });
  return map[e.key] ?? 0;
}
