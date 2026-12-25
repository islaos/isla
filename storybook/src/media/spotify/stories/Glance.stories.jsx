// Apps/Spotify/Glance: the song on the resting island (32 tall, or the 56 tall row), the island opening from it to the player, and the hub's media card playing the same song.
import { MediaCard } from '../../../shell/hub/parts/MediaCard.jsx';
import { Desk } from '../../../shell/launch/Island.jsx';
import { tracks, clockOf } from '../../data/catalog.js';
import { SpotifyStory, spotifyScript, spotifyStill, stageWidth } from '../SpotifyStage.jsx';

export default {
  title: 'Apps/Spotify/Glance',
  component: SpotifyStory,
  parameters: { isla: { end: 1.2 } },
  argTypes: {
    script: { table: { disable: true } },
    interactive: { table: { disable: true } },
    forced: { table: { disable: true } },
  },
};

export const Compact = spotifyStill({ view: 'glance' }, 'At rest: the cover, the song and the waveform, 32 tall.', {
  height: 140,
});
export const CompactPaused = spotifyStill({ view: 'glance', playing: false }, 'Paused: the waveform stills and dims.', {
  height: 140,
});
export const Row = spotifyStill(
  { view: 'glance', glance: 'row' },
  'The glance as the page on screen: artist under the song, play and next at hand.',
  { height: 160 },
);

export const OpenAndFold = {
  args: {
    script: spotifyScript({ view: 'glance' }, [
      { at: 0.6, state: { view: 'player' } },
      { at: 2.6, state: { view: 'glance' } },
    ]),
    caption: 'The glance opens into the player: one cover grows from 22 to 72 px as the island does, then folds back.',
    height: 320,
  },
  parameters: { isla: { end: 3.8 } },
};

export const Interactive = {
  args: {
    script: spotifyScript({ view: 'glance', glance: 'row' }),
    interactive: true,
    height: 560,
    caption: 'Play and next work on the glance; anywhere else opens the player. Esc folds it back.',
  },
};

const sal = tracks.sal;

// The hub's music card from shell/hub, fed the same fictional song.
export const HubMediaCard = {
  render: () => (
    <Desk
      height={200}
      style={{ width: stageWidth, margin: '0 auto', borderRadius: 18, display: 'grid', placeItems: 'center' }}
    >
      <div
        style={{
          width: 400,
          padding: 12,
          borderRadius: 30,
          background: 'var(--isla-sheet)',
          boxShadow: '0 12px 32px var(--isla-shadow)',
        }}
      >
        <MediaCard
          media={{
            title: sal.title,
            artist: sal.artist,
            elapsed: clockOf(74),
            length: clockOf(sal.length),
            fraction: 74 / sal.length,
            playing: true,
          }}
        />
      </div>
    </Desk>
  ),
  parameters: { isla: { timeline: false } },
};
