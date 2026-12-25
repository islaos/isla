// Apps/YouTube Music/Flows: play a song from search, open an album and play it, queue a song from the menu and see it in Up next, and the whole page live.
import { mediaGlyphs } from '../../parts/Transport.jsx';
import { YtStory, ytMenuAt, ytScript } from '../YtStage.jsx';

export default {
  title: 'Apps/YouTube Music/Flows',
  component: YtStory,
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

const home = { page: 'home', open: null, query: '', back: null };

export const PlayASong = {
  args: {
    script: ytScript({}, [
      { at: 0.6, state: { page: 'search', query: 'ket', back: home } },
      { at: 1.0, state: { query: 'kettle' } },
      {
        at: 2.0,
        state: {
          track: 'kettle',
          context: 'quietWeather',
          pos: 0,
          posAt: 2.0,
          playing: true,
          recent: ['kettle', 'lumen drift', 'maré'],
        },
      },
      { at: 3.4, state: { page: 'player', back: { page: 'search', open: null, query: 'kettle', back: home } } },
    ]),
    caption: 'Type in the pill, play the song from its result, then open it from the bar.',
  },
  parameters: { isla: { end: 5 } },
};

export const OpenAlbum = {
  args: {
    script: ytScript({}, [
      { at: 0.8, state: { page: 'open', open: { kind: 'album', id: 'quietWeather' }, back: home } },
      { at: 2.0, state: { track: 'frost', context: 'quietWeather', pos: 0, posAt: 2.0, playing: true } },
      { at: 3.6, state: { ...home } },
    ]),
    caption: 'A card on Home opens its album, Play starts it from the top, Back returns home.',
  },
  parameters: { isla: { end: 5 } },
};

export const QueueASong = {
  args: {
    script: ytScript({ queue: [] }, [
      { at: 0.6, state: { menu: ytMenuAt({ trackId: 'weightless', context: 'weightless' }, 300, 190) } },
      {
        at: 1.6,
        state: {
          menu: null,
          queue: ['weightless'],
          toast: { text: 'Added Weightless to the queue', glyph: mediaGlyphs.queue, tone: 'neutral', at: 1.6 },
        },
      },
      { at: 2.8, state: { page: 'player', panel: 'next', back: home } },
      {
        at: 4.6,
        state: {
          queue: [],
          toast: {
            text: 'Removed Weightless from the queue',
            glyph: mediaGlyphs.playlistRemove,
            tone: 'neutral',
            at: 4.6,
          },
          undo: { queue: ['weightless'] },
        },
      },
      { at: 6.0, state: { queue: ['weightless'], toast: null, undo: null } },
    ]),
    caption: 'Right click a quick pick, Add to queue, see it in Up next, remove it, then Undo.',
  },
  parameters: { isla: { end: 7.5 } },
};

export const Interactive = {
  args: {
    script: ytScript(),
    interactive: true,
    caption:
      'Everything works: the guide, search, cards, rows (right click too), the bar, Up next, Lyrics and Related. Esc goes back.',
  },
  parameters: { isla: { end: 1 } },
};
