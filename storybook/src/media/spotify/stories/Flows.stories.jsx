// Apps/Spotify/Flows: play a song from search, open an album from the player and play into it, queue a song from its menu and take it back, and the whole app to drive by hand.
import { glyphs } from '../../../kit/core/glyphs.js';
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { SpotifyStory, menuAt, spotifyScript } from '../SpotifyStage.jsx';

export default {
  title: 'Apps/Spotify/Flows',
  component: SpotifyStory,
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

const toast = (at, text, glyph, tone = 'neutral') => ({ toast: { at, text, glyph, tone } });

export const PlayASong = {
  args: {
    script: spotifyScript({}, [
      { at: 0.6, state: { view: 'browse' } },
      { at: 1.4, state: { query: 'lu' } },
      { at: 1.7, state: { query: 'lumen' } },
      { at: 2.3, state: { selected: 2 } },
      { at: 2.9, state: { track: 'prism', context: 'glassHorizon', pos: 0, posAt: 2.9, playing: true } },
      { at: 4.2, state: { view: 'player' } },
    ]),
    caption:
      'Search opens from the player, the cover flies to the mini player; a search, a pick, the new cover crossfades in, and back to the player.',
  },
  parameters: { isla: { end: 5.6 } },
};

export const OpenAlbum = {
  args: {
    script: spotifyScript({}, [
      { at: 0.8, state: { view: 'browse', drill: { kind: 'album', id: 'correnteza' } } },
      { at: 2.2, state: { selected: 3 } },
      { at: 2.7, state: { track: 'areia', pos: 0, posAt: 2.7, playing: true } },
      { at: 3.9, state: { view: 'player' } },
    ]),
    caption:
      'The album name in the player opens the album; the fourth song plays, its row takes the equalizer, and the player returns.',
  },
  parameters: { isla: { end: 5.2 } },
};

const satellite = { key: 't-satellite-', trackId: 'satellite', title: 'Slow Satellite' };

export const QueueASong = {
  args: {
    script: spotifyScript({ view: 'browse' }, [
      { at: 0.8, state: { menu: menuAt(satellite, 380, 330) } },
      {
        at: 1.9,
        state: {
          menu: null,
          queue: ['cafe', 'weightless', 'satellite'],
          ...toast(1.9, 'Added Slow Satellite to the queue', mediaGlyphs.queue),
        },
      },
      { at: 3.0, state: { tab: 'queue' } },
      {
        at: 4.3,
        state: {
          queue: ['weightless', 'satellite'],
          ...toast(4.3, 'Removed Café Frio from the queue', glyphs.close),
          undo: { queue: ['cafe', 'weightless', 'satellite'] },
        },
      },
      { at: 5.6, state: { queue: ['cafe', 'weightless', 'satellite'], undo: null, toast: null } },
    ]),
    caption:
      'Right click a song, Add to queue, a toast confirms; the Queue chip counts it. Removing one offers Undo, and Undo puts it back where it was.',
  },
  parameters: { isla: { end: 6.8 } },
};

export const Interactive = {
  args: {
    script: spotifyScript({ view: 'glance', glance: 'row' }),
    interactive: true,
    height: 600,
    caption:
      'The whole app: open the glance, search, browse tabs and pages, right click any row, queue, open lyrics. Esc steps back a level.',
  },
  parameters: { isla: { end: 1.2 } },
};
