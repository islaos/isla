// The player's volume (player/VolumeControl.qml): a 32 px mute button and an 88 px slider whose percent shows in a tip while it is held or hovered.
import { useState } from 'react';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { Slider } from '../../../kit/controls/Slider.jsx';

const glyphFor = (v, muted) =>
  muted || v === 0
    ? glyphs.volumeOff
    : v < 0.34
      ? glyphs.volumeLow
      : v < 0.67
        ? glyphs.volumeMedium
        : glyphs.volumeHigh;

// `value` 0..1, `muted`, `onChange(next)`, `onMute()`.
export function Volume({ value, muted, onChange, onMute }) {
  const [hot, setHot] = useState(false);
  const shown = muted ? 0 : value;
  return (
    <div
      style={{ display: 'flex', alignItems: 'center', gap: 4 }}
      onPointerEnter={() => setHot(true)}
      onPointerLeave={() => setHot(false)}
      onFocus={() => setHot(true)}
      onBlur={() => setHot(false)}
    >
      <CircleButton
        glyph={glyphFor(value, muted)}
        label={muted ? 'Unmute' : 'Mute'}
        size={32}
        variant="quiet"
        onPress={onMute}
      />
      <div style={{ position: 'relative' }}>
        <Slider value={shown} onChange={onChange} label="Volume" width={88} />
        {hot ? (
          <span
            aria-hidden="true"
            style={{
              position: 'absolute',
              left: `${shown * 100}%`,
              bottom: 26,
              transform: 'translateX(-50%)',
              height: 22,
              padding: '0 8px',
              borderRadius: 11,
              background: 'var(--isla-tip)',
              color: 'var(--isla-tipInk)',
              fontSize: 11,
              fontWeight: 700,
              lineHeight: '22px',
              fontVariantNumeric: 'tabular-nums',
              pointerEvents: 'none',
              whiteSpace: 'nowrap',
            }}
          >
            {Math.round(shown * 100)}%
          </span>
        ) : null}
      </div>
    </div>
  );
}
