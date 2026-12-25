// Apps/Files/Editing stories: rename in place (and a name already taken), a new folder named as it lands, Move to Trash with Undo, and dragging pictures onto a sidebar place.
import { glyphs } from '../../kit/core/glyphs.js';
import { FilesStory, scriptOf, still } from '../FilesStory.jsx';
import { cellOf, frame } from '../data/layout.js';

export default {
  title: 'Apps/Files/Editing',
  component: FilesStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const toast = (text, glyph, at, undo = false, tone = 'success') => ({ text, glyph, tone, undo, at });
const renaming = (id, renameText, more = {}) => ({ selected: [id], anchor: id, renaming: id, renameText, ...more });

export const Rename = still(
  renaming('lighthouse', 'lighthouse.jpg', { renameSelect: true }),
  'F2 opens the field in place with the name selected up to the extension, so typing keeps ".jpg".',
);
export const RenameList = still(
  { mode: 'list', ...renaming('harbour', 'harbour-morning.jpg', { renameSelect: true }) },
  'Rename in the list: the field takes the name column.',
);
export const RenameTaken = still(
  renaming('lighthouse', 'dunes.jpg'),
  'A name already in the folder: the field turns red and says why before Enter, which waits.',
);
export const NewFolder = still(
  {
    path: '~/Pictures',
    added: [
      {
        id: 'new-1',
        name: 'New folder',
        kind: 'folder',
        items: 0,
        parent: '~/Pictures',
        modified: { ago: 0, at: '10:24' },
      },
    ],
    ...renaming('new-1', 'New folder', { renameSelect: true }),
  },
  'Ctrl Shift N: the folder lands in place with its name selected, ready to type.',
);

export const DeleteUndo = {
  name: 'Delete with undo',
  args: {
    script: scriptOf({}, [
      { at: 0.5, state: { selected: ['lighthouse', 'harbour'], anchor: 'lighthouse' } },
      {
        at: 1.4,
        state: {
          selected: [],
          removed: ['lighthouse', 'harbour'],
          undoOf: { removed: [], selected: ['lighthouse', 'harbour'] },
          toast: toast('Moved 2 items to Trash', glyphs.trash, 1.4, true, 'neutral'),
        },
      },
      { at: 3.6, state: { removed: [], selected: ['lighthouse', 'harbour'], undoOf: null, toast: null } },
    ]),
    caption:
      'Two selected, Delete: they leave at once and the toast holds Undo for 5.6 s; Undo brings them back selected.',
  },
  parameters: { isla: { end: 5 } },
};

// Two pictures dragged from the grid onto Pictures in the sidebar. The
// proxy is in the app's coordinates: the body starts at mainX, bodyY.
const c = cellOf(6);
const start = { x: frame.mainX + c.x + c.w / 2, y: frame.bodyY + c.y + 50 };
const target = { x: 120, y: 203 };
const along = (t) => ({
  x: Math.round(start.x + (target.x - start.x) * t),
  y: Math.round(start.y + (target.y - start.y) * t - Math.sin(t * Math.PI) * 40),
});
const pair = ['harbour', 'lighthouse'];

export const Drag = {
  name: 'Drag to a place',
  args: {
    script: scriptOf({ selected: pair, anchor: 'lighthouse' }, [
      ...[0.15, 0.35, 0.55, 0.75, 0.9].map((t, i) => ({
        at: +(0.5 + i * 0.12).toFixed(2),
        state: { drag: { ids: pair, ...along(t) } },
      })),
      { at: 1.2, state: { drag: { ids: pair, ...target, over: 'pictures', overPath: '~/Pictures' } } },
      {
        at: 2.2,
        state: {
          drag: null,
          selected: [],
          moved: { harbour: '~/Pictures', lighthouse: '~/Pictures' },
          toast: toast('Moved 2 items to Pictures', 0xf0252, 2.2, true),
        },
      },
    ]),
    caption:
      'Two pictures dragged: the proxy shows the first with a card behind and the count; Pictures lights up and the chip says "Move to Pictures"; the drop leaves an Undo.',
  },
  parameters: { isla: { end: 4 } },
};

export const DragHeld = still(
  { selected: pair, anchor: 'lighthouse', drag: { ids: pair, ...target, over: 'pictures', overPath: '~/Pictures' } },
  'The drag held over Pictures: the place in the accent, the path to drop named under the proxy.',
);
