// The Install alongside bar: the partition being shrunk and the room for islaOS, with a handle between them to drag or move with the arrow keys.
import { useRef, useState } from 'react';
import { FocusRing } from '../../kit';
import { PartBar } from './PartBar.jsx';

// `size` is the partition in GB, `used` what it holds, `split` the GB given to islaOS, between `min` and `size - used - 8`.
export function SplitBar({ name, size, used, split, min, onChange }) {
  const box = useRef(null);
  const [drag, setDrag] = useState(false);
  const [focus, setFocus] = useState(false);
  const max = Math.floor(size - used - 8);
  const set = (v) => onChange(Math.round(Math.max(min, Math.min(max, v))));
  const follow = (e) => {
    const r = box.current.getBoundingClientRect();
    set(size * (1 - (e.clientX - r.left - 3) / (r.width - 6)));
  };
  const keys = {
    ArrowLeft: 5,
    ArrowDown: 5,
    ArrowRight: -5,
    ArrowUp: -5,
    PageUp: 25,
    PageDown: -25,
    Home: min - split,
    End: max - split,
  };
  const left = ((size - split) / size) * 100;
  return (
    <div ref={box} style={{ position: 'relative', paddingBlock: 6 }}>
      <PartBar
        label={`${name} and islaOS`}
        total={size}
        height={40}
        segments={[
          { id: 'a', name, size: size - split, role: 'keep' },
          { id: 'b', name: 'islaOS', size: split, role: 'os' },
        ]}
      />
      <div
        role="slider"
        tabIndex={0}
        aria-label="Space for islaOS"
        aria-valuemin={min}
        aria-valuemax={max}
        aria-valuenow={split}
        aria-valuetext={`${split} GB for islaOS, ${size - split} GB for ${name}`}
        onPointerDown={(e) => {
          e.currentTarget.setPointerCapture(e.pointerId);
          setDrag(true);
          follow(e);
        }}
        onPointerMove={(e) => drag && follow(e)}
        onPointerUp={() => setDrag(false)}
        onFocus={(e) => setFocus(e.target.matches(':focus-visible'))}
        onBlur={() => setFocus(false)}
        onKeyDown={(e) => keys[e.key] !== undefined && (e.preventDefault(), set(split + keys[e.key]))}
        style={{
          position: 'absolute',
          top: 0,
          bottom: 0,
          left: `${left}%`,
          width: 18,
          marginLeft: -9,
          cursor: 'ew-resize',
          outline: 'none',
          touchAction: 'none',
        }}
      >
        <span
          style={{
            position: 'absolute',
            left: 6,
            right: 6,
            top: 0,
            bottom: 0,
            borderRadius: 3,
            background: 'var(--isla-ink)',
            transform: `scaleX(${drag ? 1.3 : 1})`,
            transition: 'transform 120ms',
          }}
        />
        <FocusRing level={focus ? 1 : 0} radius={6} offset={2} />
      </div>
    </div>
  );
}
