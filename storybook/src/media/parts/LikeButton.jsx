// The like heart: outline when not saved, filled in the accent when saved, and a saved heart pops (1.24 back to 1 on a bouncy spring) so the save is felt, while unsaving just settles.
import { FocusRing, StateFills, bare } from '../../kit/core/Layers.jsx';
import { usePressable } from '../../kit/core/use-press.js';
import { prefersReducedMotion, useTrack } from '../../kit/core/use-track.js';
import { springAt } from '../../motion/spring.js';
import { Glyph } from '../../pill/content/bits.jsx';

export const likeSpec = {
  pop: 1.24,
  spring: { response: 0.34, dampingFraction: 0.5 },
  heartFilled: 0xf02d1,
  heart: 0xf02d5,
};

// The pop: on a save the glyph's scale starts at `pop` and springs to 1.
function usePop(liked) {
  const { changes, time } = useTrack(liked);
  const last = changes[changes.length - 1];
  if (!last.target || changes.length < 2 || prefersReducedMotion()) return 1;
  return springAt(
    [
      { at: last.at, target: likeSpec.pop },
      { at: last.at + 0.0001, target: 1 },
    ],
    time,
    likeSpec.spring,
  ).value;
}

// `liked`, `onPress`, `size`, `label` override.
export function LikeButton({ liked, onPress, size = 28, label }) {
  const { handlers, look } = usePressable({}, 'circle');
  const pop = usePop(liked);
  return (
    <button
      type="button"
      aria-label={label ?? (liked ? 'Remove from Liked Songs' : 'Save to Liked Songs')}
      aria-pressed={liked}
      onClick={onPress}
      {...handlers}
      style={{
        ...bare,
        position: 'relative',
        width: size,
        height: size,
        flex: 'none',
        borderRadius: '50%',
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        transform: `scale(${look.scale})`,
      }}
    >
      <StateFills hover={look.hover} press={look.press} radius="50%" />
      <Glyph
        code={liked ? likeSpec.heartFilled : likeSpec.heart}
        size={Math.round(size * 0.6)}
        color={liked ? 'var(--isla-accent)' : 'var(--isla-inkDim)'}
        style={{ position: 'relative', transform: `scale(${pop})` }}
      />
      <FocusRing level={look.focus} radius={size / 2} />
    </button>
  );
}
