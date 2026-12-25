// The one cover the island draws (view/FlyingCover.qml): it flies between the glance, the player, the mini player and the lyrics header on one spring (0.46 / 0.82), and a new track crossfades in from scale 1.08.
import { prefersReducedMotion } from '../../kit/core/use-track.js';
import { changesOf } from '../../pill/motion/deck.js';
import { ease } from '../../pill/motion/tween.js';
import { springAt } from '../../motion/spring.js';
import { coverOf } from '../data/catalog.js';
import { Cover } from '../parts/Cover.jsx';
import { coverSpot, spotifySpec } from './spotify-model.js';

function springOf(history, time, pick) {
  const params = prefersReducedMotion() ? { response: 0.01, dampingFraction: 1 } : spotifySpec.springs.cover;
  return springAt(
    changesOf(history, (st) => pick(coverSpot(st))),
    time,
    params,
  ).value;
}

// The track before the last change and how far its crossfade has run.
function crossfadeAt(history, time) {
  const shown = history.filter((e) => e.at <= time);
  let last = 0;
  for (let i = 1; i < shown.length; i += 1) if (shown[i].state.track !== shown[i - 1].state.track) last = i;
  if (!last) return { before: null, k: 1 };
  const k = Math.min(1, (time - shown[last].at) / (spotifySpec.crossfadeMs / 1000));
  return { before: shown[last - 1].state.track, k: ease.outCubic(k) };
}

// `history`, `time`, `state` from useHistory; `bodyWidth` the island's
// current width. Hidden when nothing plays.
export function FlyingCover({ history, time, state, bodyWidth }) {
  if (state.nothing) return null;
  const x = springOf(history, time, (p) => p.x);
  const y = springOf(history, time, (p) => p.y);
  const size = Math.max(
    1,
    springOf(history, time, (p) => p.size),
  );
  const r = springOf(history, time, (p) => p.r);
  const { before, k } = crossfadeAt(history, time);
  const from = prefersReducedMotion() ? 1 : spotifySpec.crossfadeFrom;
  // Drawn at the player's 72 px and scaled, so the flight moves only
  // transform; the radius is divided back so it lands exact.
  const base = 72;
  const scale = size / base;
  const radius = r / scale;
  return (
    <div
      data-probe="flying-cover"
      style={{
        position: 'absolute',
        left: bodyWidth / 2,
        top: 0,
        width: base,
        height: base,
        zIndex: 3,
        pointerEvents: 'none',
        borderRadius: radius,
        overflow: 'hidden',
        transformOrigin: '0 0',
        transform: `translate(${x}px, ${y}px) scale(${scale})`,
        boxShadow: size > 60 ? '0 10px 28px rgba(0,0,0,0.35)' : 'none',
      }}
    >
      {before && k < 1 ? (
        <Cover cover={coverOf(before)} size={base} radius={radius} style={{ position: 'absolute', inset: 0 }} />
      ) : null}
      <Cover
        cover={coverOf(state.track)}
        size={base}
        radius={radius}
        style={{ position: 'absolute', inset: 0, opacity: k, transform: `scale(${from + (1 - from) * k})` }}
      />
    </div>
  );
}
