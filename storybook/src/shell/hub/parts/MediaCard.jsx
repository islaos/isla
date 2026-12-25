// The hub's music card (shell/panel/MediaCard.qml and MediaSeekBar.qml): art, titles, the transport and a seek bar that lifts under the pointer.
import { useState } from 'react';
import { CircleButton } from '../../../kit/buttons/CircleButton.jsx';
import { glyphs } from '../../../kit/core/glyphs.js';
import { useTween } from '../../../kit/core/use-track.js';
import { FocusRing } from '../../../kit/core/Layers.jsx';
import { Artwork } from '../../../pill/content/bits.jsx';

// MediaCard.qml:25-227 and MediaSeekBar.qml:46-92.
export const mediaSpec = {
  height: 106,
  radius: 22,
  art: 56,
  artRadius: 12,
  title: 15,
  artist: 13,
  play: 40,
  skip: 34,
  spacing: 2,
  right: 14,
  time: 11,
  timeWidth: 38,
  bar: 18,
  groove: 4,
  lifted: 6,
  knob: 12,
  ms: 140,
};

const line = (size, weight, color) => ({
  fontSize: size,
  fontWeight: weight,
  color,
  whiteSpace: 'nowrap',
  overflow: 'hidden',
  textOverflow: 'ellipsis',
  lineHeight: 1.25,
});

// The groove: 4 px, 6 while the pointer is over it, the fill in ink and a
// 12 px knob that scales in (140 ms OutCubic). Arrow keys seek 5%.
function SeekBar({ fraction, onSeek }) {
  const [hot, setHot] = useState(false);
  const [keyed, setKeyed] = useState(false);
  const ring = useTween(keyed, 120);
  const lift = useTween(hot, mediaSpec.ms);
  const h = mediaSpec.groove + (mediaSpec.lifted - mediaSpec.groove) * lift;
  const seekAt = (e) => {
    const r = e.currentTarget.getBoundingClientRect();
    onSeek?.(Math.max(0, Math.min(1, (e.clientX - r.left) / r.width)));
  };
  const key = (e) => {
    const d = { ArrowRight: 0.05, ArrowLeft: -0.05 }[e.key];
    if (d) onSeek?.(Math.max(0, Math.min(1, fraction + d)));
  };
  return (
    <div
      role="slider"
      tabIndex={0}
      aria-label="Seek"
      aria-valuemin={0}
      aria-valuemax={100}
      aria-valuenow={Math.round(fraction * 100)}
      onPointerEnter={() => setHot(true)}
      onPointerLeave={() => setHot(false)}
      onPointerDown={seekAt}
      onKeyDown={key}
      onFocus={(e) => {
        setHot(true);
        setKeyed(e.currentTarget.matches(':focus-visible'));
      }}
      onBlur={() => {
        setHot(false);
        setKeyed(false);
      }}
      style={{ position: 'relative', flex: 1, height: mediaSpec.bar, cursor: 'pointer', outline: 'none' }}
    >
      <div
        style={{
          position: 'absolute',
          left: 0,
          right: 0,
          top: (mediaSpec.bar - h) / 2,
          height: h,
          borderRadius: 3,
          background: 'var(--isla-fillPress)',
          overflow: 'hidden',
        }}
      >
        <div style={{ width: `${fraction * 100}%`, height: '100%', background: 'var(--isla-ink)' }} />
      </div>
      <div
        style={{
          position: 'absolute',
          left: `${fraction * 100}%`,
          top: (mediaSpec.bar - mediaSpec.knob) / 2,
          width: mediaSpec.knob,
          height: mediaSpec.knob,
          marginLeft: -mediaSpec.knob / 2,
          borderRadius: '50%',
          background: 'var(--isla-ink)',
          transform: `scale(${lift})`,
        }}
      />
      <FocusRing level={ring} radius={9} offset={0} />
    </div>
  );
}

// `media` ({title, artist, elapsed, length, fraction, playing});
// `onToggle()`, `onSkip(dir)`, `onSeek(fraction)`.
export function MediaCard({ media, onToggle, onSkip, onSeek, bind = () => ({}) }) {
  const m = mediaSpec;
  const time = {
    fontSize: m.time,
    color: 'var(--isla-inkDim)',
    fontVariantNumeric: 'tabular-nums',
    width: m.timeWidth,
    flex: 'none',
  };
  return (
    <div style={{ position: 'relative', height: m.height, borderRadius: m.radius, background: 'var(--isla-raised)' }}>
      <Artwork size={m.art} radius={m.artRadius} style={{ position: 'absolute', left: 12, top: 12 }} />
      <div
        style={{
          position: 'absolute',
          left: 80,
          top: 12,
          height: m.art,
          right: m.right + m.skip * 2 + m.play + 2 * m.spacing + 12,
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'center',
          gap: 2,
        }}
      >
        <span style={line(m.title, 700, 'var(--isla-ink)')}>{media.title}</span>
        <span style={line(m.artist, 400, 'var(--isla-inkDim)')}>{media.artist}</span>
      </div>
      <div
        role="group"
        aria-label="Playback"
        style={{
          position: 'absolute',
          right: m.right,
          top: 12,
          height: m.art,
          display: 'flex',
          alignItems: 'center',
          gap: m.spacing,
        }}
      >
        <CircleButton
          glyph={glyphs.previous}
          label="Previous"
          size={m.skip}
          variant="quiet"
          onPress={() => onSkip?.(-1)}
          {...bind(0)}
        />
        <CircleButton
          glyph={media.playing ? glyphs.pause : glyphs.play}
          label={media.playing ? 'Pause' : 'Play'}
          size={m.play}
          onPress={onToggle}
          {...bind(1)}
        />
        <CircleButton
          glyph={glyphs.next}
          label="Next"
          size={m.skip}
          variant="quiet"
          onPress={() => onSkip?.(1)}
          {...bind(2)}
        />
      </div>
      <div
        style={{
          position: 'absolute',
          left: 12,
          right: m.right,
          top: 12 + m.art + 8,
          height: m.bar,
          display: 'flex',
          alignItems: 'center',
          gap: 4,
        }}
      >
        <span style={time}>{media.elapsed}</span>
        <SeekBar fraction={media.fraction} onSeek={onSeek} />
        <span style={{ ...time, textAlign: 'right' }}>{media.length}</span>
      </div>
    </div>
  );
}
