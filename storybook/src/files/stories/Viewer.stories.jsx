// Apps/Viewer/Viewer stories: a picture, a portrait, the info panel, a video playing and paused, Trash with Undo, the island growing from the pill, a picture zooming out of the grid, and the Interactive Viewer.
import { glyphs } from '../../kit/core/glyphs.js';
import { FilesStory, indexIn, scriptOf, still } from '../FilesStory.jsx';
import { thumbFromCentre } from '../data/layout.js';

export default {
  title: 'Apps/Viewer/Viewer',
  component: FilesStory,
  parameters: { isla: { end: 1 } },
  argTypes: { script: { table: { disable: true } }, interactive: { table: { disable: true } } },
};

const viewing = (open, more = {}) => ({ view: 'viewer', open, selected: [open], anchor: open, from: null, ...more });

export const Picture = still(
  viewing('lighthouse'),
  'A picture: the head with its folder position, the picture fitted in the well, the folder in the strip with the current one ringed.',
);
export const Portrait = still(viewing('boats'), 'A portrait picture: the island narrows to it and the strip follows.');
export const Info = still(
  viewing('lighthouse', { info: true }),
  'I opens the info panel beside the well: the facts, Show in Isla Files and Copy path.',
);
export const VideoPlaying = {
  ...still(
    viewing('waves', { playing: { at: 0, from: 12 } }),
    'A video playing: the transport under the well, the knob moving on the story clock.',
  ),
  parameters: { isla: { end: 4 } },
};
export const VideoPaused = still(
  viewing('ferry', { position: 41 }),
  'A video paused: the play mark over the picture, the time held at 0:41.',
);

export const TrashUndo = {
  name: 'Trash with undo',
  args: {
    script: scriptOf(viewing('lighthouse'), [
      {
        at: 0.8,
        state: {
          ...viewing('pier'),
          removed: ['lighthouse'],
          undoOf: { removed: [], open: 'lighthouse', view: 'viewer', selected: ['lighthouse'] },
          toast: { text: 'Moved lighthouse.jpg to Trash', glyph: glyphs.trash, tone: 'neutral', undo: true, at: 0.8 },
        },
      },
      { at: 3.2, state: { ...viewing('lighthouse'), removed: [], undoOf: null, toast: null } },
    ]),
    caption: 'Delete in the Viewer: the next picture takes the well, the strip closes the gap, Undo brings it back.',
  },
  parameters: { isla: { end: 4.4 } },
};

// The pill's thumbnail, centre-relative: a 143 wide pill, the thumb 6 in.
const pillThumb = { dx: -143 / 2 + 6, y: 6, w: 20, h: 20 };

export const Grow = {
  name: 'Grow from the pill',
  args: {
    script: scriptOf({ view: 'rest', open: 'lighthouse' }, [
      { at: 0.8, state: viewing('lighthouse', { from: pillThumb }) },
    ]),
    caption:
      'The pill with the last picture grows into the Viewer: the picture leaves its 20 px thumbnail for the well while the island takes its shape.',
    height: 680,
  },
  parameters: { isla: { end: 2.4 } },
};

const at = indexIn({}, 'lighthouse');

export const ZoomFromGrid = {
  name: 'Zoom from the grid',
  args: {
    script: scriptOf({}, [
      { at: 0.5, state: { selected: ['lighthouse'], anchor: 'lighthouse' } },
      { at: 1.0, state: viewing('lighthouse', { from: thumbFromCentre(at) }) },
      { at: 3.0, state: { view: 'files' } },
    ]),
    caption:
      'Double click a picture: it flies from its thumbnail to the well as the island turns into the Viewer; Esc sends it back.',
  },
  parameters: { isla: { end: 4.2 } },
};

export const Interactive = {
  args: {
    script: scriptOf(viewing('lighthouse')),
    interactive: true,
    caption:
      'Left and Right page, Space plays a video, I info, M sound, F shows it in Files, Delete moves it to the Trash, Esc closes to Files.',
  },
};
