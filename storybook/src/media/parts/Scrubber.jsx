// The seek row (player/Scrubber.qml, PositionRow.qml): times either side of a groove that thickens 4 to 6 px under the pointer, a 12 px knob, the time under the pointer in a tip, drag and arrow keys.
import { useRef, useState } from 'react';
import { FocusRing } from '../../kit/core/Layers.jsx';
import { useTween } from '../../kit/core/use-track.js';
import { clockOf } from '../data/catalog.js';

export const scrubberSpec = {
  groove: 4,
  grooveHot: 6,
  knob: 12,
  hit: 20,
  time: 12,
  timeWidth: 40,
  gap: 10,
  keyStep: 5,
};

const clamp = (v) => Math.max(0, Math.min(1, v));

function useScrub(length, onSeek) {
  const bar = useRef(null);
  const [hover, setHover] = useState(null);
  const [drag, setDrag] = useState(null);
  const fractionOf = (e) => {
    const box = bar.current.getBoundingClientRect();
    return clamp((e.clientX - box.left) / box.width);
  };
  const handlers = {
    onPointerMove: (e) => {
      const f = fractionOf(e);
      setHover(f);
      if (drag != null) setDrag(f);
    },
    onPointerLeave: () => drag == null && setHover(null),
    onPointerDown: (e) => {
      e.currentTarget.setPointerCapture?.(e.pointerId);
      setDrag(fractionOf(e));
    },
    onPointerUp: (e) => {
      if (drag == null) return;
      onSeek?.(fractionOf(e) * length);
      setDrag(null);
    },
  };
  return { bar, hover, drag, handlers };
}

// `elapsed` and `length` in seconds; `onSeek(seconds)`; `forced`
// ({hover: fraction}) pins the pointer for a still story; `ink` the fill.
export function Scrubber({ elapsed, length, onSeek, forced, ink = 'var(--isla-ink)', label = 'Seek' }) {
  const s = scrubberSpec;
  const { bar, hover: liveHover, drag, handlers } = useScrub(length, onSeek);
  const [focused, setFocused] = useState(false);
  const hover = forced?.hover ?? liveHover;
  const hot = useTween(hover != null || drag != null || focused, 140);
  const fraction = drag ?? clamp(elapsed / Math.max(1, length));
  const groove = s.groove + (s.grooveHot - s.groove) * hot;
  const onKeyDown = (e) => {
    const step = { ArrowLeft: -s.keyStep, ArrowRight: s.keyStep, Home: -length, End: length }[e.key];
    if (step == null) return;
    e.preventDefault();
    onSeek?.(Math.max(0, Math.min(length - 1, elapsed + step)));
  };
  const tipAt = drag ?? hover;
  const timeStyle = {
    width: s.timeWidth,
    fontSize: s.time,
    color: 'var(--isla-inkDim)',
    fontVariantNumeric: 'tabular-nums',
    flex: 'none',
  };
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: s.gap }}>
      <span style={{ ...timeStyle, textAlign: 'right' }}>{clockOf(fraction * length)}</span>
      <div
        ref={bar}
        role="slider"
        tabIndex={0}
        aria-label={label}
        aria-valuemin={0}
        aria-valuemax={Math.round(length)}
        aria-valuenow={Math.round(elapsed)}
        aria-valuetext={`${clockOf(elapsed)} of ${clockOf(length)}`}
        onKeyDown={onKeyDown}
        onFocus={(e) => setFocused(e.currentTarget.matches(':focus-visible'))}
        onBlur={() => setFocused(false)}
        {...handlers}
        style={{
          position: 'relative',
          flex: 1,
          height: s.hit,
          cursor: 'pointer',
          touchAction: 'none',
          outline: 'none',
        }}
      >
        <FocusRing level={focused ? 1 : 0} radius={10} offset={0} />
        <span
          style={{
            position: 'absolute',
            left: 0,
            right: 0,
            top: (s.hit - groove) / 2,
            height: groove,
            borderRadius: groove / 2,
            background: 'var(--isla-fillHover)',
          }}
        />
        <span
          style={{
            position: 'absolute',
            left: 0,
            width: `${fraction * 100}%`,
            top: (s.hit - groove) / 2,
            height: groove,
            borderRadius: groove / 2,
            background: ink,
          }}
        />
        <span
          style={{
            position: 'absolute',
            left: `calc(${fraction * 100}% - ${s.knob / 2}px)`,
            top: (s.hit - s.knob) / 2,
            width: s.knob,
            height: s.knob,
            borderRadius: s.knob / 2,
            background: ink,
            boxShadow: '0 1px 4px var(--isla-shadow)',
            transform: `scale(${hot})`,
            opacity: hot,
          }}
        />
        {tipAt != null ? (
          <span
            style={{
              position: 'absolute',
              left: `${tipAt * 100}%`,
              bottom: s.hit + 2,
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
              opacity: hot,
            }}
          >
            {clockOf(tipAt * length)}
          </span>
        ) : null}
      </div>
      <span style={timeStyle}>{clockOf(length)}</span>
    </div>
  );
}
