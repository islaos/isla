// Apps/Spotify/Now Playing: the player in the island, its controls lit, the seek row under the pointer, the lyric strip and the player with nothing to play.
import { SpotifyStory, spotifyStill } from '../SpotifyStage.jsx';

export default {
  title: 'Apps/Spotify/Now Playing',
  component: SpotifyStory,
  parameters: { isla: { end: 1.2 } },
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

export const Playing = spotifyStill(
  {},
  'The player: the cover with its aura, the title with like and device, the lyric line in time with the song, seek, transport and volume.',
  { height: 300 },
);
export const WithoutStrip = spotifyStill(
  { strip: false },
  'Without the lyric strip the island is 200 tall and the seek row moves up.',
  { height: 260 },
);
export const Paused = spotifyStill(
  { playing: false, pos: 96 },
  'Paused: the play glyph swaps back, the playhead holds.',
  { height: 300 },
);
export const Controls = spotifyStill(
  { shuffle: true, repeat: 'one', liked: ['sal'], muted: true },
  'Shuffle and repeat one lit in the accent with their dot, the heart filled, the volume muted.',
  { height: 300 },
);
export const Seeking = spotifyStill(
  { pos: 118, playing: false },
  'Seeking: the groove thickens to 6 px, the knob grows in and a tip reads the time under the pointer.',
  { height: 300, forced: { scrub: { hover: true } } },
);
export const NoLyrics = spotifyStill(
  { track: 'cafe', context: 'cafeFrio' },
  'A song with no lyrics: the strip says so in the faint ink instead of vanishing.',
  { height: 300 },
);
export const NothingPlaying = spotifyStill(
  { nothing: true },
  'Nothing playing: no dead transport, two ways in instead.',
  { height: 280 },
);

export const Interactive = {
  args: {
    script: spotifyStill({}).args.script,
    interactive: true,
    height: 560,
    caption:
      'Play, pause, skip, seek (drag, or arrows by 5 s), like, shuffle, repeat, volume. The title opens the album, the artist the artist page; search, queue and lyrics open their views. Esc folds to the glance.',
  },
};
