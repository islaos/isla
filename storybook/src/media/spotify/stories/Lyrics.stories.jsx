// Apps/Spotify/Lyrics: synced lines that follow the song, the instrumental break, a song with none, and the lyrics opening from the player's strip.
import { SpotifyStory, spotifyScript, spotifyStill } from '../SpotifyStage.jsx';

export default {
  title: 'Apps/Spotify/Lyrics',
  component: SpotifyStory,
  parameters: { isla: { end: 1.2 } },
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

export const Synced = spotifyStill(
  { view: 'lyrics', pos: 42, playing: false },
  'The current line in ink at the reading line; sung lines go faint, the ones ahead stay dim. Any line seeks to it.',
);
export const Break = spotifyStill(
  { view: 'lyrics', pos: 32.5, playing: false },
  'An instrumental break: three dots that fill as it runs out.',
);
export const NoLyrics = spotifyStill(
  { view: 'lyrics', track: 'cafe', context: 'cafeFrio' },
  'A song without lyrics keeps the view, says so, and keeps the seek row.',
);

export const Following = {
  args: {
    script: spotifyScript({ view: 'lyrics', pos: 9 }),
    caption: 'Story time is song time: each new line rides up to the reading line over 450 ms.',
  },
  parameters: { isla: { end: 22 } },
};

export const FromTheStrip = {
  args: {
    script: spotifyScript({ pos: 40 }, [
      { at: 0.8, state: { view: 'lyrics' } },
      { at: 3.4, state: { view: 'player' } },
    ]),
    caption: 'The strip opens the lyrics: the island grows, the cover flies to the header, the lines follow it in.',
  },
  parameters: { isla: { end: 4.6 } },
};
