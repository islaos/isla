// The tooltip (shell/panel/hub/DockTip.qml) and its hover logic (shell/panel/hub/HoverTip.qml): a 300 ms wait on a fresh hover, a warm slide between neighbours, all in story time.
import { useRef, useState } from 'react';
import { useClock } from '../../clock/clock.js';
import { textWidth } from '../../pill/content/measure.js';
import { useIslaTheme } from '../../theme/IslaTheme.jsx';
import { useTween } from '../core/use-track.js';

// DockTip.qml: 26 high, radius 13, the `tip` face, 10 px each side, the
// title 12 bold, the hint 11 at 70% of the tip ink, 7 apart; 6 px above
// its button. Motion: x 160 ms OutCubic, opacity 120 ms, scale 0.94 to 1
// over 160 ms from the bottom. HoverTip.qml: 300 ms before a fresh tip.
export const tipSpec = {
  height: 26,
  radius: 13,
  padX: 10,
  title: 12,
  hint: 11,
  gap: 7,
  lift: 6,
  delay: 0.3,
  slideMs: 160,
  fadeMs: 120,
  fromScale: 0.94,
};

export function tipWidth(title, hint, family) {
  const t = textWidth(title, { size: tipSpec.title, weight: 700, family });
  const h = hint ? tipSpec.gap + textWidth(hint, { size: tipSpec.hint, family }) : 0;
  return Math.ceil(t + h + 2 * tipSpec.padX);
}

// The bubble itself, static: `title`, optional `hint` (a key binding).
export function Tooltip({ title, hint, id, style }) {
  return (
    <div
      id={id}
      role="tooltip"
      style={{
        height: tipSpec.height,
        borderRadius: tipSpec.radius,
        background: 'var(--isla-tip)',
        color: 'var(--isla-tipInk)',
        display: 'inline-flex',
        alignItems: 'center',
        gap: tipSpec.gap,
        padding: `0 ${tipSpec.padX}px`,
        whiteSpace: 'nowrap',
        pointerEvents: 'none',
        boxSizing: 'border-box',
        ...style,
      }}
    >
      <span style={{ fontSize: tipSpec.title, fontWeight: 700 }}>{title}</span>
      {hint ? (
        <span style={{ fontSize: tipSpec.hint, color: 'color-mix(in srgb, var(--isla-tipInk) 70%, var(--isla-tip))' }}>
          {hint}
        </span>
      ) : null}
    </div>
  );
}

// One tip for a group of buttons. `bind(id, {title, hint})` gives the
// listeners for a button; `hide()` drops the tip (a menu opening does).
// The group element (`group` ref) must be positioned.
export function useHoverTip() {
  const group = useRef(null);
  const { time } = useClock();
  const [tip, setTip] = useState(null);
  const up = (t) => Boolean(t) && (t.warm || time - t.at >= tipSpec.delay);
  const shownNow = (t) => up(t) && !t.gone;
  // Still warm 250 ms after leaving, so crossing the 4 px gap between two
  // buttons keeps the tip up and slides it (proposed grace).
  const warmNow = (t) => up(t) && (!t.gone || time - t.goneAt < 0.25);
  const show = (id, text, el) => {
    const box = group.current.getBoundingClientRect();
    const r = el.getBoundingClientRect();
    setTip((t) => ({
      id,
      ...text,
      x: r.left + r.width / 2 - box.left,
      y: r.top - box.top,
      width: box.width,
      at: time,
      warm: warmNow(t),
    }));
  };
  const leave = (id) => setTip((t) => (t?.id === id ? { ...t, gone: true, goneAt: time } : t));
  const bind = (id, text) => ({
    onPointerEnter: (e) => e.pointerType !== 'touch' && show(id, text, e.currentTarget),
    onPointerLeave: () => leave(id),
    onFocus: (e) => e.currentTarget.matches(':focus-visible') && show(id, text, e.currentTarget),
    onBlur: () => leave(id),
    'aria-describedby': tip?.id === id && !tip.gone ? 'isla-hover-tip' : undefined,
  });
  return { group, tip, shown: shownNow(tip), bind, hide: () => setTip(null) };
}

// Draws the group's tip: place it inside the group element.
export function HoverTip({ tip, shown }) {
  const { fonts } = useIslaTheme();
  const last = useRef(null);
  if (tip) last.current = tip;
  const t = last.current;
  const w = t ? tipWidth(t.title, t.hint, fonts.font) : 0;
  const left = t ? Math.max(0, Math.min(t.x - w / 2, t.width - w)) : 0;
  const x = useTween(left, tipSpec.slideMs);
  const fade = useTween(shown, tipSpec.fadeMs);
  const grow = useTween(shown, tipSpec.slideMs);
  if (!t || fade <= 0.001) return null;
  const scale = tipSpec.fromScale + (1 - tipSpec.fromScale) * grow;
  return (
    <Tooltip
      id="isla-hover-tip"
      title={t.title}
      hint={t.hint}
      style={{
        position: 'absolute',
        left: 0,
        top: t.y - tipSpec.height - tipSpec.lift,
        width: w,
        transform: `translateX(${x}px) scale(${scale})`,
        transformOrigin: '50% 100%',
        opacity: fade,
        zIndex: 30,
      }}
    />
  );
}
