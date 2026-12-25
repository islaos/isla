// Generative pictures for the fictional trip: small SVG scenes (coast, harbour, dunes, pools, boats, cliff, pier, market, waves, ferry) drawn from a recipe, so no story ships a real photo; a video's scene moves with its play time.
import { useId } from 'react';
import { scenes } from './scenes.jsx';

// `photo` {scene, ink: [a, b, c]}; `width`, `height` the box (the scene
// fills it, cropped like object-fit cover); `t` a video's time; `radius`.
export function Photo({ photo, width, height, t = 0, radius = 0, style }) {
  const id = useId().replace(/:/g, '');
  const [a, b, c] = photo?.ink ?? ['#d0d0d0', '#909090', '#404040'];
  const draw = scenes[photo?.scene] ?? scenes.coast;
  return (
    <span
      aria-hidden="true"
      style={{
        position: 'relative',
        display: 'block',
        flex: 'none',
        width,
        height,
        borderRadius: radius,
        overflow: 'hidden',
        ...style,
      }}
    >
      <svg
        viewBox="0 0 160 120"
        width="100%"
        height="100%"
        preserveAspectRatio="xMidYMid slice"
        style={{ display: 'block' }}
      >
        {draw(a, b, c, id, t)}
      </svg>
    </span>
  );
}
