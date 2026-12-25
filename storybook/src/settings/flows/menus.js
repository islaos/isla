// The right click menus of the settings screens (proposed: today neither the sidebar nor the tiles have one): a sidebar page's and a quick toggle tile's.
import { pageOf, pages } from '../app/page-registry.jsx';
import { tilesOf } from '../control/control-model.js';
import { g } from '../parts/glyphs-extra.js';

const header = (text) => ({ header: text });
const line = { separator: true };

// The prefs a page's Reset puts back, for the pages that own a set.
const resets = {
  island: [
    'hover',
    'pin',
    'workspaces',
    'numberOnly',
    'rest',
    'glanceSync',
    'peek',
    'spotify',
    'slack',
    'reduced',
    'demo',
    'demoMusic',
    'ui',
    'text',
    'notes',
    'chips',
  ],
  games: ['fps', 'pacing', 'overlay', 'overlayMode', 'corner'],
  lockidle: ['lockAfter', 'offAfter', 'lockSleep', 'inhibit'],
};

// The Settings page that holds a Control center page.
const settingsPageOf = (cpage) => pages.find((p) => p.control === cpage || p.id === cpage)?.id;

function sideItems(id, act) {
  const p = pageOf(id);
  const keys = resets[id];
  return [
    header(p.title),
    { text: 'Open', glyph: g.openInNew, shortcut: 'Enter', action: () => act.page(id) },
    ...(p.control
      ? [
          {
            text: 'Open in Control center',
            glyph: g.tune,
            shortcut: 'Super+C',
            action: () => act.openControl(p.control),
          },
        ]
      : []),
    ...(keys
      ? [
          line,
          {
            text: `Reset ${p.title} settings`,
            glyph: g.undo,
            danger: true,
            action: () => act.reset(keys, `${p.title} settings reset`),
          },
        ]
      : []),
  ];
}

function tileItems(key, st, act) {
  const t = tilesOf(st).find((x) => x.key === key);
  if (!t) return [];
  const toggle = key === 'power' ? 'Next mode' : t.on ? 'Turn off' : 'Turn on';
  const home = t.page && settingsPageOf(t.page);
  return [
    header(t.title),
    {
      text: toggle,
      glyph: key === 'power' ? g.swapHorizontal : g.check,
      shortcut: 'Space',
      action: () => act.tile(key),
    },
    ...(t.page ? [{ text: `Open ${t.detailLabel}`, glyph: g.chevronRight, action: () => act.cpage(t.page) }] : []),
    ...(home ? [{ text: 'Open in Settings', glyph: g.appCog, action: () => act.openSettings(home) }] : []),
  ];
}

// The open menu's rows, their actions bound to `act`.
export function menuItems(st, act) {
  if (!st.menu) return [];
  if (st.menu.kind === 'side') return sideItems(st.menu.id, act);
  if (st.menu.kind === 'tile') return tileItems(st.menu.id, st, act);
  return [];
}
