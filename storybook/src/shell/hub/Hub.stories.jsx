// Shell/Hub stories: the open island's sheet in every state it can hold, a scripted visit, a right click on an app and a live hub.
import { glyphs } from '../../kit/core/glyphs.js';
import { glances, hubApps } from '../data/fixtures.js';
import { ShellStory, menuAt, scriptOf, still } from '../flows/ShellStory.jsx';
import { appSpot } from './Hub.jsx';
import { shellBase } from '../data/shell-state.js';

const hub = { view: 'hub' };

const moreGlances = [
  ...glances,
  { id: 'download', title: 'harbour-sketch.png', detail: 'Downloading, 64%', glyph: glyphs.download, tone: 0 },
  { id: 'reminder', title: 'Water the plants', detail: 'Today, 18:00', glyph: glyphs.timer, tone: 2 },
  { id: 'parcel', title: 'Parcel', detail: 'Arrives tomorrow', glyph: glyphs.information, tone: 1 },
];

const moreApps = [
  ...hubApps,
  { id: 'photos', name: 'Photos', glyph: glyphs.image, tone: 3 },
  { id: 'maps', name: 'Maps', glyph: glyphs.compassOutline, tone: 2 },
  { id: 'camera', name: 'Camera', glyph: glyphs.camera, tone: 0 },
  { id: 'games', name: 'Games', glyph: glyphs.gamepad, tone: 4, running: true },
  { id: 'assistant', name: 'Assistant', glyph: glyphs.robot, tone: 1 },
];

export default {
  title: 'Shell/Hub',
  component: ShellStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const Full = still(
  hub,
  'The hub: time and weather, status, music, glances, apps, tray and tools, two notifications.',
);
export const StatusCaption = still(
  { ...hub, hoverStatus: 1 },
  'Hovering a status button: its state replaces the date under the time.',
);
export const NoMedia = still(
  { ...hub, media: false },
  'Nothing playing: the music card leaves and everything under it moves up.',
);
export const ManyGlances = still(
  { ...hub, glances: moreGlances },
  'Eight glances: two rows of three, the rest folded into a "+N" tile (proposed).',
);
export const TwoAppRows = still(
  { ...hub, apps: moreApps },
  'Twelve apps wrap to two rows; the history keeps one row beside them.',
  680,
);
export const Expanded = still(
  {
    ...hub,
    expanded: true,
    notes: [
      ...shellBase.notes,
      {
        id: 'n4',
        app: 'Files',
        who: 'Download finished',
        body: 'harbour-sketch.png, 2.4 MB',
        when: '2 h',
        glyph: glyphs.download,
      },
    ],
  },
  'The history expanded to three rows.',
  700,
);
export const EmptyHistory = still(
  { ...hub, notes: [] },
  'No notifications: one quiet line instead of an empty box (proposed).',
);
export const DoNotDisturb = still(
  { ...hub, dnd: true },
  'Do not disturb: the bell is crossed and lit, the title says so.',
);
export const NoTray = still(
  { ...hub, tray: [], fresh: false },
  'No tray apps: the pill says so; the Features dot is gone once seen.',
);
export const Minimal = still(
  { ...hub, media: false, glances: [], notes: [], tray: [] },
  'The least the hub can hold: header, apps, tools and the empty history.',
  520,
);

const chat = appSpot(shellBase, 2);

export const RightClick = {
  args: {
    script: scriptOf({ ...hub, menu: menuAt('app', 'chat', 380 + chat.x + 20, chat.y + 30) }),
    caption: 'Right click on an app: open, new window, unpin, and Quit for a running app.',
  },
};

// Rest, the hub opens, the volume caption, Wi-Fi off and on, Do not
// disturb, the history expands, the hub closes.
export const Flow = {
  args: {
    script: scriptOf({}, [
      { at: 0.4, state: hub },
      { at: 1.4, state: { hoverStatus: 1 } },
      { at: 2.0, state: { hoverStatus: 0 } },
      { at: 2.3, state: { status: { ...shellBase.status, wifi: false } } },
      { at: 2.9, state: { status: shellBase.status, hoverStatus: -1 } },
      { at: 3.4, state: { dnd: true } },
      { at: 4.0, state: { expanded: true } },
      { at: 5.0, state: { view: 'rest' } },
    ]),
    caption: 'Open, read a status, toggle Wi-Fi, Do not disturb, expand the history, close.',
  },
  parameters: { isla: { end: 6 } },
};

export const Interactive = {
  args: {
    script: scriptOf(hub),
    interactive: true,
    caption:
      'Everything works: status buttons (wheel for volume), play, seek, tiles, apps, tray, tools, the history. Right click or Shift+F10 for menus; Esc closes.',
  },
  parameters: { isla: { end: 1 } },
};
