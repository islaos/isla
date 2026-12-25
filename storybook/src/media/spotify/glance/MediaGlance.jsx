// The media glance on the resting island: 32 tall with the song and a moving waveform, or the 56 tall row with the artist, play and next; the flying cover sits at its left and a press opens the player.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { FocusRing, bare } from '../../../kit/core/Layers.jsx';
import { usePressable } from '../../../kit/core/use-press.js';
import { Waveform } from '../../../pill/content/bits.jsx';
import { tracks } from '../../data/catalog.js';
import { PlayButton } from '../../parts/Transport.jsx';
import { spotifySpec } from '../spotify-model.js';

const clip = { whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' };

// `state`, `time`, `width` the body's; `on` ({open, toggle, next}).
export function MediaGlance({ state, time, width, on = {} }) {
  const row = state.glance === 'row';
  const g = spotifySpec.glance[row ? 'row' : 'compact'];
  const track = tracks[state.track];
  const { handlers, look } = usePressable({}, 'row');
  const left = (width - g.w) / 2;
  const label = `${state.playing ? 'Playing' : 'Paused'}: ${track.title} by ${track.artist}. Open the player`;
  return (
    <div style={{ position: 'absolute', left, top: 0, width: g.w, height: g.h }}>
      <button
        type="button"
        aria-label={label}
        onClick={on.open}
        {...handlers}
        style={{ ...bare, position: 'absolute', inset: 0, borderRadius: g.r, cursor: 'pointer' }}
      >
        <FocusRing level={look.focus} radius={g.r - 2} offset={-2} />
      </button>
      {row ? (
        <>
          <div
            style={{
              position: 'absolute',
              left: 60,
              right: 96,
              top: 0,
              bottom: 0,
              display: 'grid',
              alignContent: 'center',
              pointerEvents: 'none',
            }}
          >
            <span style={{ ...clip, fontSize: 14, fontWeight: 700, color: 'var(--isla-ink)' }}>{track.title}</span>
            <span style={{ ...clip, fontSize: 12.5, color: 'var(--isla-inkDim)' }}>{track.artist}</span>
          </div>
          <div
            style={{
              position: 'absolute',
              right: 14,
              top: 0,
              bottom: 0,
              display: 'flex',
              alignItems: 'center',
              gap: 4,
            }}
          >
            <PlayButton playing={state.playing} onPress={on.toggle} size={34} />
            <CircleButton glyph={glyphs.next} label="Next" size={32} variant="quiet" onPress={on.next} />
          </div>
        </>
      ) : (
        <div
          style={{
            position: 'absolute',
            left: 36,
            right: 12,
            top: 0,
            bottom: 0,
            display: 'flex',
            alignItems: 'center',
            gap: 10,
            pointerEvents: 'none',
          }}
        >
          <span style={{ ...clip, flex: 1, fontSize: 13, fontWeight: 600, color: 'var(--isla-ink)' }}>
            {track.title}
          </span>
          <span style={{ opacity: state.playing ? 1 : 0.4 }}>
            <Waveform time={state.playing ? time : 0} bars={4} height={12} />
          </span>
        </div>
      )}
    </div>
  );
}
