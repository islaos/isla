// The mini player under the browse pane: a raised card where the flying cover lands, the song and artist, a 36 px play, next, and a 2 px progress line; the card itself opens the player.
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { FocusRing, StateFills, bare } from '../../../kit/core/Layers.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { usePressable } from '../../../kit/core/use-press.js';
import { tracks } from '../../data/catalog.js';
import { Equalizer } from '../../parts/Equalizer.jsx';
import { PlayButton } from '../../parts/Transport.jsx';
import { elapsedAt } from '../spotify-model.js';

export const miniSpec = { radius: 18, art: 40, textX: 60, play: 36, skip: 32, line: 2 };

// `state`, `time`; `on` ({open, toggle, next}); `forced` press looks.
export function MiniPlayer({ state, time, on = {}, forced }) {
  const { handlers, look } = usePressable({ forced }, 'row');
  if (state.nothing) {
    return (
      <div
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: miniSpec.radius,
          border: '1px dashed var(--isla-fillHover)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontSize: 12.5,
          color: 'var(--isla-inkDim)',
        }}
      >
        Pick a song and it plays here
      </div>
    );
  }
  const track = tracks[state.track];
  const k = elapsedAt(state, time) / track.length;
  return (
    <div
      style={{
        position: 'absolute',
        inset: 0,
        borderRadius: miniSpec.radius,
        background: 'var(--isla-raised)',
        overflow: 'hidden',
      }}
    >
      <button
        type="button"
        aria-label={`Now playing: ${track.title} by ${track.artist}. Open the player`}
        onClick={on.open}
        {...handlers}
        style={{ ...bare, position: 'absolute', inset: 0, borderRadius: miniSpec.radius, cursor: 'pointer' }}
      >
        <StateFills hover={look.hover} press={look.press} radius={miniSpec.radius} />
        <FocusRing level={look.focus} radius={miniSpec.radius - 2} offset={-2} />
      </button>
      <div
        style={{
          position: 'absolute',
          left: miniSpec.textX,
          right: 104,
          top: 0,
          bottom: 0,
          display: 'grid',
          alignContent: 'center',
          gap: 1,
          pointerEvents: 'none',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, minWidth: 0 }}>
          <span
            style={{
              fontSize: 14,
              fontWeight: 700,
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {track.title}
          </span>
          {state.playing ? <Equalizer time={time} playing size={12} /> : null}
        </div>
        <span
          style={{
            fontSize: 12.5,
            color: 'var(--isla-inkDim)',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {track.artist}
        </span>
      </div>
      <div
        style={{ position: 'absolute', right: 12, top: 0, bottom: 0, display: 'flex', alignItems: 'center', gap: 6 }}
      >
        <PlayButton playing={state.playing} onPress={on.toggle} size={miniSpec.play} />
        <CircleButton glyph={glyphs.next} label="Next" size={miniSpec.skip} variant="quiet" onPress={on.next} />
      </div>
      <div
        aria-hidden="true"
        style={{
          position: 'absolute',
          left: 14,
          right: 14,
          bottom: 0,
          height: miniSpec.line,
          borderRadius: 1,
          background: 'var(--isla-fill)',
          overflow: 'hidden',
        }}
      >
        <div
          style={{
            width: '100%',
            height: '100%',
            background: 'var(--isla-ink)',
            opacity: 0.7,
            transformOrigin: 'left',
            transform: `scaleX(${k})`,
          }}
        />
      </div>
    </div>
  );
}
