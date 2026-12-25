// The level slider (shell/control/parts/Slider.qml): a 6 px track, the ink progress and a 16 px thumb; drag, click or the arrow keys move it in 5% steps.
import { useRef, useState } from 'react';
import { FocusRing } from '../core/Layers.jsx';
import { motion, useSpring, useTween } from '../core/use-track.js';

// Slider.qml: 24 high, the track inset 8, 6 high, radius 3, `fillHover`;
// progress and thumb in ink; a step is 5%. Proposed: the thumb grows to
// 1.25x while dragged, on the press spring, so the grab is visible.
export const sliderSpec = { height: 24, inset: 8, track: 6, thumb: 16, step: 0.05, grab: 1.25 };

const clamp = (v) => Math.max(0, Math.min(1, v));
const snap = (v) => Math.round(v * 20) / 20;

function keyStep(key) {
  if (key === 'ArrowRight' || key === 'ArrowUp') return 1;
  if (key === 'ArrowLeft' || key === 'ArrowDown') return -1;
  if (key === 'PageUp') return 2;
  if (key === 'PageDown') return -2;
  return 0;
}

// `value` (0..1), `onChange(next)`, `label`, `width`, `disabled`,
// `forced` ({focus, pressed}).
export function Slider({ value, onChange, label, width = 240, disabled = false, forced = {}, style }) {
  const track = useRef(null);
  const [drag, setDrag] = useState(false);
  const [keyFocus, setKeyFocus] = useState(false);
  const grabbing = forced.pressed ?? drag;
  const grow = useSpring(grabbing ? sliderSpec.grab : 1, motion.press);
  const focus = useTween(forced.focus ?? keyFocus, motion.focusMs);
  const s = sliderSpec;
  const span = width - 2 * s.inset;
  const v = clamp(value);
  const follow = (e) => {
    const box = track.current.getBoundingClientRect();
    onChange?.(clamp((e.clientX - box.left) / box.width));
  };
  const onKeyDown = (e) => {
    const step = e.key === 'Home' ? -20 : e.key === 'End' ? 20 : keyStep(e.key);
    if (!step) return;
    e.preventDefault();
    onChange?.(clamp(snap(v + s.step * step)));
  };
  return (
    <div
      role="slider"
      tabIndex={disabled ? -1 : 0}
      aria-label={label}
      aria-valuemin={0}
      aria-valuemax={100}
      aria-valuenow={Math.round(v * 100)}
      aria-disabled={disabled || undefined}
      onKeyDown={disabled ? undefined : onKeyDown}
      onFocus={(e) => setKeyFocus(e.currentTarget.matches(':focus-visible'))}
      onBlur={() => setKeyFocus(false)}
      onPointerDown={(e) => {
        if (disabled || e.button !== 0) return;
        e.currentTarget.setPointerCapture(e.pointerId);
        setDrag(true);
        follow(e);
      }}
      onPointerMove={(e) => drag && follow(e)}
      onPointerUp={() => setDrag(false)}
      onPointerCancel={() => setDrag(false)}
      style={{
        position: 'relative',
        width,
        height: s.height,
        flex: 'none',
        outline: 'none',
        touchAction: 'none',
        cursor: disabled ? 'default' : 'pointer',
        opacity: disabled ? 0.34 : 1,
        ...style,
      }}
    >
      <div
        ref={track}
        style={{
          position: 'absolute',
          left: s.inset,
          width: span,
          top: (s.height - s.track) / 2,
          height: s.track,
          borderRadius: s.track / 2,
          background: 'var(--isla-fillHover)',
        }}
      >
        {v > 0 ? (
          <div
            style={{
              width: Math.max(s.track, span * v),
              height: '100%',
              borderRadius: s.track / 2,
              background: 'var(--isla-ink)',
            }}
          />
        ) : null}
      </div>
      <div
        aria-hidden="true"
        data-probe="slider-thumb"
        style={{
          position: 'absolute',
          left: s.inset + span * v - s.thumb / 2,
          top: (s.height - s.thumb) / 2,
          width: s.thumb,
          height: s.thumb,
          borderRadius: s.thumb / 2,
          background: 'var(--isla-ink)',
          transform: `scale(${grow})`,
        }}
      />
      <FocusRing level={focus} radius={12} offset={0} />
    </div>
  );
}
