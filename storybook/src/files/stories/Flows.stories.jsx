// Apps/Files/Flows stories: browse from Home to a folder, select a picture, rename it and open it in the Viewer; and the Interactive Files app.
import { FilesStory, indexIn, scriptOf } from '../FilesStory.jsx';
import { thumbFromCentre } from '../data/layout.js';
import { trip } from '../data/tree.js';

export default {
  title: 'Apps/Files/Flows',
  component: FilesStory,
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const name = 'lighthouse-at-dusk';
const typed = (from, step = 0.07) =>
  Array.from({ length: Math.ceil(name.length / 3) }, (_, i) => ({
    at: +(from + i * step).toFixed(2),
    state: { renameText: `${name.slice(0, (i + 1) * 3)}.jpg`, renameSelect: false },
  }));
const renamed = { renamed: { lighthouse: `${name}.jpg` } };
const at = indexIn(renamed, 'lighthouse');

// Home, Pictures, the trip, a click, F2, a new name typed, Enter, a
// double click: the island turns from the browser into the Viewer.
export const BrowseRenameOpen = {
  name: 'Browse, rename, open',
  args: {
    script: scriptOf({ path: '~' }, [
      { at: 0.8, state: { path: '~/Pictures', back: ['~'] } },
      { at: 1.8, state: { path: trip, back: ['~', '~/Pictures'] } },
      { at: 2.7, state: { selected: ['lighthouse'], anchor: 'lighthouse' } },
      { at: 3.3, state: { renaming: 'lighthouse', renameText: 'lighthouse.jpg', renameSelect: true } },
      ...typed(3.8),
      { at: 4.9, state: { renaming: null, ...renamed } },
      { at: 5.8, state: { view: 'viewer', open: 'lighthouse', from: thumbFromCentre(at) } },
    ]),
    caption:
      'Home, Pictures, Trip to the coast; select lighthouse.jpg, F2, type "lighthouse-at-dusk", Enter; double click and the picture grows into the Viewer.',
  },
  parameters: { isla: { end: 7.6 } },
};

export const Interactive = {
  args: {
    script: scriptOf({ path: '~', back: [] }),
    interactive: true,
    caption:
      'Click a place or a crumb, double click folders and pictures, Ctrl and Shift click, drag onto a place or folder, right click anything. F2 rename, Del trash, Ctrl Shift N new folder, type to search, Alt Left back.',
  },
  parameters: { isla: { end: 1 } },
};
