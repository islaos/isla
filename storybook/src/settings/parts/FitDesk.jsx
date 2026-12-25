// A desk of a fixed width scaled down to fit a narrower canvas, so the 1000 px Settings app still shows whole in a docs page.
import { useLayoutEffect, useRef, useState } from 'react';

// `width` and `height` of the desk in island pixels. The scale is read
// from the canvas width (layout, not time), so a frozen frame is still
// the same frame; pointIn turns a pointer back into desk pixels.
export function FitDesk({ width, height, children }) {
  const outer = useRef(null);
  const [scale, setScale] = useState(1);
  useLayoutEffect(() => {
    const el = outer.current;
    if (!el) return undefined;
    const fit = () => setScale(Math.min(1, el.clientWidth / width));
    fit();
    const watch = new ResizeObserver(fit);
    watch.observe(el);
    return () => watch.disconnect();
  }, [width]);
  return (
    <div ref={outer} style={{ width: '100%', height: height * scale, overflow: 'hidden', position: 'relative' }}>
      <div
        data-scale={scale.toFixed(3)}
        style={{
          position: 'absolute',
          left: '50%',
          top: 0,
          width,
          height,
          marginLeft: -width / 2,
          transform: `scale(${scale})`,
          transformOrigin: 'top center',
        }}
      >
        {children}
      </div>
    </div>
  );
}

// A pointer event's position inside `stage` in unscaled desk pixels.
export function pointIn(stage, event) {
  const box = stage.getBoundingClientRect();
  const scale = box.width / stage.offsetWidth || 1;
  const keyed = event.type === 'keydown' || (event.clientX === 0 && event.clientY === 0);
  if (keyed) {
    const t = event.currentTarget.getBoundingClientRect();
    return { x: (t.left + 8 - box.left) / scale, y: (t.bottom + 4 - box.top) / scale };
  }
  return { x: (event.clientX - box.left) / scale, y: (event.clientY - box.top) / scale };
}
