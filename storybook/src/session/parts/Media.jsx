// The lock's media group (shell/lock/form/MediaGroup.qml): the track playing, on a raised row with a play button.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { Glyph } from '../../pill/content/bits.jsx';

// `track` ({title, artist}), `playing`, `onToggle`.
export function Media({ track, playing, onToggle }) {
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        height: 56,
        padding: '0 8px 0 8px',
        borderRadius: 22,
        background: 'var(--isla-raised)',
      }}
    >
      <div
        style={{
          width: 40,
          height: 40,
          borderRadius: 10,
          background: 'var(--isla-fill)',
          display: 'grid',
          placeItems: 'center',
        }}
      >
        <Glyph code={glyphs.music} size={18} color="var(--isla-inkDim)" />
      </div>
      <div style={{ flex: 1, minWidth: 0, display: 'grid' }}>
        <span
          style={{ fontSize: 13, fontWeight: 700, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}
        >
          {track.title}
        </span>
        <span style={{ fontSize: 12, color: 'var(--isla-inkDim)' }}>{track.artist}</span>
      </div>
      <CircleButton
        glyph={playing ? glyphs.pause : glyphs.play}
        label={playing ? 'Pause' : 'Play'}
        size={36}
        variant="quiet"
        onPress={onToggle}
      />
    </div>
  );
}
