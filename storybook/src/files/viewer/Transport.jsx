// A video's transport under the well: Play or Pause, the time, the seek track with its knob, the length, and sound.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { clockOf } from '../data/format.js';

// ViewerFrame.qml transport: radius 22, Play 36, times 44 wide 13 bold,
// the seek track 6 high radius 3. Proposed: a 14 knob that shows where a
// press will land, and the track a slider the arrows move by 5 s.
export const transportSpec = {
  radius: 22,
  play: 36,
  time: 44,
  text: 13,
  track: 6,
  knob: 14,
  padX: 8,
  gap: 10,
  step: 5,
};

function Track({ fraction, duration, position, onSeek }) {
  const s = transportSpec;
  const at = (e) => {
    const box = e.currentTarget.getBoundingClientRect();
    onSeek?.(Math.max(0, Math.min(1, (e.clientX - box.left) / box.width)) * duration);
  };
  const keys = (e) => {
    const d = { ArrowLeft: -s.step, ArrowRight: s.step, Home: -duration, End: duration }[e.key];
    if (d == null) return;
    e.preventDefault();
    e.stopPropagation();
    onSeek?.(Math.max(0, Math.min(duration, position + d)));
  };
  return (
    <span
      role="slider"
      tabIndex={0}
      aria-label="Seek"
      aria-valuemin={0}
      aria-valuemax={duration}
      aria-valuenow={Math.round(position)}
      aria-valuetext={`${clockOf(position)} of ${clockOf(duration)}`}
      onPointerDown={at}
      onKeyDown={keys}
      style={{ position: 'relative', flex: 1, height: 28, cursor: 'pointer', outlineOffset: 2, borderRadius: 8 }}
    >
      <span
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          top: (28 - s.track) / 2,
          height: s.track,
          borderRadius: s.track / 2,
          background: 'var(--isla-fill)',
        }}
      />
      <span
        style={{
          position: 'absolute',
          left: 0,
          width: `${fraction * 100}%`,
          top: (28 - s.track) / 2,
          height: s.track,
          borderRadius: s.track / 2,
          background: 'var(--isla-accent)',
        }}
      />
      <span
        style={{
          position: 'absolute',
          left: `calc(${fraction * 100}% - ${s.knob / 2}px)`,
          top: (28 - s.knob) / 2,
          width: s.knob,
          height: s.knob,
          borderRadius: '50%',
          background: 'var(--isla-knob)',
          boxShadow: '0 1px 3px var(--isla-shadow)',
        }}
      />
    </span>
  );
}

// `item` ({duration}), `position` in seconds, `playing`, `muted`, `act`
// ({play, seek, mute}).
export function Transport({ item, position, playing, muted, act = {} }) {
  const s = transportSpec;
  const duration = item.duration ?? 0;
  const time = {
    width: s.time,
    flex: 'none',
    fontSize: s.text,
    fontWeight: 700,
    fontVariantNumeric: 'tabular-nums',
    color: 'var(--isla-ink)',
    textAlign: 'center',
  };
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: s.gap,
        height: '100%',
        padding: `0 ${s.padX}px`,
        boxSizing: 'border-box',
        borderRadius: s.radius,
        background: 'var(--isla-raised)',
      }}
    >
      <CircleButton
        glyph={playing ? 0xf03e4 : 0xf040a}
        label={playing ? 'Pause (Space)' : 'Play (Space)'}
        size={s.play}
        variant="solid"
        onPress={act.play}
      />
      <span style={time}>{clockOf(position)}</span>
      <Track fraction={duration ? position / duration : 0} duration={duration} position={position} onSeek={act.seek} />
      <span style={{ ...time, color: 'var(--isla-inkDim)' }}>{clockOf(duration)}</span>
      <CircleButton
        glyph={muted ? glyphs.volumeOff : glyphs.volumeHigh}
        label={muted ? 'Sound on (M)' : 'Mute (M)'}
        size={s.play}
        variant={muted ? 'toggled' : 'quiet'}
        onPress={act.mute}
      />
    </div>
  );
}
