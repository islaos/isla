// The press effect every kit control shares: hover, press and keyboard focus tracked in story time, the scale spring, the hover fade and the focus ring's level.
import { useState } from 'react';
import { motion, prefersReducedMotion, useSpring, useTween, useTweenWith } from './use-track.js';

const pressKeys = new Set(['Enter', ' ']);

// The press scale by footprint (proposed): small circles sink the most,
// rows and tiles barely, so a big surface never looks like it jumps.
export const pressScale = { circle: 0.92, capsule: 0.96, tile: 0.97, row: 0.985, none: 1 };

// The pointer, focus and key listeners behind usePress.
function pressHandlers(setHot, setDown, setKeyFocus, keys) {
  return {
    onPointerEnter: (e) => e.pointerType !== 'touch' && setHot(true),
    onPointerLeave: () => {
      setHot(false);
      setDown(false);
    },
    onPointerDown: (e) => e.button === 0 && setDown(true),
    onPointerUp: () => setDown(false),
    onPointerCancel: () => setDown(false),
    onFocus: (e) => setKeyFocus(e.currentTarget.matches(':focus-visible')),
    onBlur: () => {
      setKeyFocus(false);
      setDown(false);
    },
    onKeyDown: (e) => keys.has(e.key) && !e.repeat && setDown(true),
    onKeyUp: (e) => keys.has(e.key) && setDown(false),
  };
}

// Pointer and keyboard state of one control. `forced` ({hover, pressed,
// focus}) pins a state for a gallery story. Hover counts only from a real
// pointer (MotionArea.qml), focus only when it came from the keyboard
// (:focus-visible), as HubRing shows it "only after a key press".
export function usePress({ disabled = false, forced = {}, keys = pressKeys } = {}) {
  const [hot, setHot] = useState(false);
  const [down, setDown] = useState(false);
  const [keyFocus, setKeyFocus] = useState(false);
  const handlers = disabled ? {} : pressHandlers(setHot, setDown, setKeyFocus, keys);
  return {
    hovered: !disabled && (forced.hover ?? hot),
    pressed: !disabled && (forced.pressed ?? down),
    focused: !disabled && (forced.focus ?? keyFocus),
    handlers,
  };
}

// The animated levels of a control's state: `scale` (the press spring),
// `hover` (HoverFill.qml: 140 ms OutCubic in and out) and `press` (the
// fillPress layer, instant on, 140 ms off) and `focus` (HubRing.qml:
// 120 ms OutCubic). Under reduced motion the scale stays at 1.
export function usePressLook(state, kind = 'circle') {
  const reduced = prefersReducedMotion();
  const target = state.pressed && !reduced ? pressScale[kind] : 1;
  const scale = useSpring(target, motion.press);
  const hover = useTween(state.hovered && !state.pressed);
  const press = useTweenWith(state.pressed, (_from, to) => ({
    duration: to ? 0 : motion.hoverMs / 1000,
    ease: (k) => 1 - (1 - k) ** 3,
  }));
  const focus = useTween(state.focused, motion.focusMs);
  return { scale, hover, press, focus };
}

// Everything a pressable kit part needs in one call.
export function usePressable(options = {}, kind = 'circle') {
  const state = usePress(options);
  const look = usePressLook(state, kind);
  return { ...state, look };
}

// Listener sets folded into one, so a caller's onFocus or onPointerEnter
// (a tooltip, a roving group) runs beside the press handlers instead of
// replacing them. Non-function props: the last set wins.
export function mergeHandlers(...sets) {
  const out = {};
  for (const set of sets) {
    for (const [key, value] of Object.entries(set ?? {})) {
      const before = out[key];
      out[key] = typeof value === 'function' && typeof before === 'function' ? (e) => (before(e), value(e)) : value;
    }
  }
  return out;
}
