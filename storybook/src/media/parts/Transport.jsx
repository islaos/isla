// The transport (player/TransportControls.qml): shuffle, previous, a solid play that swaps its glyph with a short scale and fade, next and repeat; toggles lit in the accent with a 4 px dot.
import { CircleButton } from '../../kit/buttons/CircleButton.jsx';
import { FocusRing, bare } from '../../kit/core/Layers.jsx';
import { glyphs } from '../../kit/core/glyphs.js';
import { usePressable } from '../../kit/core/use-press.js';
import { curves, prefersReducedMotion, useTween } from '../../kit/core/use-track.js';
import { Glyph } from '../../pill/content/bits.jsx';

export const transportSpec = { toggle: 36, skip: 40, play: 52, gap: 12, swapMs: 180, swapFrom: 0.6 };

export const mediaGlyphs = {
  ...glyphs,
  repeatOnce: 0xf0458,
  heartFilled: 0xf02d1,
  queue: 0xf0411,
  lyrics: 0xf036e,
  speaker: 0xf04c3,
  devices: 0xf0379,
  playlistPlus: 0xf0412,
  playlistRemove: 0xf0413,
  album: 0xf0025,
  artist: 0xf0803,
  share: 0xf0497,
  radio: 0xf0439,
  undo: 0xf054c,
  dots: 0xf01d8,
  heart: 0xf02d5,
  home: 0xf02dc,
  history: 0xf02da,
  explore: 0xf018c,
};

// The play button: an ink disc whose glyph swaps pause and play by
// scaling the outgoing one down and the incoming one up from 0.6 over
// 180 ms, so the press reads as a state change, not a flicker.
export function PlayButton({ playing, onPress, size = transportSpec.play, forced, disabled }) {
  const { handlers, look } = usePressable({ forced, disabled }, 'circle');
  const ms = prefersReducedMotion() ? 0 : transportSpec.swapMs;
  const p = useTween(playing, ms, curves.outCubic);
  const from = transportSpec.swapFrom;
  const glyphAt = (level) => ({
    position: 'absolute',
    opacity: level,
    transform: `scale(${from + (1 - from) * level})`,
  });
  return (
    <button
      type="button"
      aria-label={playing ? 'Pause' : 'Play'}
      disabled={disabled}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        position: 'relative',
        width: size,
        height: size,
        flex: 'none',
        borderRadius: '50%',
        background: 'var(--isla-ink)',
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        transform: `scale(${look.scale})`,
        opacity: disabled ? 0.34 : 1,
        boxShadow: `0 0 0 ${2 * look.hover}px var(--isla-fillHover)`,
      }}
    >
      <span style={glyphAt(p)}>
        <Glyph code={glyphs.pause} size={Math.round(size * 0.46)} color="var(--isla-sheet)" />
      </span>
      <span style={glyphAt(1 - p)}>
        <Glyph code={glyphs.play} size={Math.round(size * 0.46)} color="var(--isla-sheet)" />
      </span>
      <FocusRing level={look.focus} radius={size / 2} />
    </button>
  );
}

const repeatLabel = { off: 'Repeat', all: 'Repeat all, on', one: 'Repeat one, on' };

// `state` ({playing, shuffle, repeat: 'off'|'all'|'one'}); `on` ({toggle,
// previous, next, shuffle, repeat}); `compact` drops the toggles.
export function Transport({ state, on = {}, compact = false, disabled }) {
  const s = transportSpec;
  return (
    <div role="group" aria-label="Playback" style={{ display: 'flex', alignItems: 'center', gap: s.gap }}>
      {compact ? null : (
        <CircleButton
          glyph={glyphs.shuffle}
          label={state.shuffle ? 'Shuffle, on' : 'Shuffle'}
          size={s.toggle}
          variant={state.shuffle ? 'toggled' : 'quiet'}
          onPress={on.shuffle}
          disabled={disabled}
        />
      )}
      <CircleButton
        glyph={glyphs.previous}
        label="Previous"
        size={s.skip}
        variant="quiet"
        onPress={on.previous}
        disabled={disabled}
      />
      <PlayButton playing={state.playing} onPress={on.toggle} disabled={disabled} />
      <CircleButton
        glyph={glyphs.next}
        label="Next"
        size={s.skip}
        variant="quiet"
        onPress={on.next}
        disabled={disabled}
      />
      {compact ? null : (
        <CircleButton
          glyph={state.repeat === 'one' ? mediaGlyphs.repeatOnce : glyphs.repeat}
          label={repeatLabel[state.repeat ?? 'off']}
          size={s.toggle}
          variant={state.repeat && state.repeat !== 'off' ? 'toggled' : 'quiet'}
          onPress={on.repeat}
          disabled={disabled}
        />
      )}
    </div>
  );
}
