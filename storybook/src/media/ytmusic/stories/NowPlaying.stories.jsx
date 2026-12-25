// Apps/YouTube Music/Now Playing: the page the player bar opens (no video, ever): the cover over its own light, and Up next, Lyrics and Related in the side panel; seeking on the bar and the bar with nothing playing.
import { YtStory, ytScript, ytStill } from '../YtStage.jsx';

export default {
  title: 'Apps/YouTube Music/Now Playing',
  component: YtStory,
  parameters: { isla: { end: 1.2 } },
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

const home = { page: 'home', open: null, query: '', back: null };

export const UpNext = ytStill(
  { page: 'player', back: home },
  'Up next: what plays now, your queue, the rest of the album, then Autoplay.',
);
export const Lyrics = {
  args: {
    script: ytScript({ page: 'player', panel: 'lyrics', back: home, track: 'sal', context: 'correnteza', pos: 14 }),
    caption:
      'Synced lyrics in the side panel: the current line in ink rides up as the song moves; press a line to jump.',
  },
  parameters: { isla: { end: 12 } },
};
export const NoLyrics = ytStill(
  { page: 'player', panel: 'lyrics', back: home },
  'A song without lyrics says so in the panel, not with a blank.',
);
export const Related = ytStill(
  { page: 'player', panel: 'related', back: home },
  'Related: artists you might like and more from this one.',
);
export const Seeking = ytStill(
  {},
  'Seeking on the bar: the groove thickens to 6 px, the knob grows in and the time under the pointer rides above it.',
  { forced: { scrub: { hover: 0.62 } } },
);
export const NothingPlaying = ytStill(
  { nothing: true, playing: false },
  'Nothing playing: the bar keeps its place with a dashed cover and the controls off.',
);
export const OpenFromGlance = {
  args: {
    script: ytScript({ view: 'glance' }, [{ at: 0.6, state: { view: 'app' } }]),
    caption: 'From the resting glance the island grows into the window, and the page fades in after it.',
    height: 680,
  },
  parameters: { isla: { end: 2 } },
};
