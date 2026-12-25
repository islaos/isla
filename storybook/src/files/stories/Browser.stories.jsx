// Apps/Files/Browser stories: the grid and the list, Home and Recent, search with and without results, one and many selected, the right click menus, Properties, the Trash, and the empty, loading and error states.
import { FilesStory, menuAt, scriptOf, still } from '../FilesStory.jsx';
import { cellOf } from '../data/layout.js';

export default {
  title: 'Apps/Files/Browser',
  component: FilesStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

export const Grid = still(
  {},
  'Trip to the coast in the grid: pictures and videos as themselves, a video carries its length, documents their kind on a soft fill.',
);
export const List = still(
  { mode: 'list', selected: ['harbour'], anchor: 'harbour' },
  'The list: kind icon, name, size and modified, 40 high rows; the selection reads on the accent tint.',
);
export const Home = still(
  { path: '~', mode: 'list' },
  'Home: folders first, then files; the sidebar lights Home and the path bar holds one crumb.',
);
export const Recent = still(
  { path: 'recent', mode: 'list' },
  'Recent across every folder, newest first, the date column reads "Used".',
);
export const Search = still(
  { path: '~', search: 'fish' },
  'Searching Home and every folder in it: each hit names the folder it lives in, the path bar ends in Results.',
);
export const SearchNothing = still(
  { search: 'passport' },
  'Nothing found: the words are said back, and one press widens the search to Home.',
);
export const Selected = still(
  { selected: ['lighthouse'], anchor: 'lighthouse' },
  'One picture selected: the ring in the accent, the name on the tint, the status line says what the keys do.',
);
export const ManySelected = still(
  { selected: ['cliff', 'dunes', 'harbour', 'lighthouse'], anchor: 'cliff' },
  'Four selected with Ctrl and Shift: the status line counts them and their size.',
);

// A band dragged from the empty space left of the first cell across six.
const a = cellOf(0);
const b = cellOf(7);
const band = (t) => ({
  x0: a.x + 2,
  y0: a.y + 2,
  x1: a.x + 2 + (b.x + b.w * 0.6 - a.x) * t,
  y1: a.y + 2 + (b.y + b.h * 0.5 - a.y) * t,
});
const crossed = [
  [],
  ['cliff'],
  ['cliff', 'dunes'],
  ['cliff', 'dunes', 'ferry', 'harbour', 'lighthouse'],
  ['cliff', 'dunes', 'ferry', 'harbour', 'lighthouse', 'packing'],
];

export const RubberBand = {
  name: 'Rubber band',
  args: {
    script: scriptOf({}, [
      ...[0.2, 0.4, 0.6, 0.8, 1].map((t, i) => ({
        at: +(0.4 + i * 0.12).toFixed(2),
        state: { band: band(t), selected: crossed[i] },
      })),
      { at: 1.3, state: { band: null } },
    ]),
    caption: 'A band from the empty space selects what it crosses as it grows, then fades in 220 ms.',
  },
  parameters: { isla: { end: 2.2 } },
};

export const ItemMenu = still(
  { selected: ['lighthouse'], anchor: 'lighthouse', menu: menuAt('item', 500, 280, ['lighthouse']) },
  'Right click a picture: Open, Open with, Quick Look, then copy and cut, Rename and Properties, Move to Trash last and in red.',
);
export const SelectionMenu = still(
  {
    selected: ['cliff', 'dunes', 'ferry'],
    anchor: 'cliff',
    menu: menuAt('item', 420, 140, ['cliff', 'dunes', 'ferry']),
  },
  'Right click three: the header says "3 items", what needs one item is dimmed.',
);
export const BackgroundMenu = still(
  { menu: menuAt('background', 760, 560) },
  'Right click the empty space: New folder, Paste, Select all, then sort and hidden files.',
);
export const ViewOptions = still(
  { mode: 'list', menu: menuAt('view', 868, 58) },
  'View options under its button: sort as checked rows, then hidden files.',
);
export const Properties = still(
  { selected: ['lighthouse'], anchor: 'lighthouse', sheet: { kind: 'info', id: 'lighthouse' } },
  'Properties over a scrim: the picture, its facts, its backup to Drive, Copy path and Done.',
);
export const Trash = still(
  { path: 'trash', mode: 'list', removed: ['packing'] },
  'The Trash in its list: "Deleted" replaces Modified, Empty Trash takes the New folder spot in red.',
);
export const EmptyTrash = still(
  { path: 'trash', mode: 'list', sheet: { kind: 'empty', count: 2 } },
  'Empty Trash asks once, says it cannot be undone, and keeps Cancel next to the red answer.',
);
export const TrashEmpty = still({ path: 'trash', purged: ['blurry', 'draft'] }, 'An empty Trash says what it is for.');
export const EmptyFolder = still({ path: '~/Videos' }, 'An empty folder offers its one way forward: a new folder.');
export const Loading = still(
  { load: 'loading' },
  'Reading a folder: placeholders shaped like the grid breathe, so nothing jumps when it lands.',
);
export const LoadingList = still({ load: 'loading', mode: 'list' }, 'Reading in the list: rows shaped like the list.');
export const ReadError = still(
  { load: 'error', path: '~/Documents' },
  'A folder Isla may not read: why, and Try again.',
);

export const Pictures = still(
  { path: '~/Pictures', back: ['~'] },
  'Pictures: folders as big folder glyphs before the pictures, and Back is live.',
);
